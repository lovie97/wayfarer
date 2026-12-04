import http.client,json,tempfile,threading,time,unittest
from pathlib import Path
from http.server import ThreadingHTTPServer
from server import Store,make_handler

def signal(): return dict(event='walkingStarted',installation='a'*64,version='1.0.0',build='1',timestamp='2026-12-04T12:00:00Z',ios='27.0')
def snapshot(): return dict(appVersion='1.0.0',build='1',iosVersion='27.0',buildTimestamp='2026-12-04T12:00:00Z',pairing='Ready',session='Active',connectionCheck='Passed',acceptedWrites=5,restoration='Not confirmed')
class ServicesTests(unittest.TestCase):
    def setUp(self):
        self.directory=tempfile.TemporaryDirectory(); self.store=Store(Path(self.directory.name)/'test.sqlite3'); self.token='test-token-not-a-production-secret'
        self.server=ThreadingHTTPServer(('127.0.0.1',0),make_handler(self.store,self.token)); self.worker=threading.Thread(target=self.server.serve_forever,daemon=True); self.worker.start()
    def tearDown(self): self.server.shutdown(); self.server.server_close(); self.worker.join(); self.directory.cleanup()
    def request(self,path,body=None,authorized=True):
        c=http.client.HTTPConnection('127.0.0.1',self.server.server_port); headers={'Content-Type':'application/json'}
        if authorized: headers['Authorization']='Bearer '+self.token
        c.request('POST',path,None if body is None else json.dumps(body),headers); r=c.getresponse(); result=r.status,json.loads(r.read()); c.close(); return result
    def test_unknown_and_location_fields_rejected(self):
        for field in ['latitude','longitude','deviceName','pairingRecord','errorText']:
            v=signal(); v[field]='sensitive'; self.assertEqual(self.request('/v1/events',v)[0],400)
        self.assertEqual(self.request('/v1/events',signal())[0],200)
        with self.store.connect() as db: self.assertEqual(db.execute('SELECT COUNT(*) FROM events').fetchone()[0],1)
    def test_typed_support_receipt(self):
        status,result=self.request('/v1/diagnostics',snapshot()); self.assertEqual(status,200); self.assertRegex(result['code'],'^[A-F0-9]{10}$'); self.assertEqual(result['retentionDays'],14)
        v=snapshot(); v['coordinates']='1,2'; self.assertEqual(self.request('/v1/diagnostics',v)[0],400)
    def test_auth_and_bodyless_aggregate_install(self):
        self.assertEqual(self.request('/v1/install',authorized=False)[0],401); self.assertEqual(self.request('/v1/install',{'id':'forbidden'})[0],400); self.assertEqual(self.request('/v1/install')[0],200)
        with self.store.connect() as db:
            self.assertEqual(db.execute('SELECT country,count FROM installs').fetchall(),[('ZZ',1)])
            self.assertEqual([r[1] for r in db.execute('PRAGMA table_info(installs)')],['country','count'])
    def test_retention(self):
        self.store.event(signal()); self.store.report(snapshot()); self.store.install('US')
        with self.store.connect() as db: db.execute('UPDATE events SET received=?',(time.time()-91*86400,)); db.execute('UPDATE support SET received=?',(time.time()-15*86400,))
        self.store.prune()
        with self.store.connect() as db:
            self.assertEqual(db.execute('SELECT COUNT(*) FROM events').fetchone()[0],0); self.assertEqual(db.execute('SELECT COUNT(*) FROM support').fetchone()[0],0); self.assertEqual(db.execute('SELECT count FROM installs').fetchone()[0],1)
    def test_scheduler_category_allowlist(self):
        v=signal(); v.update(event='operationFailed',stage='scheduler',disposition='recoverable',scheduler='unavailable')
        self.assertEqual(self.request('/v1/events',v)[0],200)
        v['scheduler']='private-detail'; self.assertEqual(self.request('/v1/events',v)[0],400)
    def test_invalid_categories_and_types(self):
        v=signal(); v['event']='operationFailed'; v['stage']='password'; self.assertEqual(self.request('/v1/events',v)[0],400)
        v=snapshot(); v['acceptedWrites']=True; self.assertEqual(self.request('/v1/diagnostics',v)[0],400)
if __name__=='__main__': unittest.main()
