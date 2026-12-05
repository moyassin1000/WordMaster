import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'native_features.dart';
import 'progress.dart';
import 'vocabulary.dart';

class LanguageTools extends StatefulWidget{
  final ProgressStore store;final String mode;final Future<void> Function(String) speak;
  const LanguageTools({super.key,required this.store,required this.mode,required this.speak});
  @override State<LanguageTools> createState()=>_LanguageToolsState();
}
class _LanguageToolsState extends State<LanguageTools>{
  final input=TextEditingController();
  late String source='ar',target=widget.store.lang.split('-').first;
  bool busy=false;String output='',note='';int position=0;
  String tr(String ar,String en)=>widget.store.ui=='ar'?ar:en;
  Map<String,String> get translationLanguages=>{'ar':'العربية',for(final e in langs.entries)e.key.split('-').first:e.value};
  List<int> get deck=>availableWords(widget.store.lang);
  String get expected=>words[deck[position]].inLang(widget.store.lang);
  Future<void> perform(Future<void> Function() f)async{
    if(busy)return;setState((){busy=true;note='';});
    try{await f();}on PlatformException catch(e){if(mounted)setState(()=>note=e.message??tr('تعذر تشغيل الخدمة','Service unavailable'));}catch(_){if(mounted)setState(()=>note=tr('تعذر تشغيل الأداة','Tool unavailable'));}
    finally{if(mounted)setState(()=>busy=false);}
  }
  @override void dispose(){input.dispose();super.dispose();}
  String normalized(String s)=>s.toLowerCase().replaceAll(RegExp(r'[\s.,!?،؟;:。！？]+'),'');
  @override Widget build(BuildContext context){
    final speaking=widget.mode=='speech';
    return Scaffold(appBar:AppBar(title:Text(speaking?tr('تدريب النطق','Speaking practice'):tr('الترجمة والصور','Translation & images'))),body:ListView(padding:const EdgeInsets.all(20),children:[
      if(speaking)...[
        Text(tr('التقييم يقارن الكلمات التي يتعرف عليها الهاتف، وليس جودة مخارج الحروف. قد تستخدم خدمة التعرف على الكلام الاتصال بالإنترنت حسب إعدادات الجهاز.','This compares recognized text, not phoneme accuracy. Your device speech service may use the network.' )),
        const SizedBox(height:16),Text(expected,style:Theme.of(context).textTheme.headlineLarge,textAlign:TextAlign.center),Text(words[deck[position]].ar,textAlign:TextAlign.center),
        OutlinedButton.icon(onPressed:busy?null:()=>widget.speak(expected),icon:const Icon(Icons.volume_up),label:Text(tr('استمع','Listen'))),
        FilledButton.icon(onPressed:busy?null:()=>perform(()async{
          final recognized=await NativeFeatures.speech(widget.store.lang);
          if(!mounted||recognized==null)return;
          final match=normalized(recognized)==normalized(expected);
          setState((){output=recognized;note=match?tr('مطابقة نصية صحيحة','Text match'):tr('النص مختلف، حاول مرة أخرى','Different text; try again');});
        }),icon:const Icon(Icons.mic),label:Text(tr('ابدأ الكلام','Speak'))),
        OutlinedButton(onPressed:busy?null:()=>setState((){position=(position+1)%deck.length;output='';note='';}),child:Text(tr('الكلمة التالية','Next word'))),
      ]else...[
        Text(tr('ترجمة تقريبية باستخدام نماذج ML Kit على الجهاز. يحتاج التنزيل الأول Wi-Fi. استخراج الصور يدعم النص اللاتيني فقط.','Approximate on-device ML Kit translation. First model download requires Wi-Fi. Image OCR supports Latin script only.')),
        const SizedBox(height:12),
        DropdownButtonFormField<String>(initialValue:source,decoration:InputDecoration(labelText:tr('من','From')),items:translationLanguages.entries.map((e)=>DropdownMenuItem(value:e.key,child:Text(e.value))).toList(),onChanged:busy?null:(v){if(v!=null)setState(()=>source=v);}),
        DropdownButtonFormField<String>(initialValue:target,decoration:InputDecoration(labelText:tr('إلى','To')),items:translationLanguages.entries.map((e)=>DropdownMenuItem(value:e.key,child:Text(e.value))).toList(),onChanged:busy?null:(v){if(v!=null)setState(()=>target=v);}),
        TextField(controller:input,maxLines:6,maxLength:2000,enabled:!busy,decoration:InputDecoration(labelText:tr('النص','Text'))),
        OutlinedButton.icon(onPressed:busy?null:()=>perform(()async{final value=await NativeFeatures.ocr();if(mounted&&value!=null)setState(()=>input.text=value.length>2000?value.substring(0,2000):value);}),icon:const Icon(Icons.image_search),label:Text(tr('استخراج النص من صورة','Extract image text'))),
        FilledButton.icon(onPressed:busy?null:()=>perform(()async{final text=input.text.trim();if(text.isEmpty)return;final value=source==target?text:await NativeFeatures.translate(text,source,target);if(mounted)setState(()=>output=value??'');}),icon:const Icon(Icons.translate),label:Text(tr('ترجمة','Translate'))),
        if(output.isNotEmpty)TextButton.icon(onPressed:()=>Clipboard.setData(ClipboardData(text:output)),icon:const Icon(Icons.copy),label:Text(tr('نسخ','Copy'))),
      ],
      if(busy)const LinearProgressIndicator(),
      if(output.isNotEmpty)Card(child:Padding(padding:const EdgeInsets.all(16),child:SelectableText(output,style:Theme.of(context).textTheme.titleLarge))),
      if(note.isNotEmpty)Text(note),
    ]));
  }
}
