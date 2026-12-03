from pathlib import Path
import hashlib, shutil, datetime
p=Path('flutter/lib/desktop/pages/dttch_account_page.dart')
src=Path(__file__).resolve().parent/'patch'/'dttch_account_page.dart'
if not p.is_file(): raise SystemExit('Run from C:\\Dev\\Dttch')
current=p.read_bytes().replace(b'\r\n',b'\n')
if hashlib.sha256(current).hexdigest() != '25d6e08c8631a2b84fba5ffff9bab93037d529431db8a1cd368f9a701bbfc9bd':
    if current==src.read_bytes().replace(b'\r\n',b'\n'): raise SystemExit('Already installed')
    raise SystemExit('Source mismatch; no changes made. Upload current Dart file.')
b=Path('backups')/('v625-'+datetime.datetime.now().strftime('%Y%m%d-%H%M%S-%f'))
b.mkdir(parents=True); shutil.copy2(p,b/p.name); shutil.copy2(src,p)
print('V6.2.5 installed; backup:',b)
