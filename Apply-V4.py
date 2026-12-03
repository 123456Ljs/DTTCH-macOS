from pathlib import Path
import json, datetime, shutil, sys
root=Path(__file__).resolve().parent
changes=json.loads((root/'V4-changes.json').read_text(encoding='utf-8'))
backup=root.parent/('Dttch-V4-Backup-'+datetime.datetime.now().strftime('%Y%m%d-%H%M%S-%f'))
pending=[]
for rel,(old,new) in changes.items():
 p=root/rel
 if not p.is_file(): sys.exit('Missing: '+str(p))
 current=p.read_text(encoding='utf-8')
 if current==new: continue
 if current!=old: sys.exit('Source mismatch: '+str(p)+'; no files changed')
 pending.append((rel,p,new))
if not (root/'flutter/assets/logo.png').is_file(): sys.exit('Missing logo; no files changed')
for rel,p,new in pending:
 dest=backup/rel;dest.parent.mkdir(parents=True,exist_ok=True);shutil.copy2(p,dest)
try:
 for rel,p,new in pending: p.write_text(new,encoding='utf-8')
except Exception:
 for rel,p,new in pending: shutil.copy2(backup/rel,p)
 raise
print('V4 integrated applied. Backup: '+str(backup) if pending else 'V4 integrated already applied.')
