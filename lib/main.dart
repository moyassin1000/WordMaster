import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(WordMaster(prefs: await SharedPreferences.getInstance()));
}

class Word {
  final String ar, en, fr, de, es;
  const Word(this.ar, this.en, this.fr, this.de, this.es);
  String inLang(String lang) => switch(lang) {'fr-FR'=>fr,'de-DE'=>de,'es-ES'=>es,_=>en};
}
const words = [
  Word('مرحبا','Hello','Bonjour','Hallo','Hola'),
  Word('شكرا','Thank you','Merci','Danke','Gracias'),
  Word('ماء','Water','Eau','Wasser','Agua'),
  Word('كتاب','Book','Livre','Buch','Libro'),
  Word('صديق','Friend','Ami','Freund','Amigo'),
  Word('صباح','Morning','Matin','Morgen','Mañana'),
  Word('منزل','House','Maison','Haus','Casa'),
  Word('طعام','Food','Nourriture','Essen','Comida'),
  Word('مدرسة','School','École','Schule','Escuela'),
  Word('قطار','Train','Train','Zug','Tren'),
  Word('مدينة','City','Ville','Stadt','Ciudad'),
  Word('وقت','Time','Temps','Zeit','Tiempo'),
  Word('شمس','Sun','Soleil','Sonne','Sol'),
  Word('قمر','Moon','Lune','Mond','Luna'),
  Word('قهوة','Coffee','Café','Kaffee','Café'),
  Word('حليب','Milk','Lait','Milch','Leche'),
  Word('مطار','Airport','Aéroport','Flughafen','Aeropuerto'),
  Word('فندق','Hotel','Hôtel','Hotel','Hotel'),
  Word('حديقة','Garden','Jardin','Garten','Jardín'),
  Word('عائلة','Family','Famille','Familie','Familia'),
  Word('عمل','Work','Travail','Arbeit','Trabajo'),
  Word('شارع','Street','Rue','Straße','Calle'),
  Word('تفاحة','Apple','Pomme','Apfel','Manzana'),
  Word('خبز','Bread','Pain','Brot','Pan'),
];
const langs = {'en-US':'الإنجليزية','fr-FR':'الفرنسية','de-DE':'الألمانية','es-ES':'الإسبانية'};

class WordMaster extends StatelessWidget {
  final SharedPreferences prefs;
  const WordMaster({super.key, required this.prefs});
  @override Widget build(BuildContext context) => MaterialApp(
    title:'WordMaster',debugShowCheckedModeBanner:false,
    theme:ThemeData(colorSchemeSeed:const Color(0xff6255dc),useMaterial3:true),
    darkTheme:ThemeData(colorSchemeSeed:const Color(0xff6255dc),brightness:Brightness.dark,useMaterial3:true),
    home: Splash(prefs:prefs),
  );
}
class Splash extends StatefulWidget {
  final SharedPreferences prefs;
  const Splash({super.key, required this.prefs});
  @override State<Splash> createState()=>_SplashState();
}
class _SplashState extends State<Splash> with SingleTickerProviderStateMixin {
  late final AnimationController anim;
  @override void initState(){super.initState();anim=AnimationController(vsync:this,duration:const Duration(milliseconds:2200));
    WidgetsBinding.instance.addPostFrameCallback((_){if(!mounted)return;if(MediaQuery.disableAnimationsOf(context)){go();}else{anim.forward().then((_) {if(mounted)go();});}});
  }
  void go()=>Navigator.of(context).pushReplacement(MaterialPageRoute(builder:(_)=>Home(prefs:widget.prefs)));
  @override void dispose(){anim.dispose();super.dispose();}
  @override Widget build(BuildContext context)=>Scaffold(backgroundColor:const Color(0xff171b38),body:Center(child:AnimatedBuilder(animation:anim,builder:(context,_) {
    final t=anim.value; final p=Curves.easeInOut.transform(t); final r=100*(1-p);
    final glyphs=['A','ع','文','あ','✓','♫'];
    return Column(mainAxisSize:MainAxisSize.min,children:[SizedBox(width:260,height:260,child:Stack(alignment:Alignment.center,children:[
      for(int i=0;i<glyphs.length;i++) Transform.translate(offset:Offset(math.cos(i*math.pi/3+t*2)*r,math.sin(i*math.pi/3+t*2)*r),child:Transform.rotate(angle:(1-p)*(i-2)*0.25,child:Opacity(opacity:1-p*0.7,child:Container(width:48,height:48,alignment:Alignment.center,decoration:BoxDecoration(color:Colors.primaries[i+2],borderRadius:BorderRadius.circular(13)),child:Text(glyphs[i],style:const TextStyle(fontSize:25,color:Colors.white,fontWeight:FontWeight.bold)))))),
      Transform.scale(scale:0.4+0.6*p,child:Opacity(opacity:p,child:Container(width:86,height:86,decoration:BoxDecoration(color:const Color(0xff7968f5),borderRadius:BorderRadius.circular(24)),child:const Icon(Icons.menu_book_rounded,color:Colors.white,size:48))))
    ])),Opacity(opacity:p,child:const Text('WordMaster',style:TextStyle(color:Colors.white,fontSize:32,fontWeight:FontWeight.bold))),const SizedBox(height:8),const Text('Learn. Practice. Master.',style:TextStyle(color:Colors.white70)),]);
  })));
}
class Home extends StatefulWidget {
  final SharedPreferences prefs;
  const Home({super.key,required this.prefs});
  @override State<Home> createState()=>_HomeState();
}
class _HomeState extends State<Home> {
  final tts=FlutterTts(); int tab=0; int index=0; bool flipped=false; int? selected;
  late String lang; late Set<String> favorites; late Set<String> learned; late int xp;
  late List<int> choices;
  String key(int i)=>'$lang:$i';
  @override void initState(){super.initState();lang=widget.prefs.getString('language')??'en-US'; favorites=(widget.prefs.getStringList('favorites')??[]).toSet();learned=(widget.prefs.getStringList('learned')??[]).toSet();xp=widget.prefs.getInt('xp')??0;newChoices();}
  void newChoices(){final a=List.generate(words.length,(i)=>i)..remove(index)..shuffle();choices=[index,...a.take(3)]..shuffle();selected=null;}
  void save(){widget.prefs.setString('language',lang);widget.prefs.setStringList('favorites',favorites.toList());widget.prefs.setStringList('learned',learned.toList());widget.prefs.setInt('xp',xp);}
  Future<void> speak(int i) async {try {await tts.stop();final available=await tts.isLanguageAvailable(lang);if(available!=true){if(mounted)notice('صوت اللغة غير متاح على الجهاز');return;}await tts.setLanguage(lang);await tts.setSpeechRate(0.45);await tts.speak(words[i].inLang(lang));}catch(_){if(mounted)notice('تعذر تشغيل النطق');}}
  void notice(String msg)=>ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(msg)));
  void favorite(int i){setState((){if(!favorites.add(key(i)))favorites.remove(key(i));save();});}
  void learn(int i){setState((){if(learned.add(key(i)))xp+=5;save();});}
  void next(){setState((){index=(index+1)%words.length;flipped=false;newChoices();});}
  @override void dispose(){tts.stop();super.dispose();}
  Widget wordTile(int i)=>Card(child:ListTile(title:Text(words[i].inLang(lang)),subtitle:Text(words[i].ar),leading:IconButton(onPressed:()=>speak(i),icon:const Icon(Icons.volume_up)),trailing:IconButton(onPressed:()=>favorite(i),icon:Icon(favorites.contains(key(i))?Icons.favorite:Icons.favorite_border))));
  @override Widget build(BuildContext context){final count=learned.where((s)=>s.startsWith('$lang:')).length;final day=DateTime.now().difference(DateTime(2020)).inDays%words.length;
    final pages=<Widget>[
      ListView(padding:const EdgeInsets.all(16),children:[Text('أهلاً بك!',style:Theme.of(context).textTheme.headlineMedium),const SizedBox(height:12),Text('كلمة اليوم',style:Theme.of(context).textTheme.titleLarge),wordTile(day),const SizedBox(height:16),Card(child:Padding(padding:const EdgeInsets.all(20),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text('تقدمك: $count / ${words.length}'),const SizedBox(height:10),LinearProgressIndicator(value:count/words.length),const SizedBox(height:10),Text('نقاط الخبرة: $xp XP'),Text('المستوى التدريبي: ${1+xp~/50}')]))),FilledButton.icon(onPressed:()=>setState(()=>tab=1),icon:const Icon(Icons.school),label:const Text('ابدأ التعلم')),OutlinedButton(onPressed:()=>setState(()=>tab=2),child:const Text('اختبار قصير'))]),
      ListView(padding:const EdgeInsets.all(16),children:[Text('بطاقة ${index+1} من ${words.length}'),const SizedBox(height:12),GestureDetector(onTap:()=>setState(()=>flipped=!flipped),child:Card(child:SizedBox(height:200,child:Center(child:AnimatedSwitcher(duration:const Duration(milliseconds:250),child:Text(flipped?words[index].ar:words[index].inLang(lang),key:ValueKey(flipped),style:Theme.of(context).textTheme.headlineMedium)))))),const Center(child:Text('اضغط على البطاقة لإظهار الترجمة')),Row(mainAxisAlignment:MainAxisAlignment.center,children:[IconButton(onPressed:()=>speak(index),icon:const Icon(Icons.volume_up)),IconButton(onPressed:()=>favorite(index),icon:Icon(favorites.contains(key(index))?Icons.favorite:Icons.favorite_border))]),FilledButton(onPressed:learned.contains(key(index))?null:()=>learn(index),child:const Text('تم تعلم الكلمة')),OutlinedButton(onPressed:next,child:const Text('الكلمة التالية'))]),
      ListView(padding:const EdgeInsets.all(16),children:[Text('اختر الترجمة الصحيحة',style:Theme.of(context).textTheme.titleLarge),const SizedBox(height:12),Text(words[index].inLang(lang),style:Theme.of(context).textTheme.headlineMedium),IconButton(onPressed:()=>speak(index),icon:const Icon(Icons.volume_up)),for(final c in choices) Padding(padding:const EdgeInsets.symmetric(vertical:4),child:OutlinedButton(onPressed:selected!=null?null:()=>setState((){selected=c;if(c==index){xp+=10;learned.add(key(index));save();}}),child:Text(words[c].ar))),if(selected!=null)...[Text(selected==index?'إجابة صحيحة!':'الإجابة الصحيحة: ${words[index].ar}'),FilledButton(onPressed:next,child:const Text('السؤال التالي'))]]),
      ListView(padding:const EdgeInsets.all(16),children:[const Text('كلماتك المفضلة'),if(!favorites.any((s)=>s.startsWith('$lang:')))const Padding(padding:EdgeInsets.all(20),child:Text('لم تحفظ كلمات بعد')),for(int i=0;i<words.length;i++)if(favorites.contains(key(i)))wordTile(i)])
    ];
    return Directionality(textDirection:TextDirection.rtl,child:Scaffold(appBar:AppBar(title:const Text('WordMaster'),actions:[DropdownButton<String>(value:lang,items:langs.entries.map((e)=>DropdownMenuItem(value:e.key,child:Text(e.value))).toList(),onChanged:(v){if(v==null)return;setState((){lang=v;index=0;flipped=false;newChoices();save();});}),const SizedBox(width:12)]),body:SafeArea(child:pages[tab]),bottomNavigationBar:NavigationBar(selectedIndex:tab,onDestinationSelected:(i)=>setState(()=>tab=i),destinations:const [NavigationDestination(icon:Icon(Icons.home_outlined),label:'الرئيسية'),NavigationDestination(icon:Icon(Icons.style_outlined),label:'تعلم'),NavigationDestination(icon:Icon(Icons.quiz_outlined),label:'اختبار'),NavigationDestination(icon:Icon(Icons.favorite_border),label:'المفضلة')])));
  }
}
