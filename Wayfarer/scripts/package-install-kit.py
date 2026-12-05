#!/usr/bin/env python3
"""Bundle the prebuilt IPA, refresh shortcut and offline SideStore guide."""
from pathlib import Path
from zipfile import ZipFile, ZIP_DEFLATED
import argparse
import hashlib
import html
import re
from urllib.parse import quote

root = Path(__file__).resolve().parent.parent
parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument('--output', type=Path, help='Optional ZIP destination; defaults to build/Wayfarer-install-kit.zip')
parser.add_argument('--ipa', type=Path, required=True, help='Path to the prebuilt IPA to bundle')
args = parser.parse_args()
ipa = args.ipa
shortcut = root.parent / 'docs/shortcuts/Refresh Apps with VPN.shortcut'
guide = (root / 'SIDESTORE.md').read_text()
if not ipa.is_file():
    raise SystemExit('Run scripts/build.sh device first.')
if not shortcut.is_file() or not shortcut.read_bytes().startswith(b'AEA1'):
    raise SystemExit('The signed refresh shortcut is missing or invalid.')

def inline(text):
    text = html.escape(text)
    text = re.sub(r'\[([^\]]+)\]\((https://[^\s)]+)\)', r'<a href="\2">\1</a>', text)
    text = re.sub(r'\*\*(.+?)\*\*', r'<strong>\1</strong>', text)
    return re.sub(r'`([^`]+)`', r'<code>\1</code>', text)

body = []
list_kind = None
for line in guide.splitlines():
    is_unordered = line.startswith('- ')
    is_ordered = bool(re.match(r'^\d+\. ', line))
    kind = 'ul' if is_unordered else 'ol' if is_ordered else None
    if list_kind and kind != list_kind:
        body.append(f'</{list_kind}>')
        list_kind = None
    if not line.strip():
        continue
    if kind:
        if list_kind is None:
            body.append(f'<{kind}>')
            list_kind = kind
        content = line[2:] if is_unordered else re.sub(r'^\d+\. ', '', line)
        body.append(f'<li>{inline(content)}</li>')
    elif line.startswith('# '):
        body.append(f'<h1>{inline(line[2:])}</h1>')
    elif line.startswith('## '):
        body.append(f'<h2>{inline(line[3:])}</h2>')
    else:
        body.append(f'<p>{inline(line)}</p>')
if list_kind:
    body.append(f'</{list_kind}>')

page = '''<!doctype html>
<html lang="en"><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>Wayfarer — SideStore installation</title>
<style>
:root{color-scheme:light dark;--accent:#00847c;--ink:#163330;--paper:#f5faf9;--muted:#dcebe8}
*{box-sizing:border-box}body{margin:0;background:var(--paper);color:var(--ink);font:17px/1.65 -apple-system,BlinkMacSystemFont,"Segoe UI",sans-serif}
main{max-width:760px;margin:auto;padding:32px 22px 64px}h1{font-size:clamp(30px,7vw,46px);line-height:1.15;letter-spacing:-.04em;margin:0 0 24px}
h2{font-size:25px;line-height:1.25;margin:42px 0 18px;padding-top:24px;border-top:1px solid var(--muted)}p,li{overflow-wrap:anywhere}li{padding-left:4px;margin:12px 0}ol,ul{padding-left:25px}
a{color:var(--accent);text-underline-offset:3px}code{font-size:.91em;background:var(--muted);padding:2px 5px;border-radius:5px}strong{font-weight:650}
@media(prefers-color-scheme:dark){:root{--accent:#77dfce;--ink:#e4f2ef;--paper:#102521;--muted:#28423c}}
@media print{body{font-size:11pt}main{max-width:none;padding:0}h2{break-after:avoid}a{color:inherit}}
</style></head><body><main>''' + '\n'.join(body) + '</main></body></html>\n'

# The bundled shortcut opens locally even when the installation guide is offline.
shortcut_url = 'https://lovie97.github.io/wayfarer/shortcuts/' + quote(shortcut.name)
page = page.replace(f'href="{shortcut_url}"', f'href="{quote(shortcut.name)}"')

destination = args.output if args.output is not None else root / 'build/Wayfarer-install-kit.zip'
destination.parent.mkdir(parents=True, exist_ok=True)
checksum = hashlib.sha256(ipa.read_bytes()).hexdigest()
shortcut_checksum = hashlib.sha256(shortcut.read_bytes()).hexdigest()
with ZipFile(destination, 'w', ZIP_DEFLATED) as archive:
    archive.write(ipa, ipa.name)
    archive.write(shortcut, shortcut.name)
    archive.writestr('START-HERE.html', page)
    archive.writestr('START-HERE.txt', guide)
    archive.write(root / 'LICENSE', 'LICENSE.txt')
    archive.writestr('SHA256SUMS.txt', f'{checksum}  {ipa.name}\n{shortcut_checksum}  {shortcut.name}\n')
with ZipFile(destination) as archive:
    assert archive.testzip() is None
    assert hashlib.sha256(archive.read(ipa.name)).hexdigest() == checksum
    assert hashlib.sha256(archive.read(shortcut.name)).hexdigest() == shortcut_checksum
(root / 'build/START-HERE.html').write_text(page)
print(f'{destination} ({destination.stat().st_size:,} bytes)')
