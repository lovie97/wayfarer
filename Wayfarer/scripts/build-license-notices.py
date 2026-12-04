#!/usr/bin/env python3
"""Generate notices from the locked iOS dependency graph; no network except Cargo resolution."""
import json
from pathlib import Path
import subprocess

root = Path(__file__).resolve().parent.parent
metadata = json.loads(subprocess.check_output([
    'cargo', 'metadata', '--locked', '--format-version', '1',
    '--filter-platform', 'aarch64-apple-ios',
    '--manifest-path', str(root / 'Native/RoamPairingFFI/Cargo.toml'),
]))
mit = (root / 'LICENSE').read_text()
mit = mit[mit.index('Permission is hereby granted'):]
sections = ['Wayfarer native dependency notices\nGenerated from the locked aarch64-apple-ios dependency graph.\n']
count = 0
for package in sorted(metadata['packages'], key=lambda p: (p['name'], p['version'])):
    if package['id'] == metadata['resolve']['root']:
        continue
    source = Path(package['manifest_path']).parent
    files = sorted(p for p in source.iterdir() if p.is_file() and
                   p.name.upper().startswith(('LICENSE', 'LICENCE', 'COPYING', 'NOTICE')))
    if not files and package['name'] == 'idevice':
        source = source.parent
        files = sorted(p for p in source.iterdir() if p.is_file() and
                       p.name.upper().startswith(('LICENSE', 'LICENCE', 'COPYING', 'NOTICE')))
    for folder in ['LICENSES', 'licenses']:
        if (source / folder).is_dir():
            files.extend(sorted(p for p in (source / folder).rglob('*') if p.is_file()))
    lines = ['=' * 72, f"{package['name']} {package['version']}",
             f"License: {package.get('license') or 'See supplied license'}",
             f"Source: {package.get('repository') or package.get('homepage') or package['id']}",
             f"Authors: {', '.join(package.get('authors', []))}", '']
    if files:
        for file in files:
            lines += [str(file.relative_to(source)), file.read_text(errors='replace'), '']
    elif package['name'] in ('ns-keyed-archive', 'plist-macro'):
        # These pinned crates declare MIT but ship no separate license file.
        # Preserve their declared author and provide the standard permission terms.
        lines += ['MIT alternative selected from the crate license declaration.',
                  'Author attribution from Cargo.toml: Jackson Coxson.', mit]
    else:
        raise SystemExit(f"Missing license text: {package['name']} {package['version']}")
    sections.append('\n'.join(lines))
    count += 1
(root / 'ThirdParty/DEPENDENCY_LICENSES.txt').write_text('\n\n'.join(sections) + '\n')
print(f'Generated notices for {count} iOS dependencies.')
