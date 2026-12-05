import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

String dateKey(DateTime d) => '${d.year}-${d.month.toString().padLeft(2,'0')}-${d.day.toString().padLeft(2,'0')}';
class ProgressStore {
  final SharedPreferences prefs;
  void Function()? afterSave;
  ProgressStore(this.prefs);
  String lang='en-US', ui='ar', theme='system';
  int xp=0, goal=10, total=0, correct=0, sessions=0;
  double speed=.45;
  bool effects=true, ads=false;
  Set<String> favorites={}, learned={};
  Map<String,int> daily={}, due={}, intervals={};
  Map<String,Set<String>> groups={};
  Map<String,Set<String>> groupMap(Map<String,dynamic> input)=>input.map((k,v)=>MapEntry(k,(v is List?v.whereType<String>():<String>[]).toSet()));
  Map<String,dynamic> readMap(String k) {
    try {return Map<String,dynamic>.from(jsonDecode(prefs.getString(k)??'{}') as Map);}
    catch(_){return {};}
  }
  Map<String,int> ints(Map<String,dynamic> m)=>m.map((k,v)=>MapEntry(k,v is int?v:0));
  void load(){
    lang=prefs.getString('language')??'en-US';ui=prefs.getString('ui')??'ar';theme=prefs.getString('theme')??'system';
    xp=prefs.getInt('xp')??0;goal=(prefs.getInt('goal')??10).clamp(5,50).toInt();total=prefs.getInt('total')??0;correct=prefs.getInt('correct')??0;sessions=prefs.getInt('sessions')??0;
    speed=(prefs.getDouble('speed')??.45).clamp(.2,.8).toDouble();effects=prefs.getBool('effects')??true;ads=prefs.getBool('test_ads')??false;
    favorites=(prefs.getStringList('favorites')??[]).toSet();learned=(prefs.getStringList('learned')??[]).toSet();
    groups=groupMap(readMap('groups'));daily=ints(readMap('daily'));due=ints(readMap('due'));intervals=ints(readMap('intervals'));
  }
  Future<void> save() async {
    await prefs.setString('language',lang);await prefs.setString('ui',ui);await prefs.setString('theme',theme);
    await prefs.setInt('xp',xp);await prefs.setInt('goal',goal);await prefs.setInt('total',total);await prefs.setInt('correct',correct);await prefs.setInt('sessions',sessions);
    await prefs.setDouble('speed',speed);await prefs.setBool('effects',effects);await prefs.setBool('test_ads',ads);
    await prefs.setStringList('favorites',favorites.toList());await prefs.setStringList('learned',learned.toList());
    await prefs.setString('groups',jsonEncode(groups.map((k,v)=>MapEntry(k,v.toList()))));await prefs.setString('daily',jsonEncode(daily));await prefs.setString('due',jsonEncode(due));await prefs.setString('intervals',jsonEncode(intervals));
    afterSave?.call();
  }
  String key(int i)=>'$lang:$i';
  int get today=>daily[dateKey(DateTime.now())]??0;
  int get streak {var d=DateTime.now();if(today==0)d=d.subtract(const Duration(days:1));var n=0;while((daily[dateKey(d)]??0)>0){n++;d=d.subtract(const Duration(days:1));}return n;}
  bool isDue(int i)=>due.containsKey(key(i)) && due[key(i)]!<=DateTime.now().millisecondsSinceEpoch;
  void practice(int i,bool ok,{bool quiz=false}){
    final k=key(i), date=dateKey(DateTime.now());daily[date]=(daily[date]??0)+1;
    if(quiz){total++;if(ok)correct++;}
    if(ok){learned.add(k);xp+=quiz?10:5;}else{learned.remove(k);}
    final days=ok?((intervals[k]??0)==0?1:((intervals[k]??1)*2).clamp(1,60).toInt()):0;
    intervals[k]=days;due[k]=DateTime.now().add(days==0?const Duration(minutes:10):Duration(days:days)).millisecondsSinceEpoch;
  }
  Map<String,dynamic> snapshot()=>{'groups':groups.map((k,v)=>MapEntry(k,v.toList())),'xp':xp,'favorites':favorites.toList(),'learned':learned.toList(),'daily':daily,'due':due,'intervals':intervals,'total':total,'correct':correct,'sessions':sessions};
  void restore(Map<String,dynamic> m){
    groups=groupMap(Map<String,dynamic>.from(m['groups'] as Map? ?? {}));
    xp=(m['xp'] as num?)?.toInt()??0;total=(m['total'] as num?)?.toInt()??0;correct=(m['correct'] as num?)?.toInt()??0;sessions=(m['sessions'] as num?)?.toInt()??0;
    favorites=Set<String>.from(m['favorites'] as List? ?? []);learned=Set<String>.from(m['learned'] as List? ?? []);
    daily=ints(Map<String,dynamic>.from(m['daily'] as Map? ?? {}));due=ints(Map<String,dynamic>.from(m['due'] as Map? ?? {}));intervals=ints(Map<String,dynamic>.from(m['intervals'] as Map? ?? {}));
  }
}
