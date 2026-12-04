"""Wayfarer optional first-party service; no request logging or raw IP storage."""
import argparse, hmac, json, os, re, secrets, sqlite3, threading, time
from pathlib import Path
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

EVENTS = set('appActivated onboardingCompleted pairingCompleted fixedLocationStarted walkingStarted drivingStarted cyclingStarted joystickStarted activeLocationUpdated connectionHelpShown connectionRetried recoveredSession operationFailed'.split())
STAGES = set('pairing discovery authentication locationWrite restoration scheduler'.split())
SIGNAL_KEYS = set('event installation version build timestamp ios stage disposition scheduler'.split())
SUPPORT_KEYS = set('appVersion build iosVersion buildTimestamp pairing session connectionCheck acceptedWrites restoration'.split())


def validate_signal(v):
    if not isinstance(v, dict) or set(v)-SIGNAL_KEYS or not (SIGNAL_KEYS-{'stage','disposition','scheduler'}).issubset(v): raise ValueError()
    if v['event'] not in EVENTS or not isinstance(v['installation'],str) or not re.fullmatch('[0-9a-f]{64}',v['installation']): raise ValueError()
    for key in ['version','build','timestamp','ios']:
        if not isinstance(v[key],str) or len(v[key])>100: raise ValueError()
    for key in ['version','build']:
        if not re.fullmatch('[0-9A-Za-z.+_ -]{1,80}',v[key]): raise ValueError()
    if v.get('stage') is not None and v['stage'] not in STAGES: raise ValueError()
    if v.get('disposition') is not None and v['disposition'] not in {'recoverable','terminal'}: raise ValueError()
    if v.get('scheduler') is not None and v['scheduler'] not in {'notRequested','registered','running','unavailable'}: raise ValueError()
    if v['event']=='operationFailed' and (not v.get('stage') or not v.get('disposition')): raise ValueError()
    return v


def validate_snapshot(v):
    if not isinstance(v,dict) or set(v)!=SUPPORT_KEYS: raise ValueError()
    for key in SUPPORT_KEYS-{'acceptedWrites'}:
        if not isinstance(v[key],str) or len(v[key])>100: raise ValueError()
    if v['pairing'] not in {'Checking','Importing','Not paired','Ready','Problem'}: raise ValueError()
    if v['session'] not in {'Inactive','Opening LocalDevVPN','Finding this iPhone','Connecting','Active','Stopping','Failed'}: raise ValueError()
    if v['connectionCheck'] not in {'Not run','Running','Passed','Failed'}: raise ValueError()
    if v['restoration'] not in {'Clear confirmed','Not confirmed'}: raise ValueError()
    if type(v['acceptedWrites']) is not int or not 0<=v['acceptedWrites']<=2**64-1: raise ValueError()
    if not re.fullmatch(r'[0-9TZ:.+ -]{1,40}|Unknown',v['buildTimestamp']): raise ValueError()
    for key in ['appVersion','build','iosVersion']:
        if not re.fullmatch('[0-9A-Za-z.+_ -]{1,80}',v[key]): raise ValueError()
    return v


class Store:
    def __init__(self,path,support_days=14):
        self.path=str(path); self.support_days=support_days; self.lock=threading.Lock()
        with self.connect() as db:
            db.executescript('CREATE TABLE IF NOT EXISTS events(received REAL,payload TEXT); CREATE TABLE IF NOT EXISTS support(code TEXT PRIMARY KEY,received REAL,payload TEXT); CREATE TABLE IF NOT EXISTS installs(country TEXT PRIMARY KEY,count INTEGER);')
    def connect(self): return sqlite3.connect(self.path)
    def prune(self,now=None):
        now=time.time() if now is None else now
        with self.lock,self.connect() as db:
            db.execute('DELETE FROM events WHERE received<?',(now-90*86400,)); db.execute('DELETE FROM support WHERE received<?',(now-self.support_days*86400,))
    def event(self,payload):
        value=validate_signal(payload)
        with self.lock,self.connect() as db: db.execute('INSERT INTO events VALUES(?,?)',(time.time(),json.dumps(value)))
    def report(self,payload):
        value=validate_snapshot(payload); code=secrets.token_hex(5).upper()
        with self.lock,self.connect() as db: db.execute('INSERT INTO support VALUES(?,?,?)',(code,time.time(),json.dumps(value)))
        return {'code':code,'retentionDays':self.support_days}
    def install(self,country):
        if not isinstance(country,str) or not re.fullmatch('[A-Z]{2}',country): country='ZZ'
        with self.lock,self.connect() as db: db.execute('INSERT INTO installs VALUES(?,1) ON CONFLICT(country) DO UPDATE SET count=count+1',(country,))


class RateLimiter:
    def __init__(self): self.salt=secrets.token_bytes(32); self.entries={}; self.lock=threading.Lock()
    def accept(self,address):
        key=hmac.digest(self.salt,address.encode(),'sha256'); now=time.monotonic()
        with self.lock:
            self.entries={k:v for k,v in self.entries.items() if now-v[0]<60}
            start,count=self.entries.get(key,(now,0)); self.entries[key]=(start,count+1)
            return count<120


def country_for(address):
    database=os.environ.get('WAYFARER_GEOIP_DATABASE')
    if not database: return 'ZZ'
    try:
        import geoip2.database
        with geoip2.database.Reader(database) as reader: return reader.country(address).country.iso_code or 'ZZ'
    except Exception: return 'ZZ'


def make_handler(store,token,releases_file=None):
    limiter=RateLimiter()
    class Handler(BaseHTTPRequestHandler):
        server_version='WayfarerService'; sys_version=''
        def log_message(self,*args): pass
        def respond(self,status,value):
            data=json.dumps(value).encode(); self.send_response(status)
            self.send_header('Content-Type','application/json'); self.send_header('Cache-Control','no-store'); self.send_header('Content-Length',str(len(data))); self.end_headers(); self.wfile.write(data)
        def do_GET(self):
            if self.path!='/v1/releases': return self.respond(404,{'error':'not_found'})
            try:
                value=json.loads(Path(releases_file).read_text()) if releases_file else []
                if not isinstance(value,list): raise ValueError()
                return self.respond(200,value)
            except (OSError,ValueError): return self.respond(503,{'error':'release_feed_unavailable'})
        def do_POST(self):
            if self.path not in {'/v1/events','/v1/install','/v1/diagnostics'}: return self.respond(404,{'error':'not_found'})
            if not hmac.compare_digest(self.headers.get('Authorization',''),'Bearer '+token): return self.respond(401,{'error':'unauthorized'})
            if not limiter.accept(self.client_address[0]): return self.respond(429,{'error':'rate_limited'})
            try:
                size=int(self.headers.get('Content-Length','0'))
                if not 0<=size<=8192: return self.respond(413,{'error':'too_large'})
                if self.path=='/v1/install':
                    if size: return self.respond(400,{'error':'body_not_allowed'})
                    store.install(country_for(self.client_address[0])); return self.respond(200,{'ok':True})
                value=json.loads(self.rfile.read(size))
                if self.path=='/v1/events': store.event(value); return self.respond(200,{'ok':True})
                return self.respond(200,store.report(value))
            except (ValueError,TypeError,KeyError): return self.respond(400,{'error':'invalid_payload'})
    return Handler


def main():
    p=argparse.ArgumentParser(); p.add_argument('--host',default='127.0.0.1'); p.add_argument('--port',type=int,default=8765); p.add_argument('--database',default='wayfarer.sqlite3'); p.add_argument('--releases'); p.add_argument('--support-days',type=int,default=14); args=p.parse_args()
    token=os.environ.get('WAYFARER_SERVICE_TOKEN','')
    if len(token)<24: p.error('Set WAYFARER_SERVICE_TOKEN to at least 24 characters.')
    if not 1<=args.support_days<=90: p.error('--support-days must be between 1 and 90')
    store=Store(args.database,args.support_days); stop=threading.Event()
    def cleanup():
        while not stop.is_set(): store.prune(); stop.wait(86400)
    threading.Thread(target=cleanup,daemon=True).start()
    server=ThreadingHTTPServer((args.host,args.port),make_handler(store,token,args.releases))
    print(f'Wayfarer service listening on {args.host}:{args.port}; request logging disabled.')
    try: server.serve_forever()
    except KeyboardInterrupt: pass
    finally: stop.set(); server.server_close()
if __name__=='__main__': main()
