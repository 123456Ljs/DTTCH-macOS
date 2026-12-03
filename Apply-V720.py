from pathlib import Path
import hashlib, shutil, datetime
p=Path('flutter/lib/desktop/pages/dttch_membership.dart'); src=Path(__file__).resolve().parent/'v72/dttch_membership.dart'
assert p.is_file(), 'Install V7.1 first'
assert '支付尚未开放' in p.read_text(encoding='utf-8'), 'Source mismatch; no changes made'
b=Path('backups')/('v720-'+datetime.datetime.now().strftime('%Y%m%d-%H%M%S-%f'));b.mkdir(parents=True);shutil.copy2(p,b/p.name);shutil.copy2(src,p);print('V7.2 preview applied',b)
