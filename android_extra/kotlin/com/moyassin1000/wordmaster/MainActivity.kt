package com.moyassin1000.wordmaster

import android.Manifest
import android.app.Activity
import android.speech.RecognizerIntent
import com.google.mlkit.common.model.DownloadConditions
import com.google.mlkit.nl.translate.TranslateLanguage
import com.google.mlkit.nl.translate.Translation
import com.google.mlkit.nl.translate.TranslatorOptions
import com.google.mlkit.vision.common.InputImage
import com.google.mlkit.vision.text.TextRecognition
import com.google.mlkit.vision.text.latin.TextRecognizerOptions
import android.app.AlarmManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.BroadcastReceiver
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import android.widget.RemoteViews
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import org.json.JSONArray
import java.util.Calendar
import java.util.TimeZone

class MainActivity : FlutterActivity() {
    private var pendingReminder: MethodChannel.Result? = null
    private var pendingTool: MethodChannel.Result? = null
    private var requestedHour = 19
    private var requestedMinute = 0
    private var requestedUi = "ar"
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "wordmaster/native").setMethodCallHandler { call, result ->
            when (call.method) {
                "speech" -> {
                    if(pendingTool!=null){result.error("BUSY","Another tool is active",null);return@setMethodCallHandler}
                    try{
                        val intent=Intent(RecognizerIntent.ACTION_RECOGNIZE_SPEECH).apply{
                            putExtra(RecognizerIntent.EXTRA_LANGUAGE_MODEL,RecognizerIntent.LANGUAGE_MODEL_FREE_FORM)
                            putExtra(RecognizerIntent.EXTRA_LANGUAGE,call.argument<String>("lang")?:"en-US")
                            putExtra(RecognizerIntent.EXTRA_PREFER_OFFLINE,true)
                            putExtra(RecognizerIntent.EXTRA_MAX_RESULTS,1)
                        }
                        pendingTool=result
                        startActivityForResult(intent,312)
                    }catch(e:Exception){pendingTool=null;result.error("SPEECH","No compatible speech service on this device",null)}
                }
                "ocr" -> {
                    if(pendingTool!=null){result.error("BUSY","Another tool is active",null);return@setMethodCallHandler}
                    try{
                        pendingTool=result
                        startActivityForResult(Intent(Intent.ACTION_OPEN_DOCUMENT).apply{addCategory(Intent.CATEGORY_OPENABLE);type="image/*"},313)
                    }catch(e:Exception){pendingTool=null;result.error("OCR","Image picker unavailable",null)}
                }
                "translate" -> {
                    val text=call.argument<String>("text")?:""
                    val source=TranslateLanguage.fromLanguageTag(call.argument<String>("source")?:"")
                    val target=TranslateLanguage.fromLanguageTag(call.argument<String>("target")?:"")
                    if(source==null || target==null || text.isBlank() || text.length>2000){result.error("TRANSLATE","Invalid text or unsupported language",null);return@setMethodCallHandler}
                    if(source==target){result.success(text);return@setMethodCallHandler}
                    val translator=Translation.getClient(TranslatorOptions.Builder().setSourceLanguage(source).setTargetLanguage(target).build())
                    translator.downloadModelIfNeeded(DownloadConditions.Builder().requireWifi().build())
                        .addOnSuccessListener {
                            translator.translate(text).addOnSuccessListener{value->result.success(value)}
                                .addOnFailureListener{result.error("TRANSLATE","Translation failed",null)}
                                .addOnCompleteListener{translator.close()}
                        }.addOnFailureListener{translator.close();result.error("MODEL","Model download failed. Connect to Wi-Fi and retry.",null)}
                }
                "widgetUpdate" -> {
                    val p = NativeStore.prefs(this).edit()
                    p.putString("words", call.argument<String>("words") ?: "[]")
                    p.putInt("xp", call.argument<Int>("xp") ?: 0)
                    p.putInt("streak", call.argument<Int>("streak") ?: 0)
                    p.putInt("today", call.argument<Int>("today") ?: 0)
                    p.putInt("goal", call.argument<Int>("goal") ?: 10)
                    p.putString("ui", call.argument<String>("ui") ?: "ar")
                    p.apply()
                    WordWidget.updateAll(this)
                    result.success(null)
                }
                "reminderStatus" -> {
                    val p = NativeStore.prefs(this)
                    result.success(mapOf("enabled" to p.getBoolean("enabled",false), "hour" to p.getInt("hour",19),"minute" to p.getInt("minute",0)))
                }
                "scheduleReminder" -> {
                    val h = call.argument<Int>("hour") ?: 19
                    val m = call.argument<Int>("minute") ?: 0
                    val ui = call.argument<String>("ui") ?: "ar"
                    if(h !in 0..23 || m !in 0..59){result.success(false);return@setMethodCallHandler}
                    if(Build.VERSION.SDK_INT >= 33 && checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED) {
                        if(pendingReminder != null){result.success(false);return@setMethodCallHandler}
                        pendingReminder=result; requestedHour=h;requestedMinute=m;requestedUi=ui
                        requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS),311)
                    } else result.success(NativeStore.schedule(this,h,m,ui))
                }
                "cancelReminder" -> {NativeStore.cancel(this);result.success(null)}
                else -> result.notImplemented()
            }
        }
    }
    @Deprecated("Activity result API used for FlutterActivity compatibility")
    override fun onActivityResult(requestCode:Int,resultCode:Int,data:Intent?){
        super.onActivityResult(requestCode,resultCode,data)
        if(requestCode!=312 && requestCode!=313)return
        val callback=pendingTool?:return
        pendingTool=null
        if(resultCode!=Activity.RESULT_OK){callback.success(null);return}
        if(requestCode==312){callback.success(data?.getStringArrayListExtra(RecognizerIntent.EXTRA_RESULTS)?.firstOrNull());return}
        val uri=data?.data
        if(uri==null){callback.success(null);return}
        try{
            val image=InputImage.fromFilePath(this,uri)
            val recognizer=TextRecognition.getClient(TextRecognizerOptions.DEFAULT_OPTIONS)
            recognizer.process(image).addOnSuccessListener{value->callback.success(value.text)}
              .addOnFailureListener{callback.error("OCR","Unable to read image",null)}
              .addOnCompleteListener{recognizer.close()}
        }catch(e:Exception){callback.error("OCR","Unable to open image",null)}
    }
    override fun onRequestPermissionsResult(requestCode:Int, permissions:Array<out String>, grantResults:IntArray) {
        super.onRequestPermissionsResult(requestCode,permissions,grantResults)
        if(requestCode==311){
            val granted=grantResults.firstOrNull()==PackageManager.PERMISSION_GRANTED
            pendingReminder?.success(granted && NativeStore.schedule(this,requestedHour,requestedMinute,requestedUi))
            pendingReminder=null
        }
    }
}

object NativeStore {
    fun prefs(c:Context)=c.getSharedPreferences("wm_native",Context.MODE_PRIVATE)
    fun launch(c:Context):PendingIntent=PendingIntent.getActivity(c,11,Intent(c,MainActivity::class.java),PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
    private fun alarmIntent(c:Context):PendingIntent=PendingIntent.getBroadcast(c,31,Intent(c,PracticeReminder::class.java),PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
    fun schedule(c:Context,h:Int,m:Int,ui:String):Boolean {
        try {
            val manager=c.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            if(Build.VERSION.SDK_INT>=24 && !manager.areNotificationsEnabled())return false
            val target=Calendar.getInstance().apply {set(Calendar.HOUR_OF_DAY,h);set(Calendar.MINUTE,m);set(Calendar.SECOND,0);set(Calendar.MILLISECOND,0);if(timeInMillis<=System.currentTimeMillis())add(Calendar.DAY_OF_YEAR,1)}
            val alarms=c.getSystemService(Context.ALARM_SERVICE) as AlarmManager
            alarms.cancel(alarmIntent(c))
            alarms.setInexactRepeating(AlarmManager.RTC_WAKEUP,target.timeInMillis,AlarmManager.INTERVAL_DAY,alarmIntent(c))
            prefs(c).edit().putBoolean("enabled",true).putInt("hour",h).putInt("minute",m).putString("reminderUi",ui).apply()
            return true
        }catch(e:Exception){return false}
    }
    fun cancel(c:Context){
        (c.getSystemService(Context.ALARM_SERVICE) as AlarmManager).cancel(alarmIntent(c))
        prefs(c).edit().putBoolean("enabled",false).apply()
    }
}
class PracticeReminder:BroadcastReceiver(){
    override fun onReceive(c:Context,i:Intent){
        val p=NativeStore.prefs(c)
        if(!p.getBoolean("enabled",false))return
        if(i.action==Intent.ACTION_BOOT_COMPLETED || i.action==Intent.ACTION_TIMEZONE_CHANGED || i.action==Intent.ACTION_TIME_CHANGED){
            NativeStore.schedule(c,p.getInt("hour",19),p.getInt("minute",0),p.getString("reminderUi","ar")?:"ar")
            return
        }
        if(Build.VERSION.SDK_INT>=33 && c.checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS)!=PackageManager.PERMISSION_GRANTED)return
        val manager=c.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        if(Build.VERSION.SDK_INT>=26)manager.createNotificationChannel(NotificationChannel("practice","Daily practice",NotificationManager.IMPORTANCE_DEFAULT))
        val ar=p.getString("reminderUi","ar")=="ar"
        @Suppress("DEPRECATION")
        val b=if(Build.VERSION.SDK_INT>=26)Notification.Builder(c,"practice")else Notification.Builder(c)
        manager.notify(41,b.setSmallIcon(android.R.drawable.ic_dialog_info).setContentTitle("WordMaster").setContentText(if(ar)"حان وقت مراجعة كلماتك!" else "Time to practice your words!").setContentIntent(NativeStore.launch(c)).setAutoCancel(true).build())
    }
}
class WordWidget:AppWidgetProvider(){
    override fun onUpdate(c:Context,m:AppWidgetManager,ids:IntArray){for(id in ids)update(c,m,id)}
    companion object{
        fun updateAll(c:Context){
            val m=AppWidgetManager.getInstance(c)
            for(id in m.getAppWidgetIds(ComponentName(c,WordWidget::class.java)))update(c,m,id)
        }
        private fun update(c:Context,m:AppWidgetManager,id:Int){
            val p=NativeStore.prefs(c)
            val view=RemoteViews(c.packageName,R.layout.wordmaster_widget)
            val ar=p.getString("ui","ar")=="ar"
            var word="WordMaster";var translation=if(ar)"افتح التطبيق لاختيار اللغة" else "Open app to select language"
            try{
                val a=JSONArray(p.getString("words","[]"))
                if(a.length()>0){
                    val now=System.currentTimeMillis()
                    val days=(now+TimeZone.getDefault().getOffset(now))/86400000L-18262L
                    val index=((days%a.length()+a.length())%a.length()).toInt()
                    val item=a.getJSONObject(index)
                    word=item.getString("word");translation=item.getString("ar")
                }
            }catch(_:Exception){}
            view.setTextViewText(R.id.wm_title,if(ar)"كلمة اليوم" else "Word of the day")
            view.setTextViewText(R.id.wm_word,word)
            view.setTextViewText(R.id.wm_translation,translation)
            view.setTextViewText(R.id.wm_progress,"XP: "+p.getInt("xp",0)+"  •  "+p.getInt("streak",0)+(if(ar)" يوم" else " days"))
            view.setOnClickPendingIntent(R.id.wm_root,NativeStore.launch(c))
            m.updateAppWidget(id,view)
        }
    }
}
