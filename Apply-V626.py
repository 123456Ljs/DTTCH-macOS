from pathlib import Path
import hashlib, shutil, datetime
p=Path('flutter/lib/desktop/pages/dttch_account_page.dart')
src=Path(__file__).resolve().parent/'patch'/'dttch_account_page.dart'
if not p.is_file(): raise SystemExit('Run from C:\\Dev\\Dttch')
current=p.read_bytes().replace(b'\r\n',b'\n')
if hashlib.sha256(current).hexdigest() != '86044c85b341577c257a538749ba0791eb0dbe6b40c2a42cedcec5f93d234582':
    if current==src.read_bytes().replace(b'\r\n',b'\n'): raise SystemExit('Already installed')
    raise SystemExit('Source mismatch; no changes made. Upload current Dart file.')
b=Path('backups')/('v626-'+datetime.datetime.now().strftime('%Y%m%d-%H%M%S-%f'))
b.mkdir(parents=True); shutil.copy2(p,b/p.name); shutil.copy2(src,p)
print('V6.2.6 installed; backup:',b)
