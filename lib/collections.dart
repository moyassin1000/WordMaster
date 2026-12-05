import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'progress.dart';
import 'vocabulary.dart';

class CollectionPage extends StatefulWidget{
  final ProgressStore store;
  final void Function(List<int>) onPractice;
  const CollectionPage({super.key,required this.store,required this.onPractice});
  @override State<CollectionPage> createState()=>_CollectionPageState();
}
class _CollectionPageState extends State<CollectionPage>{
  ProgressStore get s=>widget.store;
  String tr(String a,String e)=>s.ui=='ar'?a:e;
  List<int> get all=>availableWords(s.lang);
  List<int> ids(Set<String> keys)=>all.where((i)=>keys.contains(s.key(i))).toList();
  Future<String?> nameDialog(String? old)async{
    final c=TextEditingController(text:old??'');
    final value=await showDialog<String>(context:context,builder:(ctx)=>AlertDialog(
      title:Text(tr('اسم المجموعة','Collection name')),
      content:TextField(controller:c,maxLength:50,autofocus:true),
      actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:Text(tr('إلغاء','Cancel'))),FilledButton(onPressed:()=>Navigator.pop(ctx,c.text.trim()),child:Text(tr('حفظ','Save')))]));
    c.dispose();
    return value;
  }
  Future<void> create()async{
    final name=await nameDialog(null);
    if(!mounted||name==null||name.isEmpty)return;
    if(s.groups.containsKey(name)||s.groups.length>=100){message(tr('الاسم موجود أو وصلت للحد','Duplicate name or collection limit'));return;}
    setState(()=>s.groups[name]={});
    await s.save();
  }
  void message(String text){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(text)));}
  Future<void> edit(String key)async{
    final original=s.groups[key]!;
    final selected=ids(original).toSet();
    final yes=await showDialog<bool>(context:context,builder:(ctx)=>StatefulBuilder(builder:(ctx,refresh)=>AlertDialog(
      title:Text(key),content:SizedBox(width:double.maxFinite,height:350,child:ListView(children:[
        for(final i in all)CheckboxListTile(value:selected.contains(i),title:Text(words[i].inLang(s.lang)),subtitle:Text(words[i].ar),onChanged:(v)=>refresh((){if(v==true){selected.add(i);}else{selected.remove(i);}})),
      ])),actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:Text(tr('إلغاء','Cancel'))),FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:Text(tr('حفظ','Save')))])));
    if(!mounted||yes!=true)return;
    setState((){original.removeWhere((k)=>k.startsWith('${s.lang}:'));original.addAll(selected.map(s.key));});
    await s.save();
  }
  Future<void> rename(String key)async{
    final name=await nameDialog(key);
    if(!mounted||name==null||name.isEmpty||name==key)return;
    if(s.groups.containsKey(name)){message(tr('الاسم مستخدم','Name already used'));return;}
    setState(()=>s.groups[name]=s.groups.remove(key)!);
    await s.save();
  }
  Future<void> remove(String key)async{
    final confirmed=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(content:Text(tr('حذف المجموعة فقط؟','Delete this collection only?')),actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:Text(tr('إلغاء','Cancel'))),FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:Text(tr('حذف','Delete')))]));
    if(!mounted||confirmed!=true)return;setState(()=>s.groups.remove(key));await s.save();
  }
  @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:Text(tr('مجموعاتي','My collections'))),body:ListView(padding:const EdgeInsets.all(16),children:[
    FilledButton.icon(onPressed:create,icon:const Icon(Icons.create_new_folder),label:Text(tr('مجموعة جديدة','New collection'))),
    if(s.groups.isEmpty)Text(tr('أنشئ مجموعة كلمات خاصة بك','Create your own word collection')),
    for(final entry in s.groups.entries)Card(child:Column(children:[
      ListTile(title:Text(entry.key),subtitle:Text('${ids(entry.value).length} ${tr('كلمات في اللغة الحالية','words in current language')}'),trailing:IconButton(onPressed:()=>remove(entry.key),icon:const Icon(Icons.delete_outline))),
      Wrap(spacing:6,children:[
        TextButton(onPressed:()=>edit(entry.key),child:Text(tr('تعديل الكلمات','Edit words'))),
        TextButton(onPressed:()=>rename(entry.key),child:Text(tr('تغيير الاسم','Rename'))),
        TextButton(onPressed:ids(entry.value).isEmpty?null:(){final list=ids(entry.value);Navigator.pop(context);widget.onPractice(list);},child:Text(tr('تدرب','Practice'))),
      ]),
    ])),
  ]));
}
class LocalBackupPage extends StatefulWidget{
  final ProgressStore store;
  const LocalBackupPage({super.key,required this.store});
  @override State<LocalBackupPage> createState()=>_LocalBackupPageState();
}
class _LocalBackupPageState extends State<LocalBackupPage>{
  final text=TextEditingController();
  String message='';
  bool busy=false;
  String tr(String a,String e)=>widget.store.ui=='ar'?a:e;
  @override void dispose(){text.dispose();super.dispose();}
  Map<String,dynamic> validated(String raw){
    if(raw.length>250000)throw const FormatException('Backup too large');
    final x=jsonDecode(raw);if(x is! Map||x['format']!='wordmaster-progress-1'||x['data'] is! Map)throw const FormatException('Bad backup format');
    final data=Map<String,dynamic>.from(x['data'] as Map);
    final validKeys=<String>{for(final lang in langs.keys)for(final i in availableWords(lang))'$lang:$i'};
    for(final k in ['xp','total','correct','sessions']){
      final v=data[k];if(v is! int||v<0||v>100000000)throw FormatException('Invalid $k');
    }
    if((data['correct'] as int)>(data['total'] as int))throw const FormatException('Invalid counts');
    for(final k in ['favorites','learned']){
      final v=data[k];if(v is! List||v.any((e)=>e is! String||!validKeys.contains(e)))throw FormatException('Invalid $k');
    }
    for(final k in ['daily','due','intervals']){
      final v=data[k];if(v is! Map||v.length>10000)throw FormatException('Invalid $k');
      for(final e in v.entries){
        if(e.key is! String||e.value is! int||(e.value as int)<0)throw FormatException('Invalid $k');
        if(k=='daily'&&!RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(e.key as String))throw const FormatException('Invalid date');
        if(k!='daily'&&!validKeys.contains(e.key))throw const FormatException('Invalid word');
        if(k=='intervals'&&(e.value as int)>60)throw const FormatException('Invalid interval');
      }
    }
    final g=data['groups']??{};if(g is! Map||g.length>100)throw const FormatException('Invalid collections');
    for(final e in g.entries){if(e.key is! String||(e.key as String).isEmpty||(e.key as String).length>50||e.value is! List||(e.value as List).any((k)=>k is! String||!validKeys.contains(k)))throw const FormatException('Invalid collection');}
    final completed=data['courses']??[];
    if(completed is! List||completed.any((x)=>x is! String||!RegExp(r'^en-US:lesson:(?:[0-9]|1[0-7])
    return data;
  }
  Future<void> restore()async{
    if(busy)return;Map<String,dynamic> data;
    try{data=validated(text.text.trim());}catch(_){setState(()=>message=tr('نسخة غير صالحة','Invalid backup'));return;}
    final ok=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(content:Text(tr('استبدال التقدم المحلي والمجموعات؟','Replace local progress and collections?')),actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:Text(tr('إلغاء','Cancel'))),FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:Text(tr('استعادة','Restore')))]));
    if(!mounted||ok!=true)return;
    setState(()=>busy=true);
    try{widget.store.restore(data);await widget.store.save();if(mounted)setState(()=>message=tr('تمت الاستعادة','Restored'));}
    catch(_){if(mounted)setState(()=>message=tr('تعذر الحفظ','Save failed'));}
    finally{if(mounted)setState(()=>busy=false);}
  }
  @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:Text(tr('نسخة محلية','Local backup'))),body:ListView(padding:const EdgeInsets.all(16),children:[
    Text(tr('احتفظ بنسخة JSON في مكان خاص. لا تحتوي على كلمة المرور.','Keep the JSON backup somewhere private. It contains no password.')),
    FilledButton.icon(onPressed:busy?null:()async{final data=jsonEncode({'format':'wordmaster-progress-1','data':widget.store.snapshot()});await Clipboard.setData(ClipboardData(text:data));if(mounted)setState(()=>message=tr('تم النسخ','Copied'));},icon:const Icon(Icons.copy),label:Text(tr('نسخ التقدم JSON','Copy progress JSON'))),
    TextField(controller:text,maxLines:8,enabled:!busy,decoration:InputDecoration(labelText:tr('ألصق النسخة هنا','Paste backup here'))),
    OutlinedButton(onPressed:busy?null:restore,child:Text(tr('استعادة النسخة','Restore backup'))),
    if(busy)const LinearProgressIndicator(),Text(message),
  ]));
}
).hasMatch(x)))throw const FormatException('Invalid lessons');
    data['courses']=completed;
    data['groups']=g;
    return data;
  }
  Future<void> restore()async{
    if(busy)return;Map<String,dynamic> data;
    try{data=validated(text.text.trim());}catch(_){setState(()=>message=tr('نسخة غير صالحة','Invalid backup'));return;}
    final ok=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(content:Text(tr('استبدال التقدم المحلي والمجموعات؟','Replace local progress and collections?')),actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:Text(tr('إلغاء','Cancel'))),FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:Text(tr('استعادة','Restore')))]));
    if(!mounted||ok!=true)return;
    setState(()=>busy=true);
    try{widget.store.restore(data);await widget.store.save();if(mounted)setState(()=>message=tr('تمت الاستعادة','Restored'));}
    catch(_){if(mounted)setState(()=>message=tr('تعذر الحفظ','Save failed'));}
    finally{if(mounted)setState(()=>busy=false);}
  }
  @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:Text(tr('نسخة محلية','Local backup'))),body:ListView(padding:const EdgeInsets.all(16),children:[
    Text(tr('احتفظ بنسخة JSON في مكان خاص. لا تحتوي على كلمة المرور.','Keep the JSON backup somewhere private. It contains no password.')),
    FilledButton.icon(onPressed:busy?null:()async{final data=jsonEncode({'format':'wordmaster-progress-1','data':widget.store.snapshot()});await Clipboard.setData(ClipboardData(text:data));if(mounted)setState(()=>message=tr('تم النسخ','Copied'));},icon:const Icon(Icons.copy),label:Text(tr('نسخ التقدم JSON','Copy progress JSON'))),
    TextField(controller:text,maxLines:8,enabled:!busy,decoration:InputDecoration(labelText:tr('ألصق النسخة هنا','Paste backup here'))),
    OutlinedButton(onPressed:busy?null:restore,child:Text(tr('استعادة النسخة','Restore backup'))),
    if(busy)const LinearProgressIndicator(),Text(message),
  ]));
}
