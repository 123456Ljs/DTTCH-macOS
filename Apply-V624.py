from pathlib import Path
import hashlib, shutil, datetime
root=Path(__file__).resolve().parent
rel='flutter/lib/desktop/pages/dttch_account_page.dart'
p=root/rel
if not p.is_file() or hashlib.sha256(p.read_bytes()).hexdigest()!='7dd164dac789406534691d21072a28d2b31ba519eb3a139df91a27d24cbad677': raise SystemExit('Source mismatch; no changes made')
b=root.parent/('Dttch-V624-Backup-'+datetime.datetime.now().strftime('%Y%m%d-%H%M%S'))/rel
b.parent.mkdir(parents=True,exist_ok=True)
shutil.copy2(p,b)
shutil.copy2(root/'patch'/rel,p)
print('Applied; backup:',b)
