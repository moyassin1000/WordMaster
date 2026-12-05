import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'cloud.dart';
import 'progress.dart';

class OptionalBackend {
  static const base=String.fromEnvironment('WORDMASTER_BACKEND_URL');
  static bool get configured {
    final u=Uri.tryParse(base);return u!=null&&u.scheme=='https'&&u.host.isNotEmpty&&u.userInfo.isEmpty&&u.query.isEmpty&&u.fragment.isEmpty;
  }
  static Future<Map<String,dynamic>> request(String route,{Map<String,dynamic>? body,bool auth=false})async{
    if(!configured)throw StateError('Backend not configured');
    final client=HttpClient()..connectionTimeout=const Duration(seconds:15);
    try{
      final uri=Uri.parse(base.replaceFirst(RegExp(r'/$'),'')+route);
      final req=body==null?await client.getUrl(uri):await client.postUrl(uri);
      req.followRedirects=false;
      if(auth){
        if(!Cloud.enabled)throw StateError('Cloud sign-in required');
        final token=Supabase.instance.client.auth.currentSession?.accessToken;
        if(token==null)throw StateError('Sign in first');
        req.headers.set(HttpHeaders.authorizationHeader,'Bearer $token');
      }
      if(body!=null){req.headers.contentType=ContentType.json;req.write(jsonEncode(body));}
      final response=await req.close().timeout(const Duration(seconds:100));
      final buffer=StringBuffer();int length=0;
      await for(final chunk in response.transform(utf8.decoder).timeout(const Duration(seconds:30))){
        length+=chunk.length;if(length>500000)throw StateError('Response too large');buffer.write(chunk);
      }
      final data=Map<String,dynamic>.from(jsonDecode(buffer.toString()) as Map);
      if(response.statusCode!=200)throw StateError(data['error']?.toString()??'Service unavailable');
      return data;
    }finally{client.close(force:true);}
  }
}
class OptionalTools extends StatefulWidget{
  final ProgressStore store;final Future<void> Function(String) speak;
  const OptionalTools({super.key,required this.store,required this.speak});
  @override State<OptionalTools> createState()=>_OptionalToolsState();
}
class _OptionalToolsState extends State<OptionalTools>{
  final input=TextEditingController();String answer='',status='';bool busy=false;
  List<Map<String,dynamic>> entries=[];
  String tr(String a,String e)=>widget.store.ui=='ar'?a:e;
  String get lang=>widget.store.lang.split('-').first;
  @override void initState(){
    super.initState();
    try{entries=(jsonDecode(widget.store.prefs.getString('catalog:$lang')??'[]') as List).map((x)=>Map<String,dynamic>.from(x as Map)).toList();}catch(_){}
  }
  @override void dispose(){input.dispose();super.dispose();}
  Future<void> run(Future<void> Function() work)async{
    if(busy)return;setState((){busy=true;status='';});
    try{await work();}catch(e){if(mounted)setState(()=>status=e is StateError?e.message.toString():tr('تعذر الاتصال بالخدمة','Could not contact service'));}
    finally{if(mounted)setState(()=>busy=false);}
  }
  @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:Text(tr('المعلم والمحتوى الإضافي','Tutor & additional content'))),body:ListView(padding:const EdgeInsets.all(20),children:[
    Text(tr('معلم AI اختياري','Optional AI tutor'),style:Theme.of(context).textTheme.titleLarge),
    Text(OptionalBackend.configured?tr('يحتاج تسجيل الدخول. الرسالة تُرسل إلى الخادم الخاص لتشغيل النموذج المحلي؛ لا ترسل معلومات شخصية.','Sign-in required. Your message goes to the self-hosted model; do not send personal information.'):tr('الخدمة غير مفعلة في هذا الإصدار. لا توجد خدمة AI مدفوعة.','Backend disabled in this build. No paid AI service.')),
    TextField(controller:input,enabled:OptionalBackend.configured&&!busy,maxLength:1500,maxLines:3,decoration:InputDecoration(labelText:tr('اسأل عن اللغة','Ask about the language'))),
    FilledButton(onPressed:!OptionalBackend.configured||busy?null:()=>run(()async{if(input.text.trim().isEmpty)return;final data=await OptionalBackend.request('/api/tutor',auth:true,body:{'prompt':input.text.trim(),'language':lang});if(mounted)setState(()=>answer=data['reply']?.toString()??'');}),child:Text(tr('اسأل المعلم','Ask tutor'))),
    if(answer.isNotEmpty)SelectableText(answer),
    const SizedBox(height:20),Text(tr('دروس إضافية مراجعة','Reviewed extra vocabulary'),style:Theme.of(context).textTheme.titleLarge),
    OutlinedButton(onPressed:!OptionalBackend.configured||busy?null:()=>run(()async{final data=await OptionalBackend.request('/api/content?language=$lang');final list=(data['words'] as List).take(500).map((x)=>Map<String,dynamic>.from(x as Map)).toList();await widget.store.prefs.setString('catalog:$lang',jsonEncode(list));if(mounted)setState(()=>entries=list);}),child:Text(tr('تحديث المحتوى وحفظه محليًا','Refresh and cache content'))),
    for(final w in entries)Card(child:ListTile(title:Text(w['word']?.toString()??''),subtitle:Text("${w['translation']??''} • ${w['level']??''}\n${w['example']??''}"),trailing:IconButton(onPressed:()=>widget.speak(w['word']?.toString()??''),icon:const Icon(Icons.volume_up)))),
    if(busy)const LinearProgressIndicator(),if(status.isNotEmpty)Text(status),
  ]));
}
