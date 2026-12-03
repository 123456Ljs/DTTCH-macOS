import 'dart:ui' as ui;
import 'dart:typed_data';
import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:file_picker/file_picker.dart';
import '../../common.dart' hide Dialog;
import '../../common/widgets/login.dart' as account_login;
import '../../models/platform_model.dart';
import 'dttch_membership.dart';

Future<void> openDttchAccount(BuildContext context) async {
  await showDialog<void>(context: context, builder: (_) => const _Account());
}
class _Account extends StatefulWidget {
  const _Account();
  @override State<_Account> createState() => _AccountState();
}
class _AccountState extends State<_Account> {
  bool busy=false;
  String message='';
  bool messageError=false;
  String friendly(Object e) {
    final zh=locale=='zh-CN';
    final raw=e.toString().replaceFirst(RegExp(r'^Exception: '),'');
    final messages=<String,List<String>>{
      "Invalid or expired code":["验证码错误或已过期，请重新获取。", "Invalid or expired code. Request a new code."],
      "Username already in use":["该用户名已被使用，请更换用户名。","Username already in use."],
      "Account already exists":["用户名或邮箱已被使用，请更换或登录。", "Username or email already in use."],
      "Email already in use":["该邮箱已被使用。", "Email already in use."],
      "Invalid credentials":["账号不存在或密码错误。", "Incorrect account or password."],
      "Invalid password":["当前密码不正确。", "Incorrect current password."],
      "Invalid new password":["密码长度须为10–128个字符。", "Password must contain 10–128 characters."],
      "Invalid email":["邮箱无效或与当前邮箱相同。", "Invalid or unchanged email."],
      "Invalid request":["请检查填写的信息。", "Please check your information."],
      "Invalid display name":["昵称格式不正确。", "Invalid display name."],
      "Invalid image":["图片格式不正确。", "Invalid image."],
      "Use PNG up to 512x512 and 128 KiB":["请选择不超过512×512及128 KiB的PNG图片。", "Use PNG up to 512×512 and 128 KiB."],
      "Invalid session":["该会话不存在或已失效。", "Session unavailable."],
      "Account changed":["账号信息已变更，请重新登录。", "Account changed. Sign in again."],
      "Unauthorized":["登录状态已过期，请重新登录。", "Session expired. Sign in again."],
      "Wait 60 seconds":["请等待60秒后重新发送。", "Wait 60 seconds before resending."],
      "Try again later":["操作过于频繁，请稍后重试。", "Too many requests. Try again later."],
      "Email service unavailable":["邮件服务暂时不可用，请稍后重试。", "Email service unavailable."],
      "Request failed":["服务暂时不可用，请稍后重试。", "Service unavailable. Try again later."],
    };
    if(messages.containsKey(raw)) return messages[raw]![zh?0:1];
    if(e is TimeoutException || e is http.ClientException) return zh?'网络连接失败，请稍后重试。':'Network error. Try again.';
    return zh?'操作失败，请检查信息或稍后重试。':'Operation failed. Check your information or try again.';
  }

  Map<String,dynamic> profile={};
  List<dynamic> sessions=[];
  bool get logged => gFFI.userModel.isLogin;
  @override void initState(){super.initState(); if(logged) WidgetsBinding.instance.addPostFrameCallback((_) {if(mounted) run(load);});}
  Future<dynamic> request(String method,String path,[Map<String,dynamic>? body]) async {
    final base=Uri.parse(await bind.mainGetApiServer());
    if(base.scheme!='https'||base.host!='api.dttch.com'||base.userInfo.isNotEmpty||base.port!=443) throw Exception('请将 API 服务器设置为 https://api.dttch.com');
    final token=bind.mainGetLocalOption(key:'access_token');
    final req=http.Request(method,base.resolve(path))..followRedirects=false;
    req.headers['Content-Type']='application/json';
    if(logged && token.isNotEmpty) req.headers['Authorization']='Bearer $token';
    if(body!=null) req.body=jsonEncode(body);
    final client=http.Client();
    try {
      final res=await client.send(req).then(http.Response.fromStream).timeout(const Duration(seconds:30));
      final data=jsonDecode(utf8.decode(res.bodyBytes));
      if(res.statusCode<200||res.statusCode>=300) throw Exception(data is Map ? data['error']??'HTTP ${res.statusCode}' : 'HTTP ${res.statusCode}');
      return data;
    } finally {client.close();}
  }
  Future<void> run(Future<void> Function() action) async {
    if(busy||!mounted)return;
    setState((){busy=true;message='';messageError=false;});
    try {await action(); if(mounted)setState(()=>message=tr('操作成功','Success'));}
    catch(e){if(mounted)setState((){message=friendly(e);messageError=true;});}
    finally {if(mounted)setState(()=>busy=false);}
  }
  Future<void> load() async {
    final p=await request('GET','/api/account/profile');
    final s=await request('GET','/api/account/sessions');
    if(mounted)setState((){profile=Map<String,dynamic>.from(p);sessions=List<dynamic>.from(s);});
    gFFI.userModel.refreshCurrentUser();
  }
  Future<void> relogin() async {await gFFI.userModel.reset(resetOther:true);if(mounted)Navigator.of(context).pop();}
  String get locale => Localizations.localeOf(context).languageCode=='zh' ? 'zh-CN':'en';
  Future<void> form(String title,List<String> keys,Future<void> Function(Map<String,dynamic>) submit,{String? sendPurpose,bool terms=false}) async {
    final ctrls={for(final k in keys) k:TextEditingController()};
    bool accepted=false, working=false; String status=''; bool statusError=false; String? errorField;
    Timer? timer;
    DateTime? deadline;
    int remaining=0;
    final authFlow=sendPurpose=='register'||sendPurpose=='reset';
    try {final completed=await showDialog<bool>(context:context,barrierDismissible:false,builder:(ctx)=>StatefulBuilder(builder:(ctx,update){
      void cooldown(){
        timer?.cancel(); deadline=DateTime.now().add(const Duration(seconds:60));
        if(ctx.mounted)update(()=>remaining=60);
        timer=Timer.periodic(const Duration(seconds:1),(t){
          if(!ctx.mounted){t.cancel();return;}
          final n=(deadline!.difference(DateTime.now()).inMilliseconds/1000).ceil();
          update(()=>remaining=n>0?n:0);if(n<=0)t.cancel();
        });
      }
      Map<String,dynamic> values()=>{for(final e in ctrls.entries)e.key:e.value.text, 'locale':locale,if(terms)'accept_terms':accepted};
      Future<void> act(bool send) async {
        if(working||(send&&remaining>0))return;
        final v=values();
        final zh=locale=='zh-CN';
        String t(String cn,String en)=>zh?cn:en;
        void fail(String k,String msg)=>update((){errorField=k;status=msg;statusError=true;});
        if(!send && keys.contains('username') && !RegExp(r'^[a-zA-Z0-9_]{3,32}$').hasMatch(v['username'])){fail('username',t('用户名须为3–32位字母、数字或下划线。','Use 3–32 letters, digits or underscores.'));return;}
        if(keys.contains('email') && !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(v['email'])){fail('email',t('请输入有效邮箱地址。','Enter a valid email.'));return;}
        if(!send && keys.contains('password') && (v['password'].length<10 || v['password'].length>128)){fail('password',t('密码长度须为10–128个字符。','Password must contain 10–128 characters.'));return;}
        if(!send && keys.contains('code') && !RegExp(r'^\d{6}$').hasMatch(v['code'])){fail('code',t('请输入六位数字验证码。','Enter a six-digit code.'));return;}

        if(send && !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch((v['email']??'').toString().trim())){update((){status=t('请输入有效邮箱地址','Enter a valid email.');statusError=true;errorField='email';});return;}
        update((){working=true;status='';statusError=false;errorField=null;});
        try{
          if(send){
            if(sendPurpose=='email'){await request('POST','/api/account/email/send',{'email':v['email'],'current_password':v['current_password'],'locale':v['locale']});}
            else{await request('POST','/api/verification/send',{'email':v['email'],'purpose':sendPurpose,'locale':v['locale']});}
            if(ctx.mounted){cooldown();update(()=>status=t('已请求验证码，请检查邮箱','Code requested. Check your inbox.'));}
          }else{await submit(v);if(ctx.mounted)Navigator.of(ctx).pop(true);}
        }catch(e){if(ctx.mounted){if(send&&e.toString().contains('Wait 60 seconds'))cooldown();update((){status=friendly(e);statusError=true;final raw=e.toString();errorField=raw.contains('Username already in use')?'username':raw.contains('Invalid or expired code')?'code':raw.contains('Email already in use')||raw.contains('Invalid email')?'email':raw.contains('Invalid password')?'current_password':raw.contains('Invalid new password')?'password':null;});}}
        finally{if(ctx.mounted)update(()=>working=false);}
      }
      Widget field(String k)=>TextField(controller:ctrls[k],onChanged:(_){if(errorField==k)update((){errorField=null;status='';statusError=false;});},enabled:!working,obscureText:k.contains('password'),keyboardType:k=='email'?TextInputType.emailAddress:k=='code'?TextInputType.number:TextInputType.text,maxLength:k=='code'?6:null,decoration:InputDecoration(counterText:'',errorText:errorField==k?status:null,errorMaxLines:3,filled:true,fillColor:errorField==k?const Color(0xffFFF5F5):const Color(0xffF4F7FB),labelText:const {'username':'用户名','email':'邮箱','code':'六位验证码','password':'新密码（10–128字符）','current_password':'当前密码','display_name':'昵称'}[k],prefixIcon:Icon(k=='email'?Icons.mail_outline:k.contains('password')?Icons.lock_outline:k=='code'?Icons.shield_outlined:Icons.person_outline),border:OutlineInputBorder(borderRadius:BorderRadius.circular(12))));
      return Dialog(shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(22)),child:ConstrainedBox(constraints:const BoxConstraints(maxWidth:460),child:SingleChildScrollView(child:Padding(padding:const EdgeInsets.all(28),child:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:[
        Row(children:[const Icon(Icons.shield_outlined,color:Color(0xff1765D8),size:30),const SizedBox(width:12),Expanded(child:Text(title,style:const TextStyle(fontSize:24,fontWeight:FontWeight.w700))),IconButton(onPressed:working?null:()=>Navigator.of(ctx).pop(),icon:const Icon(Icons.close))]),
        const SizedBox(height:8),Text(authFlow?'DTTCH · 安全账号服务':'DTTCH · 账号设置',style:const TextStyle(color:Color(0xff667085))),const SizedBox(height:24),
        for(final k in keys) Padding(padding:const EdgeInsets.only(bottom:14),child:k=='code'&&sendPurpose!=null?Row(children:[Expanded(child:field(k)),const SizedBox(width:10),SizedBox(width:126,height:48,child:OutlinedButton(onPressed:working||remaining>0?null:()=>act(true),child:Text(remaining>0?'${remaining}s 后重发':'发送验证码')))]):field(k)),
        if(terms) CheckboxListTile(contentPadding:EdgeInsets.zero,value:accepted,onChanged:working?null:(v)=>update(()=>accepted=v??false),title:const Text('我同意注册并使用账号服务（测试版）',style:TextStyle(fontSize:13))),
        if(status.isNotEmpty && errorField==null) Padding(padding:const EdgeInsets.symmetric(vertical:10),child:Text(status,style:TextStyle(color:statusError?const Color(0xffDC2626):const Color(0xff16A34A)))),
        const SizedBox(height:12),SizedBox(height:48,child:FilledButton(style:FilledButton.styleFrom(backgroundColor:const Color(0xff1765D8),shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(12))),onPressed:working||(terms&&!accepted)?null:()=>act(false),child:Text(working?'处理中…':authFlow?title:'确认'))),
        const SizedBox(height:8),TextButton(onPressed:working?null:()=>Navigator.of(ctx).pop(),child:const Text('返回')),
      ])))));
    }));if(completed==true && sendPurpose=='register' && logged && mounted){Navigator.of(context).pop();}else if(completed==true && (title=='修改密码'||title=='更换邮箱')) await relogin();}finally{timer?.cancel();for(final c in ctrls.values)c.dispose();}
  }
  Widget action(String label,VoidCallback fn)=>OutlinedButton(onPressed:busy?null:fn,child:Text(label));
  Widget guestPage(BuildContext context) {
    final zh=locale=='zh-CN';
    String t(String cn,String en)=>zh?cn:en;
    final shape=RoundedRectangleBorder(borderRadius:BorderRadius.circular(12));
    return Dialog(
      insetPadding:const EdgeInsets.all(16),
      backgroundColor:Colors.white,
      shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(22)),
      clipBehavior:Clip.antiAlias,
      child:SizedBox(width:420,child:SingleChildScrollView(child:Column(
        mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:[
        Container(color:const Color(0xff101C2C),padding:const EdgeInsets.fromLTRB(24,8,24,22),child:Column(children:[
          Align(alignment:Alignment.centerRight,child:IconButton(tooltip:t('关闭','Close'),onPressed:()=>Navigator.of(context).pop(),icon:const Icon(Icons.close,color:Colors.white70))),
          Image.asset('assets/logo_dark.png',width:100,height:58,fit:BoxFit.contain),
          const SizedBox(height:8),const Text('DTTCH',style:TextStyle(color:Colors.white,fontSize:27,fontWeight:FontWeight.w700,letterSpacing:1.5)),
          const SizedBox(height:4),const Text('REMOTE ACCESS & CONTROL',style:TextStyle(color:Color(0xffA9BBD0),fontSize:10,letterSpacing:1)),
        ])),
        Padding(padding:const EdgeInsets.fromLTRB(28,24,28,20),child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
          Text(t('欢迎使用 DTTCH','Welcome to DTTCH'),textAlign:TextAlign.center,style:const TextStyle(color:Color(0xff101828),fontSize:23,fontWeight:FontWeight.w700)),
          const SizedBox(height:8),Text(t('安全连接，随时随地访问您的设备','Secure access to your devices, anywhere.'),textAlign:TextAlign.center,style:const TextStyle(color:Color(0xff667085),fontSize:13)),
          const SizedBox(height:24),
          SizedBox(height:48,child:FilledButton.icon(style:FilledButton.styleFrom(backgroundColor:const Color(0xff1765D8),foregroundColor:Colors.white,shape:shape),onPressed:(){Navigator.of(context).pop();account_login.loginDialog();},icon:const Icon(Icons.login),label:Text(t('登录账号','Sign in')))),
          const SizedBox(height:12),
          SizedBox(height:48,child:OutlinedButton.icon(style:OutlinedButton.styleFrom(foregroundColor:const Color(0xff1765D8),side:const BorderSide(color:Color(0xffD0D5DD)),shape:shape),onPressed:()=>form('注册账号',['username','email','password','code'],(v)async{await request('POST','/api/register',v);
            try {
              final data=await request('POST','/api/login',{'username':v['username'],'password':v['password'],'type':'account','device_name':isMacOS ? 'DTTCH macOS' : 'DTTCH Windows'});
              if(data is! Map<String,dynamic> || data['type']!='access_token' || data['access_token'] is! String || !RegExp(r'^[a-f0-9]{64}$').hasMatch(data['access_token'] as String) || data['user'] is! Map || (data['user']['name']??'').toString().isEmpty) throw Exception('Invalid login response');
              final resp=gFFI.userModel.getLoginResponseFromAuthBody(data);
              await bind.mainSetLocalOption(key:'access_token',value:resp.access_token!);
              await bind.mainSetLocalOption(key:'user_info',value:jsonEncode(resp.user));
              gFFI.userModel.refreshCurrentUser();
            } catch (_) {
              await gFFI.userModel.reset();
              if(mounted)setState(()=>message=t('注册成功，自动登录失败，请手动登录','Account created. Automatic sign-in failed. Please sign in.'));
            }},sendPurpose:'register',terms:true),icon:const Icon(Icons.person_add_alt_1),label:Text(t('注册新账号','Create account')))),
          const SizedBox(height:6),TextButton(onPressed:()=>form('找回密码',['email','password','code'],(v)async{await request('POST','/api/password/reset',v);if(mounted)setState(()=>message=t('密码已重置，请登录','Password reset. Please sign in.'));},sendPurpose:'reset'),child:Text(t('忘记密码？','Forgot password?'),style:const TextStyle(color:Color(0xff1765D8)))),
          if(message.isNotEmpty) Padding(padding:const EdgeInsets.only(bottom:8),child:Text(message,textAlign:TextAlign.center,style:const TextStyle(color:Color(0xff1765D8)))),
          const Divider(color:Color(0xffEAECF0)),const SizedBox(height:8),
          Row(mainAxisAlignment:MainAxisAlignment.center,children:[const Icon(Icons.shield_outlined,size:16,color:Color(0xff667085)),const SizedBox(width:6),Text(t('账号安全 · 隐私保护','Account security · Privacy'),style:const TextStyle(color:Color(0xff667085),fontSize:12))]),
          const SizedBox(height:8),const Text('© 2026 Dttch Inc.',textAlign:TextAlign.center,style:TextStyle(color:Color(0xff98A2B3),fontSize:11)),
        ])),
      ]))),
    );
  }
  String tr(String cn,String en)=>locale=='zh-CN'?cn:en;
  String date(dynamic value){final d=DateTime.tryParse('${value??''}')?.toLocal();if(d==null)return tr('未设置','Not set');String pad(int n)=>n.toString().padLeft(2,'0');return '${d.year}-${pad(d.month)}-${pad(d.day)} ${pad(d.hour)}:${pad(d.minute)}';}
  Widget section(String title,List<Widget> rows)=>Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[Padding(padding:const EdgeInsets.only(top:16,bottom:8),child:Text(title,style:const TextStyle(fontWeight:FontWeight.w700,color:Color(0xff344054)))),Container(decoration:BoxDecoration(color:Colors.white,borderRadius:BorderRadius.circular(14),border:Border.all(color:const Color(0xffE4E7EC))),child:Column(children:rows))]);
  Widget tile(IconData icon,String title,String subtitle,VoidCallback? tap)=>ListTile(leading:Icon(icon,color:const Color(0xff1765D8)),title:Text(title),subtitle:Text(subtitle),trailing:tap==null?null:const Icon(Icons.chevron_right),onTap:busy?null:tap);
  Future<void> upload() async {
    final f=await FilePicker.platform.pickFiles(type:FileType.custom,allowedExtensions:['png','jpg','jpeg','webp','bmp'],withData:true);
    if(f==null||!mounted)return;
    final bytes=f.files.single.bytes;
    if(bytes==null||bytes.length>20*1024*1024)throw Exception(tr('请选择不超过20MB的图片','Choose an image up to 20 MB'));
    ui.Image? source;
    Uint8List? result;
    try {
      final codec=await ui.instantiateImageCodec(bytes);
      try {source=(await codec.getNextFrame()).image;} finally {codec.dispose();}
      final image=source!;
      final side=(image.width<image.height?image.width:image.height).toDouble();
      final src=Rect.fromLTWH((image.width-side)/2,(image.height-side)/2,side,side);
      for(final size in [512,448,384,320,256,192,128,96,64]) {
        final recorder=ui.PictureRecorder();
        final canvas=Canvas(recorder);
        canvas.drawImageRect(image,src,Rect.fromLTWH(0,0,size.toDouble(),size.toDouble()),Paint()..filterQuality=FilterQuality.high);
        final picture=recorder.endRecording();
        try {
          final output=await picture.toImage(size,size);
          try {
            final data=await output.toByteData(format:ui.ImageByteFormat.png);
            if(data!=null&&data.lengthInBytes<=131072){result=data.buffer.asUint8List(data.offsetInBytes,data.lengthInBytes);break;}
          } finally {output.dispose();}
        } finally {picture.dispose();}
      }
    } catch (_) {throw Exception(tr('无法处理该图片，请选择其他图片。','Unable to process image. Choose another image.'));}
    finally {source?.dispose();}
    if(result==null)throw Exception(tr('图片压缩失败，请选择其他图片。','Image compression failed. Choose another image.'));
    if(!mounted)return;
    await request('PUT','/api/account/avatar',{'image':base64Encode(result)});
    final old='${profile['avatar']??''}';if(old.isNotEmpty)await NetworkImage(old).evict();
    await load();
  }
  @override Widget build(BuildContext context){if(!logged)return guestPage(context);final name='${profile['display_name']??gFFI.userModel.displayName.value}';final avatar='${profile['avatar']??''}';final plan='${profile['plan']??''}';return Dialog(insetPadding:const EdgeInsets.all(16),clipBehavior:Clip.antiAlias,shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(20)),child:SizedBox(width:520,child:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:[
    Container(color:const Color(0xff101C2C),padding:const EdgeInsets.all(20),child:Column(children:[Row(children:[Text(tr('个人中心','Account center'),style:const TextStyle(color:Colors.white,fontSize:20,fontWeight:FontWeight.bold)),const Spacer(),IconButton(onPressed:busy?null:()=>run(load),icon:const Icon(Icons.refresh,color:Colors.white70)),IconButton(onPressed:busy?null:()=>Navigator.of(context).pop(),icon:const Icon(Icons.close,color:Colors.white70))]),Row(children:[CircleAvatar(radius:30,backgroundColor:const Color(0xff25486F),child:ClipOval(child:avatar.startsWith('https://api.dttch.com/api/account/avatar/')?Image.network(avatar,width:60,height:60,fit:BoxFit.cover,errorBuilder:(_,__,___)=>const Icon(Icons.person,color:Colors.white)):const Icon(Icons.person,color:Colors.white,size:32))),const SizedBox(width:14),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(name,style:const TextStyle(color:Colors.white,fontSize:19,fontWeight:FontWeight.bold)),Text('${profile['email']??''}',style:const TextStyle(color:Colors.white70)),Text(profile['is_admin']==true?tr('管理员','Administrator'):tr('普通账号','Standard account'),style:const TextStyle(color:Colors.white70))]))])])),
    if(busy)const LinearProgressIndicator(),Padding(padding:const EdgeInsets.all(18),child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
    Container(padding:const EdgeInsets.all(16),decoration:BoxDecoration(color:const Color(0xffEDF2F9),borderRadius:BorderRadius.circular(14)),child:Row(children:[const Icon(Icons.workspace_premium,color:Color(0xff1765D8),size:32),const SizedBox(width:12),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(plan=='pro'?tr('专业版','Pro'):plan=='free'?tr('免费版','Free'):plan,style:const TextStyle(fontSize:18,fontWeight:FontWeight.bold)),Text(profile['plan_expires']==null?tr('无固定到期时间','No fixed expiry'):date(profile['plan_expires']))]))])),
    section(tr('订单管理','Orders'),[tile(Icons.receipt_long,tr('我的订单','My orders'),tr('查看会员购买记录','View membership orders'),()=>openDttchOrders(context))]),
    section(tr('个人资料','Profile'),[tile(Icons.image_outlined,tr('上传头像','Upload avatar'),tr('选择图片后自动裁剪与压缩','Automatically crop and compress selected image'),()=>run(upload)),if(avatar.isNotEmpty)tile(Icons.delete_outline,tr('删除头像','Remove avatar'),'',()=>run(()async{await request('DELETE','/api/account/avatar');await load();})),tile(Icons.person_outline,tr('用户昵称','Display name'),name,()=>form('修改昵称',['display_name'],(v)async{await request('PATCH','/api/account/profile',v);await load();})),tile(Icons.alternate_email,tr('账号名称','Username'),'${profile['name']??''}',null),tile(Icons.mail_outline,tr('绑定邮箱','Email'),'${profile['email']??''}',()=>form('更换邮箱',['current_password','email','code'],(v)async{await request('POST','/api/account/email',v);},sendPurpose:'email'))]),
    section(tr('账号与安全','Security'),[tile(Icons.lock_outline,tr('修改密码','Change password'),tr('修改登录密码','Manage sign-in password'),()=>form('修改密码',['current_password','password'],(v)async{await request('POST','/api/account/password',v);}))]),
    section(tr('登录会话（非远程控制连接）','Sign-in sessions (not remote connections)'),[for(final s in sessions) ListTile(leading:const Icon(Icons.computer,color:Color(0xff1765D8)),title:Text('${s['device_name']??tr('未知设备','Unknown device')}${s['current']==true?tr('（当前）',' (current)'):''}'),subtitle:Text(date(s['expires'])),trailing:s['current']==true?null:TextButton(onPressed:busy?null:()=>run(()async{await request('DELETE','/api/account/sessions/${s['id']}');await load();}),child:Text(tr('注销','Revoke')))),TextButton(onPressed:busy?null:()=>run(()async{await request('POST','/api/account/sessions/revoke-others',{});await load();}),child:Text(tr('注销其他会话','Revoke other sessions'),style:const TextStyle(color:Color(0xffDC2626))))]),
    if(message.isNotEmpty)Padding(padding:const EdgeInsets.all(12),child:Text(message,style:TextStyle(color:messageError?const Color(0xffDC2626):const Color(0xff16A34A)))),const SizedBox(height:12),OutlinedButton(onPressed:busy?null:()=>run(()async{await request('POST','/api/logout',{});await relogin();}),child:Text(tr('退出登录','Sign out'),style:const TextStyle(color:Color(0xffDC2626)))),const SizedBox(height:8),const Text('© 2026 Dttch Inc.',textAlign:TextAlign.center,style:TextStyle(color:Colors.grey,fontSize:11))]))]))));}
}
