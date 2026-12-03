from pathlib import Path
import hashlib,json,shutil,datetime,sys
root=Path.cwd(); package=Path(__file__).resolve().parent/'v8patch'; manifest=json.loads((package/'manifest.json').read_text())
def digest(b): return hashlib.sha256(b.replace(b'\r\n',b'\n')).hexdigest()
if len(sys.argv)>1 and sys.argv[1]=='--rollback':
    if len(sys.argv)!=3: raise SystemExit('Usage: python Apply-V8.py --rollback BACKUP_DIRECTORY')
    backup=Path(sys.argv[2]); assert all((backup/p).is_file() for p in manifest)
    for p in manifest: shutil.copy2(backup/p,root/p)
    print('Rollback complete'); raise SystemExit(0)
for p,m in manifest.items():
    if not (root/p).is_file() or digest((root/p).read_bytes()) not in (m['before'],m['after']): raise SystemExit('Source mismatch: '+p+'; no changes made')
    if digest((package/p).read_bytes())!=m['after']: raise SystemExit('Corrupt patch: '+p)
if all(digest((root/p).read_bytes())==m['after'] for p,m in manifest.items()): print('Already applied'); raise SystemExit(0)
backup=root/'dttch-backups'/('V8-'+datetime.datetime.now().strftime('%Y%m%d-%H%M%S-%f'))
for p in manifest:
    (backup/p).parent.mkdir(parents=True,exist_ok=True); shutil.copy2(root/p,backup/p)
try:
    for p in manifest: shutil.copy2(package/p,root/p)
except Exception:
    for p in manifest: shutil.copy2(backup/p,root/p)
    raise
print('Applied. Backup:',backup)
