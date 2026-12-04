#!/usr/bin/env python3
"""Report keys from compiler extraction and explicit lookups after a simulator build.

This supplements manual review: runtime error messages and composed text still
need review. It does not imply that a translation has been proofread.
"""
import json
from pathlib import Path
import plistlib
import re

root = Path(__file__).resolve().parent.parent
catalog = {}
for path in (root / 'Localization').glob('*.json'):
    catalog.update(json.loads(path.read_text()))
keys = {}
objects = root / 'build/DerivedData/Build/Intermediates.noindex/Wayfarer.build/Debug-iphonesimulator/Wayfarer.build/Objects-normal/arm64'
for path in objects.glob('*.stringsdata'):
    try:
        data = plistlib.loads(path.read_bytes())
    except Exception:
        try:
            data = json.loads(path.read_text())
        except Exception:
            continue
    source_path = Path(data.get('source', str(path)))
    source = str(source_path.relative_to(root)) if source_path.is_relative_to(root) else str(source_path)
    for item in data.get('tables', {}).get('Localizable', []):
        key = item['key']
        keys.setdefault(key, set()).add(source)
for path in (root / 'App').rglob('*.swift'):
    for match in re.finditer(r'(?:L10n\.t|localizedNavigationTitle)\("((?:\\.|[^"\\])*)"\)', path.read_text()):
        try:
            key = json.loads('"' + match[1] + '"')
        except json.JSONDecodeError:
            continue
        keys.setdefault(key, set()).add(str(path.relative_to(root)))
report = {key: sorted(sources) for key, sources in sorted(keys.items()) if key not in catalog}
output = root / 'build/localization-coverage.json'
output.parent.mkdir(exist_ok=True)
output.write_text(json.dumps(report, ensure_ascii=False, indent=2) + '\n')
print(f'{len(catalog)} catalog keys; {len(keys)} extracted keys; {len(report)} missing or deliberately verbatim candidates.')
print(output)
