import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wordmaster/progress.dart';
import 'package:wordmaster/course.dart';
void main(){
  test('mini-lessons have valid answers, six levels and Arabic explanations',(){
    expect(englishLessons.length,18);
    for(final level in levels){expect(englishLessons.where((l)=>l.level==level).length,3);}
    for(final l in englishLessons){expect(l.answer,inInclusiveRange(0,l.options.length-1));expect(l.explanationAr,isNotEmpty);}
  });
  test('queued saves keep latest state and detached snapshot',()async{
    SharedPreferences.setMockInitialValues({});
    final p=await SharedPreferences.getInstance(),s=ProgressStore(p)..load();
    s.practice(0,true);
    final old=s.snapshot(),first=s.save();
    s.practice(1,true);s.courses.add('en-US:lesson:0');
    await Future.wait([first,s.save()]);
    final restored=ProgressStore(p)..load();
    expect(restored.xp,10);expect(restored.learned.length,2);
    expect(restored.courses,contains('en-US:lesson:0'));
    expect(old['due'],hasLength(1));
  });
}
