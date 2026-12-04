#!/usr/bin/env python3
"""Package source, rebuilt native library and research, excluding local/private state."""
from pathlib import Path
from zipfile import ZipFile, ZIP_DEFLATED

root = Path(__file__).resolve().parent.parent
workspace = root.parent
output = root / 'build/Wayfarer-source.zip'
output.parent.mkdir(exist_ok=True)
excluded = {'build', '.build', 'target', '.git', 'xcuserdata', '__pycache__', '.venv'}
files = []
for path in root.rglob('*'):
    relative = path.relative_to(root)
    if not path.is_file() or any(part in excluded for part in relative.parts):
        continue
    if path.suffix in {'.log', '.xcuserstate', '.pyc'} or '.private.' in path.name and not path.name.endswith('.example'):
        continue
    if '.sqlite' in path.name or path.name == '.DS_Store':
        continue
    files.append(path)
files += list((workspace / 'research').glob('*.md'))
files += [workspace / name for name in ('README.md', 'LICENSE', 'RECREATION_PLAN.md', '.gitignore')]
for directory in ('docs', '.github'):
    for path in (workspace / directory).rglob('*'):
        relative = path.relative_to(workspace)
        if path.is_file() and not any(part in excluded for part in relative.parts) and path.name != '.DS_Store' and path.suffix != '.pyc':
            files.append(path)
with ZipFile(output, 'w', ZIP_DEFLATED, compresslevel=6) as archive:
    for path in sorted(set(files)):
        archive.write(path, path.relative_to(workspace))
with ZipFile(output) as archive:
    bad = archive.testzip()
    if bad:
        raise SystemExit(f'Invalid archive entry: {bad}')
print(f'{output}: {len(files)} files, {output.stat().st_size:,} bytes')
