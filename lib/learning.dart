import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'vocabulary.dart';
import 'progress.dart';
import 'main.dart' show WordMaster;
import 'ads.dart';
import 'cloud.dart';
import 'native_features.dart';
import 'language_tools.dart';
import 'offline_studio.dart';
import 'collections.dart';
import 'optional_backend.dart';
import 'billing.dart';
import 'cloud_sync.dart';
import 'course.dart';

class LearningHome extends StatefulWidget{
  final ProgressStore store;
  const LearningHome({super.key,required this.store});
  @override State<LearningHome> createState()=>_LearningHomeState();
}
class _LearningHomeState extends State<LearningHome>{
  ProgressStore get s=>widget.store;
  final tts=FlutterTts();
  final search=TextEditingController();
  int page=0, pos=0;bool flip=false, banner=false, loadingAd=false;
  List<int> deck=List.generate(words.length,(i)=>i);
  String tr(String ar,String en)=>s.ui=='ar'?ar:en;
  String get lang=>s.lang;
  @override void initState(){super.initState();if(!langs.containsKey(s.lang))s.lang='en-US';deck=all;BillingService.active.addListener(premiumChanged);CloudSync.state.addListener(syncChanged);if(s.ads&&!BillingService.noAds)enableAds();NativeFeatures.updateWidget(s);}
  void syncChanged(){if(mounted)setState((){});}
  void premiumChanged(){if(mounted)setState(()=>banner=s.ads&&TestAds.ready&&!BillingService.noAds);}
  @override void dispose(){BillingService.active.removeListener(premiumChanged);CloudSync.state.removeListener(syncChanged);tts.stop();search.dispose();super.dispose();}
  void save(){s.save().catchError((Object _){notice(tr('تعذر حفظ التقدم','Could not save progress'));});NativeFeatures.updateWidget(s);}
  void notice(String msg){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(msg)));}
  Future<void> speak(String text)async{try{await tts.stop();if(await tts.isLanguageAvailable(lang)!=true){notice(tr('الصوت غير متاح على الجهاز','Voice not available on device'));return;}await tts.setLanguage(lang);await tts.setSpeechRate(s.speed);await tts.speak(text);}catch(_){notice(tr('تعذر النطق','Speech unavailable'));}}
  Future<void> enableAds()async{if(loadingAd)return;setState(()=>loadingAd=true);bool ok=false;try{ok=await TestAds.init();}catch(_){}if(!mounted)return;setState((){banner=ok&&s.ads&&!BillingService.noAds;loadingAd=false;});}
  void go(int n){setState(()=>page=n);}
  void chooseDeck(List<int> items){if(items.isEmpty){notice(tr('لا توجد كلمات للمراجعة','No words to review'));return;}setState((){deck=List.of(items);pos=0;flip=false;page=1;});}
  void favorite(int i){setState((){if(!s.favorites.add(s.key(i)))s.favorites.remove(s.key(i));save();});}
  void review(bool ok){setState((){s.practice(deck[pos],ok);pos=(pos+1)%deck.length;flip=false;save();});}
  List<int> get due=>all.where(s.isDue).toList();
  List<int> get favorites=>all.where((i)=>s.favorites.contains(s.key(i))).toList();
  List<int> get all=>availableWords(lang);
  int get learned=>all.where((i)=>s.learned.contains(s.key(i))).length;
  Future<void> quiz(String mode,List<int> pool)async{
    if(pool.isEmpty){notice(tr('لا توجد كلمات','No words'));return;}
    final complete=await Navigator.push<bool>(context,MaterialPageRoute(builder:(_)=>QuizPage(store:s,mode:mode,pool:pool,speak:speak)));
    if(!mounted)return;setState((){});NativeFeatures.updateWidget(s);if(complete==true&&s.ads&&TestAds.ready&&!BillingService.noAds)TestAds.interstitial(()=>mounted&&s.ads&&!BillingService.noAds&&ModalRoute.of(context)?.isCurrent==true);
  }
  Widget heading(String a,String e)=>Padding(padding:const EdgeInsets.symmetric(vertical:12),child:Text(tr(a,e),style:Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight:FontWeight.bold)));
  Widget tile(int i)=>Card(child:ListTile(title:Text(words[i].inLang(lang)),subtitle:Text(words[i].ar),leading:IconButton(tooltip:tr('نطق','Listen'),icon:const Icon(Icons.volume_up_outlined),onPressed:()=>speak(words[i].inLang(lang))),trailing:IconButton(tooltip:tr('المفضلة','Favorite'),onPressed:()=>favorite(i),icon:Icon(s.favorites.contains(s.key(i))?Icons.favorite:Icons.favorite_border))));
  Widget action(IconData icon,String a,String e,VoidCallback f)=>Card(child:ListTile(leading:Icon(icon),title:Text(tr(a,e)),trailing:const Icon(Icons.chevron_right),onTap:f));
  Widget stat(String a,String e,String value)=>Expanded(child:Card(child:Padding(padding:const EdgeInsets.all(12),child:Column(children:[Text(value,style:Theme.of(context).textTheme.headlineSmall),Text(tr(a,e),textAlign:TextAlign.center)]))));
  Widget dashboard(){
    final today=all[DateTime.now().difference(DateTime(2020)).inDays%all.length];
    return ListView(padding:const EdgeInsets.all(16),children:[
      Container(padding:const EdgeInsets.all(22),decoration:BoxDecoration(gradient:const LinearGradient(colors:[Color(0xff5143ce),Color(0xff8672f6)]),borderRadius:BorderRadius.circular(24)),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        Text(tr('أهلا بك في WordMaster','Welcome to WordMaster'),style:const TextStyle(fontSize:23,fontWeight:FontWeight.bold,color:Colors.white)),
        const SizedBox(height:8),Text(tr('خطوة صغيرة كل يوم','A little progress every day'),style:const TextStyle(color:Colors.white70)),
        const SizedBox(height:16),Text('${s.today} / ${s.goal}',style:const TextStyle(color:Colors.white,fontSize:19)),const SizedBox(height:6),LinearProgressIndicator(value:(s.today/s.goal).clamp(0,1).toDouble(),color:Colors.white,backgroundColor:Colors.white24),
      ])),
      const SizedBox(height:10),Row(children:[stat('نقاط','XP','${s.xp}'),stat('أيام متتالية','Streak','${s.streak}'),stat('مستوى تدريبي','Level','${1+s.xp~/100}')]),
      heading('كلمة اليوم','Word of the day'),tile(today),heading('التعلم','Learn'),
      action(Icons.school_outlined,'مسار الدروس واختبار المفردات','Learning path & vocabulary check',()=>openCourse()),
      action(Icons.style_outlined,'متابعة البطاقات','Continue flashcards',()=>go(1)),
      action(Icons.schedule,'مراجعة مستحقة (${due.length})','Due review (${due.length})',()=>chooseDeck(due)),
      action(Icons.quiz_outlined,'اختبار يومي','Daily quiz',()=>quiz('choice',all)),
      action(Icons.chat_bubble_outline,'محادثات وجمل','Conversations',()=>openPhrases()),
      action(Icons.translate,'ترجمة النصوص والصور','Text & image translation',()=>openTool('translate')),
      action(Icons.mic,'التدريب على النطق','Speaking practice',()=>openTool('speech')),
      action(Icons.auto_stories,'استوديو التعلم المحلي','Offline learning studio',()=>openStudio()),
      action(Icons.psychology_outlined,'المعلم والمحتوى الإضافي','Tutor & extra content',()=>openRemote()),
      action(Icons.search,'القاموس والبحث','Dictionary',()=>go(3)),
      action(Icons.insights,'الإحصائيات والإنجازات','Progress & achievements',()=>go(4)),
      if(banner)const TestBanner(),
      if(banner)const TestNative(),
    ]);
  }
  Widget cards(){
    final i=deck[pos],w=words[i];
    return ListView(padding:const EdgeInsets.all(16),children:[
      heading('البطاقات التعليمية','Flashcards'),
      Row(children:[Expanded(child:Text('${pos+1} / ${deck.length}')),TextButton.icon(onPressed:()=>showModalBottomSheet<void>(context:context,builder:(ctx)=>SafeArea(child:ListView(children:[
        ListTile(title:Text(tr('جميع الكلمات','All words')),onTap:(){Navigator.pop(ctx);chooseDeck(all);}),
        for(final e in categories.entries.where((e)=>e.value.any(all.contains)))ListTile(title:Text(e.key),onTap:(){Navigator.pop(ctx);chooseDeck(e.value.where(all.contains).toList());}),
      ]))),icon:const Icon(Icons.category),label:Text(tr('التصنيفات','Topics')))]),
      GestureDetector(onTap:()=>setState(()=>flip=!flip),onHorizontalDragEnd:(d){if(d.primaryVelocity==null)return;setState((){pos=(pos+(d.primaryVelocity!<0?1:deck.length-1))%deck.length;flip=false;});},child:Card(child:SizedBox(height:220,child:Center(child:AnimatedSwitcher(duration:Duration(milliseconds:s.effects?250:0),child:Text(flip?w.ar:w.inLang(lang),key:ValueKey('$i:$flip'),textAlign:TextAlign.center,style:Theme.of(context).textTheme.headlineMedium)))))),
      Center(child:Text(tr('اضغط لقلب البطاقة أو اسحب للتنقل','Tap to flip or swipe to move'))),
      Row(mainAxisAlignment:MainAxisAlignment.center,children:[IconButton(onPressed:()=>speak(w.inLang(lang)),icon:const Icon(Icons.volume_up)),IconButton(onPressed:()=>favorite(i),icon:Icon(s.favorites.contains(s.key(i))?Icons.favorite:Icons.favorite_border))]),
      FilledButton.icon(onPressed:()=>review(true),icon:const Icon(Icons.check),label:Text(tr('تذكرتها','I knew it'))),
      OutlinedButton(onPressed:()=>review(false),child:Text(tr('أحتاج مراجعة','Review again'))),
      OutlinedButton(onPressed:()=>setState((){pos=(pos+1)%deck.length;flip=false;}),child:Text(tr('التالي','Next'))),
    ]);
  }
  Widget quizMenu()=>ListView(padding:const EdgeInsets.all(16),children:[
    heading('الاختبارات والألعاب','Practice games'),
    action(Icons.checklist,'اختر الترجمة','Multiple choice',()=>quiz('choice',all)),
    action(Icons.swap_horiz,'اختر الكلمة الأجنبية','Reverse translation',()=>quiz('reverse',all)),
    action(Icons.headphones,'اختبار الاستماع','Listening',()=>quiz('listen',all)),
    action(Icons.keyboard,'اكتب الكلمة','Typing',()=>quiz('type',all)),
    action(Icons.sort_by_alpha,'ترتيب الحروف','Letter scramble',()=>quiz('order',all)),
    action(Icons.fact_check,'صح أم خطأ','True or false',()=>quiz('truth',all)),
    action(Icons.favorite,'اختبار المفضلة','Favorites quiz',()=>quiz('choice',favorites)),
    action(Icons.refresh,'اختبار المراجعة','Review quiz',()=>quiz('choice',due)),
  ]);
  Widget dictionary(){
    final q=search.text.trim().toLowerCase();final results=(q.isEmpty?all:all.where((i)=>words[i].ar.contains(q)||words[i].inLang(lang).toLowerCase().contains(q)).toList());
    return ListView(padding:const EdgeInsets.all(16),children:[
      heading('القاموس والمفضلة','Dictionary & favorites'),
      TextField(controller:search,onChanged:(_)=>setState((){}),decoration:InputDecoration(prefixIcon:const Icon(Icons.search),labelText:tr('ابحث عن كلمة','Search a word'),suffixIcon:IconButton(onPressed:(){search.clear();setState((){});},icon:const Icon(Icons.clear)))),
      action(Icons.favorite,'المفضلة (${favorites.length})','Favorites (${favorites.length})',()=>openFavorites()),
      action(Icons.folder_outlined,'مجموعاتي المخصصة','My collections',()=>openCollections()),
      Text(tr('${results.length} كلمة','${results.length} words')),for(final i in results)tile(i),
      if(results.isEmpty)Text(tr('لا توجد نتائج','No results')),
    ]);
  }
  Future<void> openFavorites()async{
    await Navigator.push(context,MaterialPageRoute(builder:(_)=>StatefulBuilder(builder:(ctx,refresh)=>Scaffold(appBar:AppBar(title:Text(tr('المفضلة','Favorites'))),body:ListView(padding:const EdgeInsets.all(16),children:[
      FilledButton(onPressed:favorites.isEmpty?null:()async{final csv=['word,translation',...favorites.map((i)=>'"${words[i].inLang(lang).replaceAll('"','""')}","${words[i].ar.replaceAll('"','""')}"')].join('\n');await Clipboard.setData(ClipboardData(text:csv));notice(tr('تم نسخ CSV','CSV copied'));},child:Text(tr('نسخ قائمة CSV','Copy CSV'))),
      for(final i in favorites)Card(child:ListTile(title:Text(words[i].inLang(lang)),subtitle:Text(words[i].ar),leading:IconButton(onPressed:()=>speak(words[i].inLang(lang)),icon:const Icon(Icons.volume_up)),trailing:IconButton(onPressed:(){favorite(i);refresh((){});},icon:const Icon(Icons.delete_outline)))),
    ])))));
    if(mounted)setState((){});
  }
  Future<void> openPhrases()async{await Navigator.push(context,MaterialPageRoute(builder:(_)=>Scaffold(appBar:AppBar(title:Text(tr('جمل المحادثة','Conversation phrases'))),body:ListView(padding:const EdgeInsets.all(16),children:[if(!phrases.any((w)=>w.inLang(lang).isNotEmpty))Text(tr('محتوى المحادثة لهذه اللغة قيد الإعداد.','Conversation content for this language is not yet available.')),
      for(final w in phrases.where((w)=>w.inLang(lang).isNotEmpty))Card(child:ListTile(title:Text(w.inLang(lang)),subtitle:Text(w.ar),trailing:IconButton(onPressed:()=>speak(w.inLang(lang)),icon:const Icon(Icons.volume_up))))]))));}
  Widget stats(){
    final rate=s.total==0?0:(s.correct*100/s.total).round();
    return ListView(padding:const EdgeInsets.all(16),children:[
      heading('تقدمك','Your progress'),Row(children:[stat('تعلمتها','Learned','$learned'),stat('الإجابات الصحيحة','Accuracy','$rate%'),stat('جلسات','Sessions','${s.sessions}')]),
      Text(tr('تقدم اللغة الحالية','Current language progress')),LinearProgressIndicator(value:learned/all.length),const SizedBox(height:8),Text('$learned / ${all.length}'),
      heading('نشاط آخر 7 أيام','Last 7 days'),for(int i=6;i>=0;i--)Builder(builder:(_){final day=dateKey(DateTime.now().subtract(Duration(days:i)));final n=s.daily[day]??0;return Padding(padding:const EdgeInsets.symmetric(vertical:5),child:Row(children:[SizedBox(width:90,child:Text(day.substring(5))),Expanded(child:LinearProgressIndicator(value:(n/s.goal).clamp(0,1).toDouble())),const SizedBox(width:8),Text('$n')]));}),
      heading('الإنجازات','Achievements'),for(final milestone in [10,50,100,250,500])ListTile(leading:Icon(s.xp>=milestone?Icons.emoji_events:Icons.lock_outline),title:Text('$milestone XP'),subtitle:Text(s.xp>=milestone?tr('تم الإنجاز','Unlocked'):tr('لم يكتمل','Locked'))),
      if(banner)const TestBanner(),
    ]);
  }
  Future<void> openCollections()async {await Navigator.push(context,MaterialPageRoute(builder:(_)=>CollectionPage(store:s,onPractice:chooseDeck)));if(mounted)setState((){});}
  Future<void> localBackup()async {await Navigator.push(context,MaterialPageRoute(builder:(_)=>LocalBackupPage(store:s)));if(mounted)setState((){});NativeFeatures.updateWidget(s);}
  Future<void> openTool(String mode)async {await Navigator.push(context,MaterialPageRoute(builder:(_)=>LanguageTools(store:s,mode:mode,speak:speak)));if(mounted)setState((){});}
  Future<void> openCourse()async {await Navigator.push(context,MaterialPageRoute(builder:(_)=>CoursePage(store:s,speak:speak)));if(mounted)setState((){});NativeFeatures.updateWidget(s);}
  Future<void> openRemote()async {await Navigator.push(context,MaterialPageRoute(builder:(_)=>OptionalTools(store:s,speak:speak)));if(mounted)setState((){});}
  Future<void> openStudio()async {await Navigator.push(context,MaterialPageRoute(builder:(_)=>OfflineStudio(store:s,speak:speak)));if(mounted)setState((){});}
  Future<void> account()async{await Navigator.push(context,MaterialPageRoute(builder:(_)=>AccountPage(store:s)));if(mounted)setState((){});}
  Future<void> reminders()async{
    final data=await NativeFeatures.reminder();if(!mounted)return;
    await showModalBottomSheet<void>(context:context,builder:(ctx)=>SafeArea(child:Padding(padding:const EdgeInsets.all(20),child:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      Text(tr('التذكير اليومي','Daily reminder'),style:Theme.of(ctx).textTheme.titleLarge),
      Text(data['enabled']==true?tr('التذكير مفعل','Reminder enabled'):tr('التذكير غير مفعل','Reminder disabled')),
      const SizedBox(height:8),
      Text(tr('قد يتأخر الإشعار قليلاً حسب إعدادات البطارية.','Android may deliver the reminder later to save battery.')),
      FilledButton(onPressed:()async{
        final time=await showTimePicker(context:ctx,initialTime:TimeOfDay(hour:(data['hour'] as int?)??19,minute:(data['minute'] as int?)??0));
        if(time==null)return;final ok=await NativeFeatures.schedule(time.hour,time.minute,s.ui);if(ctx.mounted)Navigator.pop(ctx);
        notice(ok?tr('تم جدولة التذكير','Reminder scheduled'):tr('تعذر جدولة التذكير. تحقق من إذن الإشعارات.','Could not schedule. Check notification permission.'));
      },child:Text(tr('اختيار الوقت','Choose time'))),
      OutlinedButton(onPressed:()async{await NativeFeatures.cancel();if(ctx.mounted)Navigator.pop(ctx);notice(tr('تم إلغاء التذكير','Reminder cancelled'));},child:Text(tr('إلغاء التذكير','Disable reminder'))),
    ]))));
  }
  Future<void> settings()async{
    await Navigator.push(context,MaterialPageRoute(builder:(_)=>StatefulBuilder(builder:(ctx,refresh)=>Scaffold(appBar:AppBar(title:Text(tr('الإعدادات','Settings'))),body:ListView(padding:const EdgeInsets.all(16),children:[
      ListTile(title:Text(tr('لغة الواجهة','Interface language')),trailing:DropdownButton<String>(value:s.ui,items:const [DropdownMenuItem(value:'ar',child:Text('العربية')),DropdownMenuItem(value:'en',child:Text('English'))],onChanged:(v){if(v==null)return;refresh(()=>s.ui=v);save();WordMaster.refresh(ctx);})),
      ListTile(title:Text(tr('المظهر','Theme')),trailing:DropdownButton<String>(value:s.theme,items:const [DropdownMenuItem(value:'system',child:Text('System')),DropdownMenuItem(value:'light',child:Text('Light')),DropdownMenuItem(value:'dark',child:Text('Dark'))],onChanged:(v){if(v==null)return;refresh(()=>s.theme=v);save();WordMaster.refresh(ctx);})),
      Text(tr('الهدف اليومي: ${s.goal}','Daily goal: ${s.goal}')),Slider(value:s.goal.toDouble(),min:5,max:50,divisions:9,onChanged:(v){refresh(()=>s.goal=v.round());save();}),
      Text(tr('سرعة النطق','Speech speed')),Slider(value:s.speed,min:.2,max:.8,onChanged:(v){refresh(()=>s.speed=v);save();}),
      SwitchListTile(title:Text(tr('الحركة البصرية','Animations')),value:s.effects,onChanged:(v){refresh(()=>s.effects=v);save();}),
      SwitchListTile(title:Text(tr('الإعلانات التجريبية الاختيارية','Optional test ads')),subtitle:const Text('TEST ONLY'),value:s.ads,onChanged:(v){refresh(()=>s.ads=v);save();if(v){enableAds();}else{setState(()=>banner=false);}}),
      ListTile(title:Text(tr('خصوصية الإعلانات','Ad privacy options')),onTap:TestAds.ready?TestAds.privacy:null),
      ListTile(title:Text(tr('إعلان مكافأة اختياري','Optional rewarded test ad')),subtitle:Text(tr('25 نقطة عند اكتمال الإعلان','25 XP on earned reward')),onTap:TestAds.ready&&s.ads&&!BillingService.noAds?()async{final ok=await TestAds.reward();if(!mounted)return;if(ok){setState(()=>s.xp+=25);save();notice('+25 XP');}else{notice(tr('لم تكتمل المكافأة','No reward earned'));}}:null),
      ListTile(title:Text(tr('التذكير اليومي','Daily reminder')),leading:const Icon(Icons.notifications_outlined),onTap:reminders),
      ListTile(title:Text(tr('أداة الشاشة الرئيسية','Home screen widget')),subtitle:Text(tr('اضغط مطولاً على شاشة Android ثم اختر Widgets وWordMaster.','Long press your Android home screen, then select Widgets and WordMaster.'))),
      ListTile(title:Text(tr('الحساب والنسخ السحابي','Account & cloud backup')),onTap:account),
      ListTile(title:const Text('WordMaster Premium'),subtitle:Text(tr('الدفع غير مفعل افتراضيًا','Billing disabled by default')),onTap:()=>Navigator.push(context,MaterialPageRoute(builder:(_)=>const PremiumPage()))),
      ListTile(title:Text(tr('نسخ احتياطي محلي واستعادة','Local backup & restore')),onTap:localBackup),
      ListTile(title:Text(tr('الخصوصية','Privacy')),onTap:()=>showDialog<void>(context:ctx,builder:(c)=>AlertDialog(title:const Text('Privacy / الخصوصية'),content:const Text('Guest progress is stored on this device. Speech uses device TTS and optional system speech recognition, which may use the network. Image OCR and translation run through ML Kit on the device; language models require a download. Optional test ads contact Google after consent. Cloud backup and automatic sync require configuration and explicit opt-in. Optional self-hosted AI is disabled unless configured; when enabled the submitted prompt goes to that server. No analytics is active. This is a development build.'),actions:[TextButton(onPressed:()=>Navigator.pop(c),child:const Text('OK'))]))),
      ListTile(title:Text(tr('مسح التقدم المحلي','Erase local progress')),onTap:()async{final ok=await showDialog<bool>(context:ctx,builder:(c)=>AlertDialog(content:Text(tr('حذف التقدم والمفضلة؟','Delete local progress and favorites?')),actions:[TextButton(onPressed:()=>Navigator.pop(c,false),child:const Text('Cancel')),FilledButton(onPressed:()=>Navigator.pop(c,true),child:const Text('Delete'))]));if(ok!=true||!mounted)return;setState(()=>s.restore({}));await s.save();if(ctx.mounted)refresh((){});}),
      const ListTile(title:Text('WordMaster V1.8.0 · Build 10'),subtitle:Text('Development build • Offline learning')),
    ])))));
    if(mounted)setState((){});
  }
  @override Widget build(BuildContext context)=>Scaffold(
    appBar:AppBar(title:const Text('WordMaster',style:TextStyle(fontWeight:FontWeight.bold)),actions:[
      DropdownButton<String>(value:lang,items:langs.entries.map((e)=>DropdownMenuItem(value:e.key,child:Text(e.value))).toList(),onChanged:(v){if(v==null)return;setState((){s.lang=v;pos=0;deck=all;flip=false;save();});}),
      IconButton(onPressed:settings,tooltip:tr('الإعدادات','Settings'),icon:const Icon(Icons.settings_outlined)),
    ]),
    body:SafeArea(child:switch(page){1=>cards(),2=>quizMenu(),3=>dictionary(),4=>stats(),_=>dashboard()}),
    bottomNavigationBar:NavigationBar(selectedIndex:page,onDestinationSelected:go,destinations:[
      NavigationDestination(icon:const Icon(Icons.home_outlined),label:tr('الرئيسية','Home')),
      NavigationDestination(icon:const Icon(Icons.style_outlined),label:tr('تعلم','Learn')),
      NavigationDestination(icon:const Icon(Icons.quiz_outlined),label:tr('اختبار','Quiz')),
      NavigationDestination(icon:const Icon(Icons.search),label:tr('قاموس','Words')),
      NavigationDestination(icon:const Icon(Icons.insights),label:tr('تقدم','Stats')),
    ]));
}
class QuizPage extends StatefulWidget{
  final ProgressStore store;final String mode;final List<int> pool;final Future<void> Function(String) speak;
  const QuizPage({super.key,required this.store,required this.mode,required this.pool,required this.speak});
  @override State<QuizPage> createState()=>_QuizPageState();
}
class _QuizPageState extends State<QuizPage>{
  late final List<int> sequence;late List<String> options;late String expected, prompt;
  final input=TextEditingController();int pos=0, score=0;bool? result;bool done=false;
  ProgressStore get s=>widget.store;
  String tr(String a,String e)=>s.ui=='ar'?a:e;
  @override void initState(){super.initState();final pool=List.of(widget.pool)..shuffle();sequence=pool.take(10).toList();question();}
  String norm(String a)=>a.trim().toLowerCase().replaceAll(RegExp(r'\s+'),' ');
  void question(){
    final i=sequence[pos],w=words[i],foreign=w.inLang(s.lang);result=null;input.clear();
    final reverse=widget.mode=='reverse',type=widget.mode=='type'||widget.mode=='order';
    expected=reverse||type?foreign:w.ar;prompt=reverse||type?w.ar:foreign;
    final others=availableWords(s.lang).where((j)=>j!=i).map((j)=>reverse?words[j].inLang(s.lang):words[j].ar).where((x)=>x!=expected).toSet().toList()..shuffle();
    options=[expected,...others.take(3)]..shuffle();
    if(widget.mode=='truth'){final candidate=pos.isEven?expected:others.first;prompt='$foreign = $candidate';expected=candidate==expected?'true':'false';options=['true','false'];}
    if(widget.mode=='order'){final letters=foreign.runes.map(String.fromCharCode).toList()..shuffle();prompt='${w.ar}\n${letters.join(' ')}';}
  }
  void answer(String value){
    if(result!=null||done)return;setState((){result=norm(value)==norm(expected);if(result!)score++;s.practice(sequence[pos],result!,quiz:true);s.save();});
  }
  void next(){setState((){if(pos+1==sequence.length){done=true;s.sessions++;s.save();}else{pos++;question();}});}
  @override void dispose(){input.dispose();super.dispose();}
  @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:Text(tr('اختبار','Practice'))),body:ListView(padding:const EdgeInsets.all(20),children:[
    if(done)...[
      const Icon(Icons.emoji_events,size:90),Text('$score / ${sequence.length}',textAlign:TextAlign.center,style:Theme.of(context).textTheme.headlineLarge),const SizedBox(height:12),FilledButton(onPressed:()=>Navigator.pop(context,true),child:Text(tr('إنهاء','Finish'))),
    ]else...[
      Text('${pos+1} / ${sequence.length}'),LinearProgressIndicator(value:(pos+1)/sequence.length),const SizedBox(height:20),
      Text(widget.mode=='listen'&&result==null?tr('استمع ثم اختر','Listen and choose'):prompt,textAlign:TextAlign.center,style:Theme.of(context).textTheme.headlineMedium),
      if(widget.mode=='listen'||widget.mode=='choice')IconButton(onPressed:()=>widget.speak(words[sequence[pos]].inLang(s.lang)),icon:const Icon(Icons.volume_up,size:32)),
      if(widget.mode=='type'||widget.mode=='order')...[
        TextField(controller:input,enabled:result==null,decoration:InputDecoration(labelText:tr('الإجابة','Answer')),onSubmitted:answer),
        FilledButton(onPressed:result==null?()=>answer(input.text):null,child:Text(tr('تحقق','Check'))),
      ]else for(final option in options)Padding(padding:const EdgeInsets.symmetric(vertical:5),child:OutlinedButton(onPressed:result==null?()=>answer(option):null,child:Text(option=='true'?tr('صح','True'):option=='false'?tr('خطأ','False'):option))),
      if(result!=null)...[
        Text(result!?tr('إجابة صحيحة','Correct'):tr('الإجابة: $expected','Answer: $expected'),style:TextStyle(color:result!?Colors.green:Theme.of(context).colorScheme.error)),
        FilledButton(onPressed:next,child:Text(tr('التالي','Next'))),
      ],
    ],
  ]));
}
