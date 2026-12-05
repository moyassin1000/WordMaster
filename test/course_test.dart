import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wordmaster/progress.dart';
import 'package:wordmaster/course.dart';
import 'package:wordmaster/vocabulary.dart';
void main(){
  test('mini-lessons have valid answers, six levels and Arabic explanations',(){
    expect(englishLessons.length,18);
    for(final level in levels){expect(englishLessons.where((l)=>l.level==level).length,3);}
    for(final l in englishLessons){expect(l.answer,inInclusiveRange(0,l.options.length-1));expect(l.explanationAr,isNotEmpty);}
  });
  test('all 19 languages contain at least 40 words and distractors exclude ambiguous translations',(){
    for(final lang in langs.keys){
      expect(availableWords(lang).length,greaterThanOrEqualTo(40));
      for(final i in availableWords(lang)){
        final w=words[i];
        final valid=availableWords(lang).where((j)=>normalizedQuizText(words[j].inLang(lang))==normalizedQuizText(w.inLang(lang))).map((j)=>normalizedQuizText(words[j].ar)).toSet();
        final options=quizDistractors(i,lang,reverse:false);
        expect(options.length,greaterThanOrEqualTo(3));
        expect(options.any((x)=>valid.contains(normalizedQuizText(x))),isFalse);
      }
    }
    for(final lang in ['fr-FR','de-DE','es-ES']){expect(lessonsFor(lang).length,3);}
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
