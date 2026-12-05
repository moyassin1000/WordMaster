import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'progress.dart';
import 'vocabulary.dart';

class OfflineStudio extends StatefulWidget{
  final ProgressStore store;final Future<void> Function(String) speak;
  const OfflineStudio({super.key,required this.store,required this.speak});
  @override State<OfflineStudio> createState()=>_OfflineStudioState();
}
class _OfflineStudioState extends State<OfflineStudio>{
  final query=TextEditingController();
  String result='';
  late List<int> cards;
  Set<int> matched={};int? selected;bool resolving=false;
  String tr(String a,String e)=>widget.store.ui=='ar'?a:e;
  @override void initState(){super.initState();newGame();}
  @override void dispose(){query.dispose();super.dispose();}
  void newGame(){
    final ids=availableWords(widget.store.lang)..shuffle();
    cards=[...ids.take(6),...ids.take(6).map((i)=>-i-1)]..shuffle();matched={};selected=null;resolving=false;
  }
  int id(int card)=>card<0?-card-1:card;
  Future<void> tap(int index)async{
    if(resolving||matched.contains(index)||selected==index)return;
    if(selected==null){setState(()=>selected=index);return;}
    final prev=selected!;setState(()=>resolving=true);
    final match=id(cards[prev])==id(cards[index])&&(cards[prev]<0)!=(cards[index]<0);
    if(match){setState((){matched.addAll([prev,index]);selected=null;resolving=false;});widget.store.practice(id(cards[index]),true);await widget.store.save();}
    else{await Future<void>.delayed(const Duration(milliseconds:350));if(mounted)setState((){selected=null;resolving=false;});}
  }
  void lookup(){
    final q=query.text.trim().toLowerCase();if(q.isEmpty)return;
    final matches=availableWords(widget.store.lang).where((i)=>words[i].ar.toLowerCase().contains(q)||words[i].inLang(widget.store.lang).toLowerCase().contains(q)).take(12);
    final text=matches.map((i)=>'${words[i].inLang(widget.store.lang)} — ${words[i].ar}').join('\n');
    setState(()=>result=text.isEmpty?tr('لا توجد نتائج في المحتوى المحلي. استخدم الترجمة لمحتوى غير موجود.','No match in the local lessons. Use translation for other text.'):text);
  }
  @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:Text(tr('استوديو التعلم المحلي','Offline learning studio'))),body:ListView(padding:const EdgeInsets.all(16),children:[
    Text(tr('مساعد مفردات دون إنترنت (ليس ذكاء اصطناعي توليدي)','Offline vocabulary helper (not generative AI)'),style:Theme.of(context).textTheme.titleLarge),
    TextField(controller:query,onSubmitted:(_)=>lookup(),decoration:InputDecoration(labelText:tr('اكتب كلمة','Type a word'))),
    FilledButton(onPressed:lookup,child:Text(tr('ابحث في الدروس','Search lessons'))),
    if(result.isNotEmpty)SelectableText(result),
    if(result.isNotEmpty)TextButton(onPressed:()=>Clipboard.setData(ClipboardData(text:result)),child:Text(tr('نسخ','Copy'))),
    const SizedBox(height:24),
    Text(tr('لعبة توصيل الكلمات','Match the words'),style:Theme.of(context).textTheme.titleLarge),
    Text(tr('اختر كلمة ثم ترجمتها','Select a word, then its translation')),
    GridView.builder(shrinkWrap:true,physics:const NeverScrollableScrollPhysics(),gridDelegate:const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount:2,childAspectRatio:2.8),itemCount:cards.length,itemBuilder:(_,i){
      final c=cards[i],w=words[id(c)];return Padding(padding:const EdgeInsets.all(3),child:OutlinedButton(onPressed:matched.contains(i)||resolving?null:()=>tap(i),style:OutlinedButton.styleFrom(backgroundColor:selected==i?Theme.of(context).colorScheme.secondaryContainer:null),child:Text(matched.contains(i)?'✓':c<0?w.ar:w.inLang(widget.store.lang),textAlign:TextAlign.center)));
    }),
    if(matched.length==cards.length)Text(tr('أحسنت، أكملت اللعبة!','Great, you completed the game!')),
    OutlinedButton(onPressed:resolving?null:()=>setState(newGame),child:Text(tr('لعبة جديدة','New game'))),
  ]));
}
