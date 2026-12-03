import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:file_picker/file_picker.dart';
import '../../common.dart';
import '../../models/platform_model.dart';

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
    setState((){busy=true;message='';});
    try {await action(); if(mounted)setState(()=>message='操作成功');}
    catch(e){if(mounted)setState(()=>message=e.toString());}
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
    bool accepted=false, working=false; String status='';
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
        if(send && !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch((v['email']??'').toString().trim())){update(()=>status='请输入有效邮箱地址');return;}
        update((){working=true;status='';});
        try{
          if(send){
            if(sendPurpose=='email'){await request('POST','/api/account/email/send',{'email':v['email'],'current_password':v['current_password'],'locale':v['locale']});}
            else{await request('POST','/api/verification/send',{'email':v['email'],'purpose':sendPurpose,'locale':v['locale']});}
            if(ctx.mounted){cooldown();update(()=>status='已请求验证码，请检查邮箱');}
          }else{await submit(v);if(ctx.mounted)Navigator.of(ctx).pop(true);}
        }catch(e){if(ctx.mounted){if(send&&e.toString().contains('Wait 60 seconds'))cooldown();update(()=>status=e.toString());}}
        finally{if(ctx.mounted)update(()=>working=false);}
      }
      Widget field(String k)=>TextField(controller:ctrls[k],enabled:!working,obscureText:k.contains('password'),keyboardType:k=='email'?TextInputType.emailAddress:k=='code'?TextInputType.number:TextInputType.text,maxLength:k=='code'?6:null,decoration:InputDecoration(counterText:'',filled:true,fillColor:const Color(0xffF4F7FB),labelText:const {'username':'用户名','email':'邮箱','code':'六位验证码','password':'新密码（10–128字符）','current_password':'当前密码','display_name':'昵称'}[k],prefixIcon:Icon(k=='email'?Icons.mail_outline:k.contains('password')?Icons.lock_outline:k=='code'?Icons.shield_outlined:Icons.person_outline),border:OutlineInputBorder(borderRadius:BorderRadius.circular(12))));
      return Dialog(shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(22)),child:ConstrainedBox(constraints:const BoxConstraints(maxWidth:460),child:SingleChildScrollView(child:Padding(padding:const EdgeInsets.all(28),child:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:[
        Row(children:[const Icon(Icons.shield_outlined,color:Color(0xff1765D8),size:30),const SizedBox(width:12),Expanded(child:Text(title,style:const TextStyle(fontSize:24,fontWeight:FontWeight.w700))),IconButton(onPressed:working?null:()=>Navigator.of(ctx).pop(),icon:const Icon(Icons.close))]),
        const SizedBox(height:8),Text(authFlow?'DTTCH · 安全账号服务':'DTTCH · 账号设置',style:const TextStyle(color:Color(0xff667085))),const SizedBox(height:24),
        for(final k in keys) Padding(padding:const EdgeInsets.only(bottom:14),child:k=='code'&&sendPurpose!=null?Row(children:[Expanded(child:field(k)),const SizedBox(width:10),SizedBox(width:126,height:48,child:OutlinedButton(onPressed:working||remaining>0?null:()=>act(true),child:Text(remaining>0?'${remaining}s 后重发':'发送验证码')))]):field(k)),
        if(terms) CheckboxListTile(contentPadding:EdgeInsets.zero,value:accepted,onChanged:working?null:(v)=>update(()=>accepted=v??false),title:const Text('我同意注册并使用账号服务（测试版）',style:TextStyle(fontSize:13))),
        if(status.isNotEmpty) Padding(padding:const EdgeInsets.symmetric(vertical:10),child:Text(status,style:const TextStyle(color:Color(0xff475467)))),
        const SizedBox(height:12),SizedBox(height:48,child:FilledButton(style:FilledButton.styleFrom(backgroundColor:const Color(0xff1765D8),shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(12))),onPressed:working||(terms&&!accepted)?null:()=>act(false),child:Text(working?'处理中…':authFlow?title:'确认'))),
        const SizedBox(height:8),TextButton(onPressed:working?null:()=>Navigator.of(ctx).pop(),child:const Text('返回')),
      ])))));
    }));if(completed==true && (title=='修改密码'||title=='更换邮箱')) await relogin();}finally{timer?.cancel();for(final c in ctrls.values)c.dispose();}
  }
  Widget action(String label,VoidCallback fn)=>OutlinedButton(onPressed:busy?null:fn,child:Text(label));
  @override Widget build(BuildContext context)=>AlertDialog(title:const Text('DTTCH · 个人中心'),content:SizedBox(width:620,height:logged?450:240,child:SingleChildScrollView(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
    if(busy)const LinearProgressIndicator(),
    if(!logged) ...[
      const Text('欢迎使用 DTTCH',style:TextStyle(fontSize:24,fontWeight:FontWeight.bold)),const SizedBox(height:8),const Text('创建账号或恢复账号访问权限'),const SizedBox(height:24),
      action('注册账号',()=>form('注册账号',['username','email','password','code'],(v)async{await request('POST','/api/register',v);if(mounted)setState(()=>message='注册成功，请返回登录');},sendPurpose:'register',terms:true)),
      const SizedBox(height:12),
      action('找回密码',()=>form('找回密码',['email','password','code'],(v)async{await request('POST','/api/password/reset',v);if(mounted)setState(()=>message='密码已重置，请登录');},sendPurpose:'reset')),
    ] else ...[
      Text('${profile['display_name']??gFFI.userModel.displayName.value}',style:Theme.of(context).textTheme.headlineSmall),
      Text('账号：${profile['name']??''}'),Text('邮箱：${profile['email']??''}'),Text('套餐：${profile['plan']??''}  到期：${profile['plan_expires']??'未设置'}'),
      const Divider(),Wrap(spacing:8,runSpacing:8,children:[
        action('刷新',()=>run(load)),
        action('修改昵称',()=>form('修改昵称',['display_name'],(v)async{await request('PATCH','/api/account/profile',v);await load();})),
        action('上传头像',()=>run(()async{final f=await FilePicker.platform.pickFiles(type:FileType.custom,allowedExtensions:['png'],withData:true);if(f==null)return;final b=f.files.single.bytes;if(b==null||b.length>131072)throw Exception('请选择不超过128 KiB的PNG');await request('PUT','/api/account/avatar',{'image':base64Encode(b)});await load();})),
        action('删除头像',()=>run(()async{await request('DELETE','/api/account/avatar');await load();})),
        action('修改密码',()=>form('修改密码',['current_password','password'],(v)async{await request('POST','/api/account/password',v);},)),
        action('更换邮箱',()=>form('更换邮箱',['current_password','email','code'],(v)async{await request('POST','/api/account/email',v);},sendPurpose:'email')),
        action('注销其他会话',()=>run(()async{await request('POST','/api/account/sessions/revoke-others',{});await load();})),
      ]),const Divider(),const Text('登录会话（账号登录，不代表远程控制连接）'),
      for(final s in sessions) ListTile(title:Text('${s['device_name']??'未知设备'}${s['current']==true?'（当前）':''}'),subtitle:Text('到期：${s['expires']}'),trailing:s['current']==true?null:TextButton(onPressed:busy?null:()=>run(()async{await request('DELETE','/api/account/sessions/${s['id']}');await load();}),child:const Text('注销'))),
    ],Text(message),
  ]))),actions:[TextButton(onPressed:busy?null:()=>Navigator.of(context).pop(),child:const Text('关闭'))]);
}
