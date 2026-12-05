import 'package:flutter_test/flutter_test.dart';
import 'package:wordmaster/vocabulary.dart';
import 'package:wordmaster/progress.dart';
import 'package:shared_preferences/shared_preferences.dart';
void main(){
  test('all translations and topic indices valid',(){
    expect(words.length,greaterThan(80));
    for(final w in [...words,...phrases]){expect(w.ar,isNotEmpty);for(final lang in ['en-US','fr-FR','de-DE','es-ES']){expect(w.inLang(lang),isNotEmpty);}}
    expect(langs.length,19);
    for(final lang in langs.keys){expect(availableWords(lang).length,greaterThanOrEqualTo(24));}
    for(final group in categories.values){for(final i in group){expect(i,inInclusiveRange(0,words.length-1));}}
  });
  test('review progress persists and is language specific',()async{
    SharedPreferences.setMockInitialValues({});
    final p=await SharedPreferences.getInstance();
    final s=ProgressStore(p)..load();
    s.practice(0,true,quiz:true);
    expect(s.xp,10);expect(s.correct,1);expect(s.learned.contains('en-US:0'),isTrue);
    expect(s.isDue(0),isFalse);
    s.lang='fr-FR';expect(s.learned.contains(s.key(0)),isFalse);
    await s.save();final restored=ProgressStore(p)..load();expect(restored.xp,10);expect(restored.lang,'fr-FR');
    s.groups['Travel']={'en-US:9','fr-FR:9'};await s.save();expect((ProgressStore(p)..load()).groups['Travel'],contains('en-US:9'));
  });
}
