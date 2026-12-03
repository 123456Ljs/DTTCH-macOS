from pathlib import Path
import datetime,shutil
root=Path('flutter/lib'); src=Path(__file__).resolve().parent/'v71'
home=root/'desktop/pages/desktop_home_page.dart'; model=root/'models/model.dart'; helper=root/'desktop/pages/dttch_membership.dart'
changes={}
def read(p): return p.read_text(encoding='utf-8')
def replace(s,a,b):
 if s.count(a)!=1: raise SystemExit('Source mismatch: '+a[:100])
 return s.replace(a,b,1)
s=read(home)
if 'openDttchMembership(context)' not in s:
 s=replace(s,"import 'dttch_account_page.dart';","import 'dttch_account_page.dart';\nimport 'dttch_membership.dart';")
 a="TextButton(onPressed: () => openDttchAccount(context), child: const Text('个人中心', style: TextStyle(color: Colors.white))),"
 s=replace(s,a,"TextButton(onPressed: () => openDttchMembership(context), style: TextButton.styleFrom(backgroundColor: const Color(0xffF2D08A), foregroundColor: const Color(0xff65430E)), child: Text(u.plan.value == 'pro' ? '会员管理' : '升级专业版')),\n            "+a)
 changes[home]=s
s=read(model)
if '// DTTCH V710 lease' not in s:
 s=replace(s,'class FFI {',"class FFI {\n  // DTTCH V710 lease\n  String? _dttchLease;\n  Timer? _dttchHeartbeat;\n  bool _dttchChecking = false;\n  int _dttchGeneration = 0;\n  Future<void> _dttchRelease() async {\n    _dttchHeartbeat?.cancel(); _dttchHeartbeat = null;\n    final lease = _dttchLease; _dttchLease = null;\n    if (lease != null) { try { await membershipRequest('POST','/api/remote/release',{'lease':lease}); } catch (_) {} }\n  }\n")
 s=replace(s,"import 'platform_model.dart';","import 'platform_model.dart';\nimport '../desktop/pages/dttch_membership.dart';")
 a="    String loginMethod = '',\n  }) {\n    closed = false;"
 b="""    String loginMethod = '',
  }) async {
    final generation = ++_dttchGeneration;
    closed = false;
    if (isDesktop) {
      await _dttchRelease();
      try {
        final data = await membershipRequest('POST','/api/remote/acquire',{'peer':id.replaceAll(' ','')});
        final lease = data['lease'] as String;
        if (closed || generation != _dttchGeneration) {
          try { await membershipRequest('POST','/api/remote/release',{'lease':lease}); } catch (_) {}
          return;
        }
        _dttchLease = lease;
        _dttchHeartbeat = Timer.periodic(const Duration(seconds:20), (_) async {
          if (_dttchChecking || _dttchLease != lease) return;
          _dttchChecking = true;
          try { await membershipRequest('POST','/api/remote/heartbeat',{'lease':lease}); }
          catch (_) { if (_dttchLease == lease) { await close(); showToast('远程授权失效，连接已断开'); } }
          finally { _dttchChecking = false; }
        });
      } catch(e) {
        showToast(e.toString().contains('DEVICE_LIMIT') ? '免费版最多同时控制3台设备，请升级专业版' : '远程授权失败，请登录并检查网络');
        return;
      }
    }"""
 s=replace(s,a,b)
 s=replace(s,'Future<void> close({bool closeSession = true}) async {\n    closed = true;', 'Future<void> close({bool closeSession = true}) async {\n    closed = true;\n    ++_dttchGeneration;\n    unawaited(_dttchRelease());')
 changes[model]=s
changes[helper]=read(src/'dttch_membership.dart')
b=Path('backups')/('v710-'+datetime.datetime.now().strftime('%Y%m%d-%H%M%S-%f'))
for p in changes:
 if p.exists():
  dest=b/p;dest.parent.mkdir(parents=True,exist_ok=True);shutil.copy2(p,dest)
for p,s in changes.items(): p.write_text(s,encoding='utf-8')
print('V7.1 preview applied. Backup:',b)
