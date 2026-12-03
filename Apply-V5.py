from pathlib import Path
import json, datetime, shutil, sys
root=Path(__file__).resolve().parent
changes=json.loads((root/'V5-changes.json').read_text(encoding='utf-8'))
pending=[]
for rel,(old,new) in changes.items():
 p=root/rel
 if not p.is_file(): sys.exit('Missing: '+str(p))
 current=p.read_text(encoding='utf-8')
 if current==new: continue
 if current!=old: sys.exit('Source mismatch: '+str(p)+'; no files changed')
 pending.append((rel,p,new))
rel='flutter/lib/desktop/pages/file_manager_page.dart'
p=root/rel
if not p.is_file(): sys.exit('Missing: '+str(p))
current=p.read_text(encoding='utf-8')
a,b=('color: Theme.of(context).cardColor,\n        borderRadius: BorderRadius.all(\n          Radius.circular(15.0),\n        ),', 'color: Theme.of(context).cardColor,\n        border: Border.all(color: const Color(0xFFDCE4EF)),\n        borderRadius: BorderRadius.all(\n          Radius.circular(15.0),\n        ),')
if b not in current:
 if current.count(a)!=1: sys.exit('Source mismatch: '+str(p)+'; no files changed')
 pending.append((rel,p,current.replace(a,b,1)))
if not (root/'flutter/assets/logo_dark.png').is_file(): sys.exit('Missing original logo; no files changed')
backup=root.parent/('Dttch-V5-Backup-'+datetime.datetime.now().strftime('%Y%m%d-%H%M%S-%f'))
for rel,p,new in pending:
 dest=backup/rel; dest.parent.mkdir(parents=True,exist_ok=True); shutil.copy2(p,dest)
try:
 for rel,p,new in pending: p.write_text(new,encoding='utf-8')
except Exception:
 for rel,p,new in pending: shutil.copy2(backup/rel,p)
 raise
print('V5 UI applied. Backup: '+str(backup) if pending else 'V5 UI already applied.')
