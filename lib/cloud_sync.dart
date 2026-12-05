import 'dart:async';
import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'cloud.dart';
import 'progress.dart';

/// Explicit opt-in, revision-based synchronization. Never silently resolves a conflict.
class CloudSync {
  static final state=ValueNotifier<String>('Off');
  static ProgressStore? _store;
  static Timer? _debounce;
  static Timer? _periodic;
  static StreamSubscription<AuthState>? _auth;
  static bool _busy=false;
  static String? get owner=>Cloud.enabled?Supabase.instance.client.auth.currentUser?.id:null;
  static bool get enabled=>owner!=null&&_store?.prefs.getString('sync_owner')==owner;
  static SupabaseClient get client=>Supabase.instance.client;
  static Object? _canonical(Object? v){
    if(v is Map){
      final keys=v.keys.map((k)=>k.toString()).toList()..sort();
      return {for(final k in keys)k:_canonical(v[k])};
    }
    if(v is List){
      final l=v.map(_canonical).toList();
      if(l.every((x)=>x is String))l.sort((a,b)=>a.toString().compareTo(b.toString()));
      return l;
    }
    return v;
  }
  static String digest(Map<String,dynamic> v)=>sha256.convert(utf8.encode(jsonEncode(_canonical(v)))).toString();
  static void attach(ProgressStore s){
    _store=s;
    if(!Cloud.enabled)return;
    s.afterSave=changed;
    _auth??=client.auth.onAuthStateChange.listen((_){
      if(!enabled){state.value='Off';_debounce?.cancel();}
      else{unawaited(sync());}
    });
    _periodic??=Timer.periodic(const Duration(seconds:60),(_){if(enabled)unawaited(sync());});
    if(enabled)unawaited(sync());
  }
  static void changed(){
    if(!enabled||_busy)return;
    _debounce?.cancel();_debounce=Timer(const Duration(seconds:2),(){unawaited(sync());});
  }
  static Future<void> disable()async{
    _debounce?.cancel();final p=_store?.prefs;
    if(p!=null){await p.remove('sync_owner');await p.remove('sync_rev');await p.remove('sync_hash');}
    state.value='Off';
  }
  static Future<Map<String,dynamic>?> row(String user)=>client.from('wordmaster_progress').select('payload,revision').eq('user_id',user).maybeSingle();
  static Future<int> write(String user,int expected,Map<String,dynamic> payload)async{
    if(owner!=user)throw StateError('Account changed');
    if(expected<0){
      final result=await client.from('wordmaster_progress').insert({'user_id':user,'payload':payload}).select('revision').single();
      return (result['revision'] as num).toInt();
    }
    final result=await client.from('wordmaster_progress').update({'payload':payload}).eq('user_id',user).eq('revision',expected).select('revision').maybeSingle();
    if(result==null)throw StateError('Remote conflict');
    return (result['revision'] as num).toInt();
  }
  static Future<void> mark(String user,int rev,String hash)async{
    if(owner!=user)return;
    final p=_store!.prefs;
    await p.setInt('sync_rev',rev);await p.setString('sync_hash',hash);await p.setString('sync_owner',user);
  }
  static Future<void> applyRemote(Map<String,dynamic> data)async{
    final s=_store!,before=s.snapshot();
    try{s.restore(data);await s.save();}
    catch(_){s.restore(before);await s.save();rethrow;}
  }
  /// Caller must show explicit confirmation explaining which copy is retained.
  static Future<bool> enable({required bool keepLocal})async{
    final user=owner,s=_store;
    if(user==null||s==null||_busy)return false;
    _busy=true;
    try{
      final before=digest(s.snapshot()), remote=await row(user);
      if(owner!=user||before!=digest(s.snapshot()))throw StateError('Local state changed');
      final rev=(remote?['revision'] as num?)?.toInt()??-1;
      if(keepLocal){
        final payload=s.snapshot();
        final next=await write(user,rev,payload);
        if(owner!=user)throw StateError('Account changed');
        await mark(user,next,digest(payload));
      }else{
        if(remote==null)throw StateError('No cloud backup');
        final payload=Map<String,dynamic>.from(remote['payload'] as Map);
        await applyRemote(payload);
        if(owner!=user)throw StateError('Account changed');
        await mark(user,rev,digest(s.snapshot()));
      }
      state.value='Synced';return true;
    }catch(_){await disable();state.value='Could not enable; check setup or conflict';return false;}
    finally{_busy=false;if(enabled)changed();}
  }
  static Future<void> sync()async{
    final user=owner,s=_store;
    if(!enabled||user==null||s==null||_busy)return;
    final last=s.prefs.getString('sync_hash'),expected=s.prefs.getInt('sync_rev');
    if(last==null||expected==null){await disable();return;}
    _busy=true;state.value='Syncing';
    try{
      final local=s.snapshot(),localHash=digest(local);
      final remote=await row(user);
      if(!enabled||owner!=user)return;
      final rev=(remote?['revision'] as num?)?.toInt()??-1;
      final localChanged=localHash!=last,remoteChanged=rev!=expected;
      if(localChanged&&remoteChanged){
        await disable();state.value='Conflict: choose local or cloud copy again';return;
      }
      if(remoteChanged){
        if(remote==null||digest(s.snapshot())!=localHash){
          await disable();state.value='Conflict: cloud copy changed or removed';return;
        }
        await applyRemote(Map<String,dynamic>.from(remote['payload'] as Map));
        if(enabled&&owner==user)await mark(user,rev,digest(s.snapshot()));
      }else if(localChanged){
        final next=await write(user,expected,local);
        if(enabled&&owner==user)await mark(user,next,localHash);
      }
      if(enabled&&owner==user)state.value='Synced';
    }on StateError{
      await disable();state.value='Conflict: choose a copy again';
    }catch(_){
      if(enabled&&owner==user)state.value='Offline or unavailable; local copy kept';
    }finally{_busy=false;}
  }
}
