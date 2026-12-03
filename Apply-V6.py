from pathlib import Path
import hashlib, shutil, datetime
root=Path(__file__).resolve().parent
expected={'flutter/lib/common/hbbs/hbbs.dart': '5671fdbbf0bb843f2c598bf66f04ba66cdefa049250fd026bd0326c251c52d25', 'flutter/lib/models/user_model.dart': '559e8ca722023df915340573261eaea5f4c7aad350bcb6951961afbff3f22715', 'flutter/lib/desktop/pages/desktop_home_page.dart': '43185a347e14c905636a34bbc4cd442f12916bb97bfd36b6ea20a75de34f351a'}
for rel,h in expected.items():
 p=root/rel
 if not p.is_file() or hashlib.sha256(p.read_bytes()).hexdigest()!=h:
  raise SystemExit('Source mismatch: '+rel+'; no changes made')
backup=root.parent/('Dttch-V6-Backup-'+datetime.datetime.now().strftime('%Y%m%d-%H%M%S'))
for rel in expected:
 b=backup/rel; b.parent.mkdir(parents=True,exist_ok=True); shutil.copy2(root/rel,b)
for rel in expected: shutil.copy2(root/'patch'/rel,root/rel)
print('Applied. Backup:',backup)
