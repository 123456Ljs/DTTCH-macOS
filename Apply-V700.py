from pathlib import Path
import shutil,datetime
p=Path('flutter/lib/common.dart')
s=p.read_bytes().decode('utf-8'); marker='// DTTCH V7 login gate'
if marker in s: print('Already applied'); raise SystemExit(0)
anchor="  if (isFileTransfer) {"
start=s.index('connectMainDesktop(String id,'); pos=s.index(anchor,start)
code='''  // DTTCH V7 login gate
  final token = bind.mainGetLocalOption(key: 'access_token');
  if (token.isEmpty) {
    showToast('请先登录 DTTCH / Please sign in first');
    return;
  }
  try {
    final response = await http.get(Uri.parse('https://api.dttch.com/api/membership'), headers: {'Authorization': 'Bearer $token'}).timeout(const Duration(seconds: 10));
    if (response.statusCode != 200) {
      showToast('登录验证失败，请重新登录 / Please sign in again');
      return;
    }
  } catch (_) {
    showToast('账号服务暂不可用 / Account service unavailable');
    return;
  }
'''
assert 'import \'package:flutter_hbb/utils/http_service.dart\' as http;' in s
b=Path('backups')/('v700-'+datetime.datetime.now().strftime('%Y%m%d-%H%M%S-%f')); b.mkdir(parents=True); shutil.copy2(p,b/p.name)
p.write_bytes((s[:pos]+code+s[pos:]).encode('utf-8')); print('V7 preview login gate installed; backup:',b)
