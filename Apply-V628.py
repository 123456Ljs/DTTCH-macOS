from pathlib import Path
import hashlib, shutil, datetime
p=Path('flutter/lib/desktop/pages/dttch_account_page.dart')
src=Path(__file__).resolve().parent/'patch'/'dttch_account_page.dart'
if not p.is_file(): raise SystemExit('Run from C:\\Dev\\Dttch')
current=p.read_bytes().replace(b'\r\n',b'\n')
if hashlib.sha256(current).hexdigest() != '577f3cf1eb2aaebf7547f05adf953ccc21b17f080808e594d69cecfcef1ab70d':
    if current==src.read_bytes().replace(b'\r\n',b'\n'): raise SystemExit('Already installed')
    raise SystemExit('Source mismatch; no changes made. Upload current Dart file.')
b=Path('backups')/('v628-'+datetime.datetime.now().strftime('%Y%m%d-%H%M%S-%f'))
b.mkdir(parents=True); shutil.copy2(p,b/p.name); shutil.copy2(src,p)
print('V6.2.8 installed; backup:',b)
