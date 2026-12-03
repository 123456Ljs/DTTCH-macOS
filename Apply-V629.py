from pathlib import Path
import hashlib, shutil, datetime
p=Path('flutter/lib/desktop/pages/dttch_account_page.dart')
s=Path(__file__).resolve().parent/'avatar629auto'/'dttch_account_page.dart'
assert p.is_file() and s.is_file(), 'Missing source or patch'
if p.read_bytes()==s.read_bytes(): print('Already installed'); raise SystemExit(0)
assert hashlib.sha256(p.read_bytes()).hexdigest()=='7de17d226ea55c4a0cc0ed6b00dfb70206258da31377e74f241e645c08cf660e' or hashlib.sha256(p.read_text(encoding='utf-8').encode()).hexdigest()=='7de17d226ea55c4a0cc0ed6b00dfb70206258da31377e74f241e645c08cf660e', 'Source differs; upload current Dart file before updating'
b=Path('backups')/('v629-'+datetime.datetime.now().strftime('%Y%m%d-%H%M%S')); b.mkdir(parents=True); shutil.copy2(p,b/p.name); shutil.copy2(s,p); assert p.read_bytes()==s.read_bytes(); print('V6.2.9 installed; backup:',b)
