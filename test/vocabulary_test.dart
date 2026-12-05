import 'package:flutter_test/flutter_test.dart';
import 'package:wordmaster/main.dart';
void main(){
  test('Starter vocabulary has translations in all offered languages',(){
    expect(words.length,24);
    for(final word in words){
      expect(word.ar,isNotEmpty);
      for(final lang in langs.keys){expect(word.inLang(lang),isNotEmpty);}
    }
  });
}
