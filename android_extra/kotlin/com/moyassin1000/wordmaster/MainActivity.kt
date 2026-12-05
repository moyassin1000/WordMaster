package com.moyassin1000.wordmaster

import android.Manifest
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
    private var requestedHour = 19
    private var requestedMinute = 0
    private var requestedUi = "ar"
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "wordmaster/native").setMethodCallHandler { call, result ->
            when (call.method) {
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
