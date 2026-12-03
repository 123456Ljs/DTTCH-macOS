from pathlib import Path
import hashlib, shutil, datetime
root=Path(__file__).resolve().parent
rel='flutter/lib/desktop/pages/desktop_home_page.dart'
new='flutter/lib/desktop/pages/dttch_account_page.dart'
if not (root/rel).is_file() or hashlib.sha256((root/rel).read_bytes()).hexdigest()!='0b406bae2b7bb01ad4acf7324d695cea2dd13ae98e36a9da14c443b4ee515ebf':
 raise SystemExit('Source mismatch; no changes made')
if (root/new).exists(): raise SystemExit('Account page already exists; no changes made')
backup=root.parent/('Dttch-V623-Backup-'+datetime.datetime.now().strftime('%Y%m%d-%H%M%S'))
(backup/rel).parent.mkdir(parents=True,exist_ok=True)
shutil.copy2(root/rel,backup/rel)
for f in [rel,new]: shutil.copy2(root/'patch'/f,root/f)
print('Applied; backup:',backup)
