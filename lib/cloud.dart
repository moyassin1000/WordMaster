import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'progress.dart';
import 'optional_backend.dart';
import 'cloud_sync.dart';
class Cloud {
  static bool enabled=false;
  static Future<void> init() async {
    const url=String.fromEnvironment('SUPABASE_URL');
    const key=String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');
    if(url.isEmpty||key.isEmpty)return;
    try{await Supabase.initialize(url:url,publishableKey:key);enabled=true;}catch(_){enabled=false;}
  }
}
class AccountPage extends StatefulWidget {
  final ProgressStore store;
  const AccountPage({super.key,required this.store});
  @override State<AccountPage> createState()=>_AccountPageState();
}
class _AccountPageState extends State<AccountPage>{
  final email=TextEditingController(), password=TextEditingController();
  bool busy=false;String message='';
  SupabaseClient get client=>Supabase.instance.client;
  Future<void> run(Future<void> Function() job) async{
    if(busy)return;setState((){busy=true;message='';});
    try{await job();}catch(_){if(mounted)setState(()=>message='Operation failed. Check connection or account details.');}
    finally{if(mounted)setState(()=>busy=false);}
  }
  Future<bool> confirm(String text) async => (await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(content:Text(text),actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Cancel')),FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('Confirm'))])))??false;
  @override void dispose(){email.dispose();password.dispose();super.dispose();}
  @override Widget build(BuildContext context){
    if(!Cloud.enabled)return Scaffold(appBar:AppBar(title:const Text('Account / الحساب')),body:const Padding(padding:EdgeInsets.all(20),child:Text('Guest mode works offline. Cloud account is not configured in this build. / وضع الزائر يعمل دون إنترنت. لم يتم تفعيل الحساب السحابي.')));
    return StreamBuilder<AuthState>(stream:client.auth.onAuthStateChange,builder:(context,snapshot){
      final user=client.auth.currentUser;
      return Scaffold(appBar:AppBar(title:const Text('Account / الحساب')),body:ListView(padding:const EdgeInsets.all(20),children:[
        if(user==null)...[
          TextField(controller:email,keyboardType:TextInputType.emailAddress,decoration:const InputDecoration(labelText:'Email / البريد')),
          TextField(controller:password,obscureText:true,decoration:const InputDecoration(labelText:'Password / كلمة المرور')),
          FilledButton(onPressed:busy?null:()=>run(()async{await client.auth.signInWithPassword(email:email.text.trim(),password:password.text);}),child:const Text('Sign in')),
          OutlinedButton(onPressed:busy?null:()=>run(()async{await client.auth.signUp(email:email.text.trim(),password:password.text);if(mounted)setState(()=>message='Check your email to confirm registration.');}),child:const Text('Create account')),
          OutlinedButton(onPressed:busy?null:()=>run(()async{await client.auth.signInWithOAuth(OAuthProvider.google,redirectTo:'com.moyassin1000.wordmaster://login-callback');}),child:const Text('Google')),
          TextButton(onPressed:busy?null:()=>run(()async{await client.auth.resetPasswordForEmail(email.text.trim(),redirectTo:'com.moyassin1000.wordmaster://login-callback');if(mounted)setState(()=>message='Check your email for the recovery link.');}),child:const Text('Reset password')),
        ]else...[
          Text(user.email??'Account'),
          ValueListenableBuilder<String>(valueListenable:CloudSync.state,builder:(_,status,__)=>ListTile(title:const Text('Automatic cloud sync / المزامنة التلقائية'),subtitle:Text(status))),
          OutlinedButton(onPressed:busy?null:()=>run(()async{
            if(!await confirm('Enable automatic sync using THIS DEVICE as the starting copy? This replaces the current cloud backup.'))return;
            final ok=await CloudSync.enable(keepLocal:true);
            if(mounted)setState(()=>message=ok?'Automatic sync enabled':'Could not enable sync');
          }),child:const Text('Enable sync — keep device copy')),
          OutlinedButton(onPressed:busy?null:()=>run(()async{
            if(!await confirm('Enable automatic sync using the CLOUD backup? This replaces local progress.'))return;
            final ok=await CloudSync.enable(keepLocal:false);
            if(mounted)setState(()=>message=ok?'Automatic sync enabled':'Could not enable sync');
          }),child:const Text('Enable sync — keep cloud copy')),
          TextButton(onPressed:busy?null:()=>run(()async{await CloudSync.disable();}),child:const Text('Disable automatic sync')),
          const Text('Progress remains on this device in guest mode. Upload or restore manually; only restore after checking your backup.'),
          FilledButton(onPressed:busy?null:()=>run(()async{if(!await confirm('Replace cloud backup with local progress? This disables automatic sync.'))return;await CloudSync.disable();await client.from('wordmaster_progress').upsert({'user_id':user.id,'payload':widget.store.snapshot()});if(mounted)setState(()=>message='Backup saved');}),child:const Text('Back up progress')),
          OutlinedButton(onPressed:busy?null:()=>run(()async{if(!await confirm('Replace local progress with cloud backup? This disables automatic sync.'))return;await CloudSync.disable();final row=await client.from('wordmaster_progress').select('payload').eq('user_id',user.id).maybeSingle();if(row==null){if(mounted)setState(()=>message='No backup');return;}widget.store.restore(Map<String,dynamic>.from(row['payload'] as Map));await widget.store.save();if(mounted)setState(()=>message='Restored');}),child:const Text('Restore backup')),
          TextField(controller:password,obscureText:true,decoration:const InputDecoration(labelText:'New password')),
          OutlinedButton(onPressed:busy?null:()=>run(()async{await client.auth.updateUser(UserAttributes(password:password.text));if(mounted)setState(()=>message='Password updated');}),child:const Text('Change password')),
          TextButton(onPressed:busy?null:()=>run(()async{if(!await confirm('Delete cloud progress? This does not delete your authentication account.'))return;await CloudSync.disable();await client.from('wordmaster_progress').delete().eq('user_id',user.id);if(mounted)setState(()=>message='Cloud progress deleted');}),child:const Text('Delete cloud progress')),
          if(OptionalBackend.configured)TextButton(onPressed:busy?null:()=>run(()async{
            if(!await confirm('Permanently delete your cloud account and its cloud data? Local guest progress remains. Deleting your account does not cancel any Play subscription; cancel it through Google Play first.'))return;
            await CloudSync.disable();await OptionalBackend.request('/api/delete-account',auth:true,body:{'confirmation':'DELETE'});
            try{await client.auth.signOut();}catch(_){}
            if(mounted)setState(()=>message='Cloud account deleted. Local progress retained.');
          }),child:const Text('Delete cloud account permanently')),
          TextButton(onPressed:busy?null:()=>run(()async{await CloudSync.disable();await client.auth.signOut();}),child:const Text('Sign out')),
        ],
        if(busy)const LinearProgressIndicator(),
        Text(message),
      ]));
    });
  }
}
