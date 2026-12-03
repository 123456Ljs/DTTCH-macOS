from pathlib import Path
import hashlib, shutil, datetime
root=Path('flutter/lib/desktop/pages'); src=Path(__file__).resolve().parent/'patch'
expected={'dttch_membership.dart': '0bd160345fc9327f7f439fe5a70f941922cdb362abdc8131980751e38cd90517', 'dttch_account_page.dart': 'e8c19dca3fc53b9a64997856c990a4c8992fa55c16428089bbd5fa0c15767e1c'}
for name,digest in expected.items():
 p=root/name
 if not p.is_file() or hashlib.sha256(p.read_bytes().replace(b'\r\n',b'\n')).hexdigest()!=digest: raise SystemExit('Source mismatch: '+str(p)+'; no changes made')
b=Path('backups')/('v721-orders-'+datetime.datetime.now().strftime('%Y%m%d-%H%M%S-%f')); b.mkdir(parents=True)
for name in expected: shutil.copy2(root/name,b/name)
for name in expected: shutil.copy2(src/name,root/name)
print('V7.2.1 orders UI applied. Backup:',b)
