import 'dart:convert';
import 'package:flutter/services.dart';
import 'progress.dart';
import 'vocabulary.dart';

class NativeFeatures {
  static const _channel=MethodChannel('wordmaster/native');
  static Future<void> updateWidget(ProgressStore s) async {
    try {
      await _channel.invokeMethod<void>('widgetUpdate',{
        'words':jsonEncode(words.where((w)=>w.inLang(s.lang).isNotEmpty).map((w)=>{'word':w.inLang(s.lang),'ar':w.ar}).toList()),
        'streak':s.streak,'xp':s.xp,'today':s.today,'goal':s.goal,'ui':s.ui,
      });
    } catch (_) {}
  }
  static Future<Map<String,dynamic>> reminder() async {
    try {return Map<String,dynamic>.from(await _channel.invokeMapMethod<String,dynamic>('reminderStatus')??{});}
    catch (_){return {};}
  }
  static Future<bool> schedule(int hour,int minute,String ui) async {
    try{return await _channel.invokeMethod<bool>('scheduleReminder',{'hour':hour,'minute':minute,'ui':ui})??false;}catch(_){return false;}
  }
  static Future<String?> speech(String language)=>_channel.invokeMethod<String>('speech',{'lang':language});
  static Future<String?> ocr()=>_channel.invokeMethod<String>('ocr');
  static Future<String?> translate(String text,String source,String target)=>_channel.invokeMethod<String>('translate',{'text':text,'source':source,'target':target});
  static Future<void> cancel() async {try{await _channel.invokeMethod<void>('cancelReminder');}catch(_){}}
}
