import 'dart:convert';
import 'dart:async';
import 'package:flutter_hbb/models/model.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_hbb/common.dart' hide Dialog;
import 'package:flutter_hbb/models/platform_model.dart';

Future<dynamic> membershipRequest(String method,String path,[Map<String,dynamic>? body]) async {
 final token=bind.mainGetLocalOption(key:'access_token');
 if(token.isEmpty) throw Exception('请先登录 DTTCH');
 final req=http.Request(method,Uri.parse('https://api.dttch.com$path'))..followRedirects=false;
 req.headers.addAll({'Authorization':'Bearer $token','Content-Type':'application/json'});
 if(body!=null) req.body=jsonEncode(body);
 final client=http.Client();
 try {final res=await client.send(req).then(http.Response.fromStream).timeout(const Duration(seconds:10));
 final data=jsonDecode(utf8.decode(res.bodyBytes));
 if(res.statusCode>=300) throw Exception(data is Map?data['error']:'请求失败');
 return data;} finally {client.close();}
}
Future<void> openDttchMembership(BuildContext context) async {
 await showDialog<void>(context:context,builder:(_)=>const _Membership());
}
class _Membership extends StatefulWidget {
 const _Membership();
 @override State<_Membership> createState()=>_MembershipState();
}
class _MembershipState extends State<_Membership> {
 List<dynamic> plans=[]; String channel='wechat'; bool busy=false; String message='';
 @override void initState(){super.initState();load();}
 Future<void> load([String? plan]) async {
 if(busy)return;setState((){busy=true;message='';});
 try {
 if(plan!=null) { final payment=await membershipRequest('POST','/api/payments/start',{'plan':plan,'channel':channel}); if(!mounted)return; await showDialog<void>(context:context,builder:(_)=>_Payment(payment:payment)); }
 final p=await membershipRequest('GET','/api/plans');
 if(mounted)setState((){plans=List<dynamic>.from(p);});
 }catch(e){if(mounted)setState(()=>message=e.toString());}finally{if(mounted)setState(()=>busy=false);}
 }
 String name(dynamic id)=>{'month':'月度会员','quarter':'季度会员','year':'年度会员'}[id]??'$id';
 @override Widget build(BuildContext context)=>Dialog(child:SizedBox(width:520,child:SingleChildScrollView(child:Padding(padding:const EdgeInsets.all(24),child:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:[
 Row(children:[const Icon(Icons.workspace_premium,color:Color(0xff1765D8)),const SizedBox(width:8),const Expanded(child:Text('DTTCH Pro',style:TextStyle(fontSize:24,fontWeight:FontWeight.bold))),IconButton(onPressed:()=>Navigator.pop(context),icon:const Icon(Icons.close))]),
 const Text('不限设备数量 · 不限连接时长'),const SizedBox(height:16),
 Row(children:[Expanded(child:RadioListTile<String>(title:const Text('微信支付'),value:'wechat',groupValue:channel,onChanged:busy?null:(v)=>setState(()=>channel=v!))),Expanded(child:RadioListTile<String>(title:const Text('支付宝'),value:'alipay',groupValue:channel,onChanged:busy?null:(v)=>setState(()=>channel=v!)))]),
 for(final p in plans) Card(child:ListTile(title:Text(name(p['id'])),subtitle:Text('${p['days']} 天'),trailing:ElevatedButton(onPressed:busy?null:()=>load(p['id'] as String),child:Text('¥${(p['amount'] as num)/100}')))),
 const Text('扫码支付成功后自动开通或续费。'),
 if(busy) const LinearProgressIndicator(),if(message.isNotEmpty)Text(message,style:const TextStyle(color:Colors.red)),TextButton(onPressed:busy?null:()=>load(),child:const Text('刷新'))
 ])))));
}

class _Payment extends StatefulWidget {
 final dynamic payment; const _Payment({required this.payment});
 @override State<_Payment> createState()=>_PaymentState();
}
class _PaymentState extends State<_Payment>{
 Timer? timer; bool checking=false,paid=false; String message='等待支付';
 @override void initState(){super.initState();timer=Timer.periodic(const Duration(seconds:2),(_)=>check());}
 Future<void> check() async {if(checking||paid||!mounted)return;checking=true;try{final d=await membershipRequest('GET','/api/payments/${widget.payment['id']}');if(!mounted)return;if(d['status']=='paid'){timer?.cancel();gFFI.userModel.refreshCurrentUser();setState((){paid=true;message='支付成功，会员已开通或续费';});}else{setState(()=>message='等待支付');}}catch(_){if(mounted)setState(()=>message='查询失败，正在重试，请勿重复付款');}finally{checking=false;}}
 @override void dispose(){timer?.cancel();super.dispose();}
 @override Widget build(BuildContext context)=>Dialog(child:SizedBox(width:380,child:Padding(padding:const EdgeInsets.all(24),child:Column(mainAxisSize:MainAxisSize.min,children:[Text('¥${(widget.payment['amount']/100).toStringAsFixed(2)}',style:const TextStyle(fontSize:30)),const SizedBox(height:16),if(!paid) Image.network(widget.payment['qr'] as String,width:220,height:220,errorBuilder:(_,__,___)=>const Text('二维码加载失败，请勿重复付款')),if(paid)const Icon(Icons.check_circle,color:Colors.green,size:72),Text(message),TextButton(onPressed:()=>Navigator.pop(context),child:Text(paid?'完成':'关闭（不取消订单）'))]))));
}

Future<void> openDttchOrders(BuildContext context) async {
 await showDialog<void>(context:context,builder:(_)=>const _Orders());
}
class _Orders extends StatefulWidget {
 const _Orders();
 @override State<_Orders> createState()=>_OrdersState();
}
class _OrdersState extends State<_Orders> {
 List<dynamic> orders=[]; bool busy=false; String error='',filter='all';
 @override void initState(){super.initState();load();}
 Future<void> load([String? cancel]) async {
  if(busy)return;setState((){busy=true;error='';});
  try {if(cancel!=null)await membershipRequest('POST','/api/orders/$cancel/cancel');
   final data=await membershipRequest('GET','/api/orders');
   if(mounted)setState(()=>orders=List<dynamic>.from(data));
  }catch(e){if(mounted)setState(()=>error='订单操作失败，请刷新重试');}
  finally{if(mounted)setState(()=>busy=false);}
 }
 String status(dynamic s)=>{'pending':'待支付','paid':'已支付','cancelled':'已取消','closed':'已过期','expired':'已过期'}[s]??'$s';
 String name(dynamic s)=>{'month':'月度会员','quarter':'季度会员','year':'年度会员'}[s]??'$s';
 bool visible(dynamic o)=>filter=='all'||o['status']==filter||(filter=='closed'&&o['status']=='expired');
 @override Widget build(BuildContext context)=>Dialog(child:SizedBox(width:520,height:480,child:Padding(padding:const EdgeInsets.all(20),child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
 Row(children:[const Icon(Icons.receipt_long,color:Color(0xff1765D8)),const SizedBox(width:8),const Expanded(child:Text('我的订单',style:TextStyle(fontSize:22,fontWeight:FontWeight.bold))),IconButton(onPressed:busy?null:()=>load(),icon:const Icon(Icons.refresh)),IconButton(onPressed:()=>Navigator.pop(context),icon:const Icon(Icons.close))]),
 Wrap(spacing:6,children:[for(final f in {'all':'全部','pending':'待支付','paid':'已支付','cancelled':'已取消','closed':'已过期'}.entries) ChoiceChip(label:Text(f.value),selected:filter==f.key,onSelected:(_)=>setState(()=>filter=f.key))]),
 if(busy)const LinearProgressIndicator(),if(error.isNotEmpty)Text(error,style:const TextStyle(color:Colors.red)),
 Expanded(child:orders.where(visible).isEmpty?Center(child:Text(busy?'正在加载…':'暂无订单')):ListView(children:[for(final o in orders.where(visible)) Card(child:ListTile(title:Text(name(o['plan'])),subtitle:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[SelectableText('${o['id']}'),Text('¥${((o['amount'] as num)/100).toStringAsFixed(2)} · ${status(o['status'])}')]),trailing:o['status']=='pending'?TextButton(onPressed:busy?null:()=>load(o['id'] as String),child:const Text('取消')):null))])),
 ]))));
}
