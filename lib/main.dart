import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'progress.dart';
import 'learning.dart';
import 'cloud.dart';
import 'billing.dart';
import 'cloud_sync.dart';
export 'vocabulary.dart';
void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store=ProgressStore(await SharedPreferences.getInstance())..load();
  await Cloud.init();
  CloudSync.attach(store);
  runApp(WordMaster(store:store));
  BillingService.init();
}
class WordMaster extends StatefulWidget {
  final ProgressStore store;
  const WordMaster({super.key,required this.store});
  @override State<WordMaster> createState()=>_WordMasterState();
  static void refresh(BuildContext context)=>context.findAncestorStateOfType<_WordMasterState>()?.refresh();
}
class _WordMasterState extends State<WordMaster>{
  void refresh()=>setState((){});
  @override Widget build(BuildContext context)=>MaterialApp(
    title:'WordMaster',debugShowCheckedModeBanner:false,
    localizationsDelegates:GlobalMaterialLocalizations.delegates,
    supportedLocales:const [Locale('ar'),Locale('en')],
    locale:Locale(widget.store.ui),
    theme:ThemeData(colorSchemeSeed:const Color(0xff6255dc),useMaterial3:true),
    darkTheme:ThemeData(colorSchemeSeed:const Color(0xff6255dc),brightness:Brightness.dark,useMaterial3:true),
    themeMode:switch(widget.store.theme){'dark'=>ThemeMode.dark,'light'=>ThemeMode.light,_=>ThemeMode.system},
    home:Splash(store:widget.store));
}
class Splash extends StatefulWidget {
  final ProgressStore store;
  const Splash({super.key, required this.store});
  @override State<Splash> createState()=>_SplashState();
}
class _SplashState extends State<Splash> with SingleTickerProviderStateMixin {
  late final AnimationController anim;
  @override void initState(){super.initState();anim=AnimationController(vsync:this,duration:const Duration(milliseconds:2200));
    WidgetsBinding.instance.addPostFrameCallback((_){if(!mounted)return;if(MediaQuery.disableAnimationsOf(context)||!widget.store.effects){go();}else{anim.forward().then((_) {if(mounted)go();});}});
  }
  void go()=>Navigator.of(context).pushReplacement(MaterialPageRoute(builder:(_)=>LearningHome(store:widget.store)));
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
