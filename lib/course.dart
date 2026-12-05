import 'package:flutter/material.dart';
import 'progress.dart';
import 'vocabulary.dart';

class MiniLesson {
  final String level,title,arabic,explanation,explanationAr,examples,question,feedback;
  final List<String> options;
  final int answer;
  const MiniLesson(this.level,this.title,this.arabic,this.explanation,this.explanationAr,this.examples,this.question,this.options,this.answer,this.feedback);
}
const englishLessons=<MiniLesson>[
MiniLesson("A1","Be: am, is, are","فعل الكينونة","Use am with I, is with he/she/it, and are with you/we/they.","نستخدم am مع I، وis مع he وshe وit، وare مع you وwe وthey.","I am ready. She is a teacher. They are friends.","She ___ at home.",["am","is","are"],1,"She is third-person singular."),
MiniLesson("A1","Simple present","المضارع البسيط","Use the base verb for I/you/we/they and usually add -s for he/she/it. Use do/does for questions.","نستخدم الفعل في صورته الأساسية مع I وyou وwe وthey، وغالبًا نضيف s مع he وshe وit. للسؤال نستخدم do أو does.","I read every day. He reads every day. Do you read?","He ___ coffee every morning.",["drink","drinks","drinking"],1,"With he, use drinks."),
MiniLesson("A1","Articles","أدوات التعريف والتنكير","Use a before a consonant sound, an before a vowel sound, and the for a specific known thing.","نستخدم a قبل صوت ساكن وan قبل صوت متحرك، وthe للإشارة إلى شيء محدد معروف.","A book. An apple. The book on the table.","She has ___ umbrella.",["a","an","the only"],1,"Umbrella begins with a vowel sound."),
MiniLesson("A2","Past simple","الماضي البسيط","Use the past simple for finished past actions. Regular verbs add -ed; irregular verbs have special forms.","نستخدم الماضي البسيط للأحداث المنتهية. الأفعال المنتظمة تأخذ ed، وغير المنتظمة لها أشكال خاصة.","We visited Cairo yesterday. She went home.","Yesterday, I ___ to the station.",["go","went","going"],1,"Went is the past form of go."),
MiniLesson("A2","Comparatives","المقارنة","Short adjectives often take -er; longer ones often use more. Use than to introduce the comparison.","غالبًا نضيف er للصفات القصيرة ونستخدم more مع الطويلة، ثم than للمقارنة.","This room is bigger than that one. This trip is more expensive.","This bag is ___ than mine.",["heavy","heavier","heaviest"],1,"Heavier is the comparative."),
MiniLesson("A2","Future plans","خطط المستقبل","Use be going to for intended plans; the present continuous can describe arrangements.","نستخدم be going to للخطط المقصودة، وقد نستخدم المضارع المستمر للترتيبات المؤكدة.","I am going to study tonight. We are meeting at six.","I am ___ visit my friend tomorrow.",["going to","went to","go"],0,"Be going to is followed by the base verb."),
MiniLesson("B1","Present perfect","المضارع التام","Have/has plus the past participle connects a past event with the present. Use the past simple with a finished time such as yesterday.","نستخدم have أو has مع التصريف الثالث لربط الماضي بالحاضر. مع وقت ماضٍ منتهٍ مثل yesterday نستخدم الماضي البسيط.","I have finished my work. She visited us yesterday.","She has never ___ sushi.",["eat","ate","eaten"],2,"Eaten is the past participle."),
MiniLesson("B1","First conditional","الشرط الأول","Use if + present simple, then will + base verb for a possible future result.","نستخدم if مع المضارع البسيط ثم will مع المصدر لنتيجة مستقبلية محتملة.","If it rains, we will stay home.","If I finish early, I ___ you.",["will call","called","would have called"],0,"Will call describes the possible future result."),
MiniLesson("B1","Relative clauses","جمل الوصل","Use who for people, which for things, and that for many defining clauses.","نستخدم who للأشخاص وwhich للأشياء وthat في كثير من جمل الوصل المحددة.","The woman who helped me is a nurse. The phone that I bought works well.","The person ___ lives next door is kind.",["which","who","where"],1,"Who refers to a person."),
MiniLesson("B2","Second conditional","الشرط الثاني","If + past simple and would + base verb describe hypothetical present or future situations.","نستخدم if مع الماضي البسيط وwould مع المصدر لوصف موقف افتراضي في الحاضر أو المستقبل.","If I had more time, I would learn Japanese.","If I knew the answer, I ___ tell you.",["will","would","have"],1,"Would expresses the hypothetical result."),
MiniLesson("B2","Passive voice","المبني للمجهول","Use a form of be plus a past participle when the action or recipient matters more than the agent.","نستخدم شكلًا من be مع التصريف الثالث عندما يكون الفعل أو المتلقي أهم من الفاعل.","The bridge was built in 1990. The documents are checked daily.","The report ___ yesterday.",["was completed","completed it","is completing"],0,"Was completed is past simple passive."),
MiniLesson("B2","Reported speech","الكلام المنقول","When reporting past speech, pronouns and tense often change; backshift is not always necessary if the statement remains true.","عند نقل كلام سابق تتغير الضمائر والزمن غالبًا، ولا يكون إرجاع الزمن لازمًا دائمًا إذا ظل الكلام صحيحًا.","He said he was tired. She told me she would call.","Direct: I am tired. Reported: He said he ___ tired.",["am","were","was"],2,"Was is the usual backshift of am in this example."),
MiniLesson("C1","Concession","التنازل والاستدراك","Although introduces a clause; despite introduces a noun or -ing phrase. Use these to acknowledge a counterpoint.","تسبق although جملة، بينما تسبق despite اسمًا أو صيغة ing. تُستخدمان للاعتراف بحجة مقابلة.","Although the task was difficult, we finished it. Despite the delay, we arrived.","___ the heavy rain, the event continued.",["Although","Despite","Because"],1,"Despite takes the noun phrase the heavy rain."),
MiniLesson("C1","Hedging claims","تخفيف الجزم","Use may, might, appears to and suggests to express uncertainty and avoid claims stronger than the evidence.","نستخدم may وmight وappears to وsuggests للتعبير عن عدم اليقين وتجنب الجزم بما يتجاوز الأدلة.","The findings suggest that the method may help some learners.","Which phrase makes the least certain claim?",["This proves it.","This may indicate a trend.","This is always true."],1,"May indicates a possibility rather than certainty."),
MiniLesson("C1","Inversion for emphasis","القلب للتوكيد","After a fronted negative adverbial such as never or rarely, formal English often places the auxiliary before the subject.","بعد ظرف نفي متقدم مثل never أو rarely، غالبًا يتقدم الفعل المساعد على الفاعل في الأسلوب الرسمي.","Never have I seen such a view. Rarely do we see this result.","Rarely ___ such clear evidence.",["we see","do we see","see we do"],1,"The auxiliary do precedes the subject."),
MiniLesson("C2","Register and nuance","السجل اللغوي والدقة","Choose wording that matches the audience and purpose. Formal language is not automatically clearer or better.","اختر صياغة تناسب الجمهور والهدف. الأسلوب الرسمي ليس بالضرورة أوضح أو أفضل.","Could you clarify the proposal? vs. Can you explain what you mean?","Which is the most suitable neutral opening in a formal request?",["Yo, tell me now.","I would appreciate clarification.","Give it to me."],1,"The second option is polite and appropriate for a formal request."),
MiniLesson("C2","Ambiguity and scope","الغموض ونطاق المعنى","The position of only can change what is restricted. Place it close to the intended focus and revise ambiguous sentences.","قد يغير موضع only الجزء المقيد من المعنى. ضعها بالقرب من الجزء المقصود وتجنب الغموض.","Only Lina reviewed the draft. Lina reviewed only the draft.","Which sentence says nobody except Lina reviewed it?",["Lina only reviewed it.","Only Lina reviewed it.","Lina reviewed only it."],1,"Only before Lina restricts the person."),
MiniLesson("C2","Rhetorical contrast","المقابلة البلاغية","Parallel structures and precise contrast can make complex arguments easier to follow.","تساعد التراكيب المتوازية والمقابلة الدقيقة على توضيح الحجج المعقدة.","The issue is not whether change is possible, but whether it is sustainable.","Choose the most parallel structure.",["The goal is not to replace teachers but to support them.","The goal is not replacing teachers but to support.","The goal is not teachers but supporting."],0,"Both parts use parallel to-infinitive structures."),
];

const additionalLessons=<String,List<MiniLesson>>{
"fr-FR":<MiniLesson>[
MiniLesson("A1","Être","فعل être","Use je suis, tu es, il/elle est, nous sommes, vous êtes, ils/elles sont.","تصريف être: je suis، tu es، il/elle est، nous sommes، vous êtes، ils/elles sont.","Je suis étudiant. Elle est ici.","Nous ___ prêts.",["suis","sommes","sont"],1,"Nous takes sommes."),
MiniLesson("A1","Articles","أدوات التعريف","Use un or une for an unspecified singular noun, le/la for a specified noun; les is plural.","نستخدم un أو une للمفرد غير المحدد، le أو la للمحدد، وles للجمع.","Un livre. Une table. Les livres.","___ table est grande.",["Le","La","Les"],1,"Table is feminine singular."),
MiniLesson("A1","Avoir","فعل avoir","Avoir expresses possession; j’ai, tu as, il/elle a, nous avons, vous avez, ils/elles ont.","يعبّر avoir عن الملكية. من تصريفاته j’ai وtu as وil a وnous avons.","J’ai un livre. Vous avez un billet.","Ils ___ un chien.",["a","avons","ont"],2,"Ils takes ont."),
],
"de-DE":<MiniLesson>[
MiniLesson("A1","Sein","فعل sein","Ich bin, du bist, er/sie/es ist, wir sind, ihr seid, sie/Sie sind.","تصريف sein: ich bin، du bist، er/sie/es ist، wir sind، ihr seid، sie/Sie sind.","Ich bin hier. Wir sind müde.","Du ___ hier.",["bin","bist","ist"],1,"Du takes bist."),
MiniLesson("A1","Articles","أدوات التعريف","In the nominative singular, der is masculine, die feminine, das neuter; learn each noun with its article.","في حالة الرفع للمفرد: der للمذكر، die للمؤنث، das للمحايد. احفظ أداة كل اسم معه.","Der Tisch. Die Tür. Das Buch.","___ Buch ist neu.",["Der","Die","Das"],2,"Buch is neuter."),
MiniLesson("A1","Verb position","موقع الفعل","In a main declarative clause, the finite verb normally occupies the second constituent position.","في الجملة الخبرية الرئيسية يأتي الفعل المصرف عادةً في الموقع الثاني من عناصر الجملة.","Ich lerne Deutsch. Heute lerne ich Deutsch.","Heute ___ ich Deutsch.",["lerne","lernen","gelernt"],0,"Lerne is the finite verb in second position."),
],
"es-ES":<MiniLesson>[
MiniLesson("A1","Ser","فعل ser","Use ser for identity and many descriptions: soy, eres, es, somos, sois, son.","نستخدم ser للهوية وكثير من الأوصاف: soy، eres، es، somos، sois، son.","Soy estudiante. Ella es médica.","Nosotros ___ amigos.",["soy","somos","son"],1,"Nosotros takes somos."),
MiniLesson("A1","Gender and articles","الجنس وأدوات التعريف","Use el/la for definite singular nouns and los/las for plural; learn gender with nouns.","نستخدم el أو la للمفرد المحدد، وlos أو las للجمع؛ احفظ جنس الاسم.","El libro. La casa. Las casas.","___ casa es grande.",["El","La","Los"],1,"Casa is feminine singular."),
MiniLesson("A1","Tener","فعل tener","Tener means to have: tengo, tienes, tiene, tenemos, tenéis, tienen.","يعني tener أن يملك. من تصريفاته tengo وtienes وtiene وtenemos.","Tengo agua. Ella tiene un libro.","Yo ___ una pregunta.",["tengo","tienes","tiene"],0,"Yo takes tengo."),
],
};
List<MiniLesson> lessonsFor(String lang)=>lang=='en-US'?englishLessons:additionalLessons[lang]??const <MiniLesson>[];
const levels=['A1','A2','B1','B2','C1','C2'];
class CoursePage extends StatefulWidget{
  final ProgressStore store;final Future<void> Function(String) speak;
  const CoursePage({super.key,required this.store,required this.speak});
  @override State<CoursePage> createState()=>_CoursePageState();
}
class _CoursePageState extends State<CoursePage>{
  ProgressStore get s=>widget.store;
  String tr(String a,String e)=>s.ui=='ar'?a:e;
  List<MiniLesson> get lessons=>lessonsFor(s.lang);
  String lessonKey(int i)=>'${s.lang}:lesson:$i';
  bool passed(int i)=>s.courses.contains(lessonKey(i));
  bool unlocked(String level){
    final ix=levels.indexOf(level);
    return ix<=0||List.generate(lessons.length,(i)=>i).where((i)=>lessons[i].level==levels[ix-1]).every(passed);
  }
  Future<void> lesson(int i)async{
    final done=await Navigator.push<bool>(context,MaterialPageRoute(builder:(_)=>LessonPage(lesson:lessons[i],arabic:s.ui=='ar',speak:widget.speak)));
    if(!mounted||done!=true)return;
    setState((){if(s.courses.add(lessonKey(i)))s.xp+=15;});
    await s.save();
  }
  Future<void> placement()async {
    await Navigator.push(context,MaterialPageRoute(builder:(_)=>VocabularyCheck(store:s)));
  }
  @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:Text(tr('مسار التعلم','Learning path'))),body:ListView(padding:const EdgeInsets.all(16),children:[
    Text(tr('اختبار مفردات قصير لجميع اللغات','Short vocabulary check for every language'),style:Theme.of(context).textTheme.titleLarge),
    Text(tr('يقيس كلمات المحتوى الحالي فقط، ولا يحدد مستوى CEFR رسميًا.','Checks the current starter vocabulary only, not official CEFR proficiency.')),
    FilledButton(onPressed:placement,child:Text(tr('ابدأ اختبار المفردات','Start vocabulary check'))),
    const SizedBox(height:18),
    if(lessons.isNotEmpty)...[
      Text(tr('دروس قواعد مصغرة','Grammar mini-lessons'),style:Theme.of(context).textTheme.titleLarge),
      Text(tr('${lessons.length} درسًا تمهيديًا. ليست دورة كاملة أو شهادة، وتحتاج مراجعة لغوية قبل النشر التجاري.','${lessons.length} introductory mini-lessons. Not a complete curriculum or certification. Requires editorial review before commercial release.')),
      for(final level in levels.where((level)=>lessons.any((l)=>l.level==level)))Card(child:ExpansionTile(title:Text(level),leading:Icon(unlocked(level)?Icons.school_outlined:Icons.lock_outline),
        subtitle:Text('${List.generate(lessons.length,(i)=>i).where((i)=>lessons[i].level==level&&passed(i)).length}/3'),
        children:[
          if(!unlocked(level))Padding(padding:const EdgeInsets.all(10),child:Text(tr('أكمل دروس المستوى السابق أولًا','Complete the previous set first'))),
          for(int i=0;i<lessons.length;i++)if(lessons[i].level==level)ListTile(
            enabled:unlocked(level),title:Text(tr(lessons[i].arabic,lessons[i].title)),
            trailing:Icon(passed(i)?Icons.check_circle:Icons.chevron_right),onTap:unlocked(level)?()=>lesson(i):null),
        ])),
    ]else Text(tr('الدروس المتقدمة لهذه اللغة غير متاحة بعد. استخدم البطاقات والاختبارات الحالية.','Advanced grammar lessons for this language are not yet available. Use the current flashcards and quizzes.')),
  ]));
}
class LessonPage extends StatefulWidget{
  final MiniLesson lesson;final bool arabic;final Future<void> Function(String) speak;
  const LessonPage({super.key,required this.lesson,required this.arabic,required this.speak});
  @override State<LessonPage> createState()=>_LessonPageState();
}
class _LessonPageState extends State<LessonPage>{
  int? selected;
  String tr(String a,String e)=>widget.arabic?a:e;
  @override Widget build(BuildContext context){
    final l=widget.lesson;
    return Scaffold(appBar:AppBar(title:Text('${l.level} • ${tr(l.arabic,l.title)}')),body:ListView(padding:const EdgeInsets.all(20),children:[
      Text(l.title,style:Theme.of(context).textTheme.headlineMedium),
      const SizedBox(height:12),Text(tr(l.explanationAr,l.explanation)),
      Card(child:ListTile(title:Text(l.examples),trailing:IconButton(onPressed:()=>widget.speak(l.examples),icon:const Icon(Icons.volume_up)))),
      const SizedBox(height:18),Text(l.question,style:Theme.of(context).textTheme.titleLarge),
      for(int i=0;i<l.options.length;i++)OutlinedButton(onPressed:selected!=null?null:()=>setState(()=>selected=i),child:Text(l.options[i])),
      if(selected!=null)...[
        Text(selected==l.answer?tr('إجابة صحيحة','Correct'):tr('حاول مرة أخرى','Try again')),
        Text(l.feedback),
        if(selected==l.answer)FilledButton(onPressed:()=>Navigator.pop(context,true),child:Text(tr('إكمال الدرس','Complete lesson')))
        else FilledButton(onPressed:()=>setState(()=>selected=null),child:Text(tr('إعادة المحاولة','Retry'))),
      ],
    ]));
  }
}
class VocabularyCheck extends StatefulWidget{
  final ProgressStore store;
  const VocabularyCheck({super.key,required this.store});
  @override State<VocabularyCheck> createState()=>_VocabularyCheckState();
}
class _VocabularyCheckState extends State<VocabularyCheck>{
  late final List<int> sequence;late List<String> options;int pos=0,score=0;bool? correct;bool done=false;
  String get lang=>widget.store.lang;
  String tr(String a,String e)=>widget.store.ui=='ar'?a:e;
  @override void initState(){super.initState();final ids=availableWords(lang)..shuffle();sequence=ids.take(15).toList();prepare();}
  void prepare(){final w=words[sequence[pos]], other=quizDistractors(sequence[pos],lang,reverse:false)..shuffle();options=[w.ar,...other.take(3)]..shuffle();correct=null;}
  void answer(String value){if(correct!=null)return;setState((){correct=value==words[sequence[pos]].ar;if(correct!)score++;});}
  void next(){setState((){if(pos+1>=sequence.length){done=true;}else{pos++;prepare();}});}
  @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:Text(tr('اختبار المفردات','Vocabulary check'))),body:ListView(padding:const EdgeInsets.all(20),children:[
    if(done)...[
      const Icon(Icons.insights,size:72),
      Text('$score / ${sequence.length}',textAlign:TextAlign.center,style:Theme.of(context).textTheme.headlineLarge),
      Text(score/sequence.length>=.8?tr('أساس المفردات الحالي جيد؛ انتقل للمراجعة والتدريب.','Good knowledge of this starter set; continue practice.'):score/sequence.length>=.5?tr('راجع الكلمات التي لا تزال صعبة.','Review words that are still difficult.'):tr('ابدأ بالبطاقات الأساسية.','Start with basic flashcards.')),
      Text(tr('هذه نتيجة اختبار مفردات، وليست تصنيف CEFR.','This is a vocabulary score, not a CEFR placement.')),
      FilledButton(onPressed:()=>Navigator.pop(context),child:Text(tr('إنهاء','Finish'))),
    ]else...[
      Text('${pos+1} / ${sequence.length}'),LinearProgressIndicator(value:(pos+1)/sequence.length),const SizedBox(height:12),
      Text(words[sequence[pos]].inLang(lang),style:Theme.of(context).textTheme.headlineMedium),
      for(final o in options)OutlinedButton(onPressed:correct!=null?null:()=>answer(o),child:Text(o)),
      if(correct!=null)...[Text(tr('الإجابة: ','Answer: ')+words[sequence[pos]].ar),FilledButton(onPressed:next,child:Text(tr('التالي','Next')))],
    ],
  ]));
}
