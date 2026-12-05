import 'dart:async';
import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'cloud.dart';
import 'optional_backend.dart';

class BillingService {
  static const compileEnabled=bool.fromEnvironment('WORDMASTER_ENABLE_BILLING',defaultValue:false);
  static const ids={'wordmaster_premium_monthly','wordmaster_premium_yearly','wordmaster_remove_ads'};
  static final active=ValueNotifier<bool>(false);
  static final status=ValueNotifier<String>('');
  static StreamSubscription<List<PurchaseDetails>>? _purchases;
  static StreamSubscription<AuthState>? _auth;
  static bool get configured=>compileEnabled&&Cloud.enabled&&OptionalBackend.configured;
  static String? get owner=>Cloud.enabled?Supabase.instance.client.auth.currentUser?.id:null;
  static bool get noAds=>active.value;
  static Future<void> init()async{
    if(!configured)return;
    _purchases??=InAppPurchase.instance.purchaseStream.listen((events){unawaited(_handle(events));},onError:(_){status.value='Purchase update unavailable';});
    _auth??=Supabase.instance.client.auth.onAuthStateChange.listen((_){active.value=false;unawaited(refresh());});
    await refresh();
  }
  static Future<void> refresh()async{
    final user=owner;if(!configured||user==null){active.value=false;return;}
    try{
      final result=await OptionalBackend.request('/api/billing/status',auth:true,body:{});
      if(owner==user)active.value=result['active']==true;
    }catch(_){if(owner==user)active.value=false;}
  }
  static Future<void> _handle(List<PurchaseDetails> events)async{
    for(final purchase in events){
      if(purchase.status==PurchaseStatus.pending){status.value='Purchase pending';continue;}
      if(purchase.status==PurchaseStatus.error||purchase.status==PurchaseStatus.canceled){status.value='Purchase not completed';continue;}
      if(purchase.status!=PurchaseStatus.purchased&&purchase.status!=PurchaseStatus.restored)continue;
      final user=owner;if(user==null||!ids.contains(purchase.productID)){status.value='Sign in to verify purchase';continue;}
      try{
        final result=await OptionalBackend.request('/api/billing/verify',auth:true,body:{'product':purchase.productID,'token':purchase.verificationData.serverVerificationData});
        if(owner!=user)continue;
        if(result['active']!=true){status.value='Purchase not verified';continue;}
        active.value=true;
        if(purchase.pendingCompletePurchase)await InAppPurchase.instance.completePurchase(purchase);
        status.value='Purchase verified';
      }catch(_){status.value='Verification unavailable. Retry restore when online.';}
    }
  }
  static Future<void> buy(ProductDetails p)async{
    final user=owner;if(!configured||user==null||!ids.contains(p.id))throw StateError('Billing not enabled');
    final hash=sha256.convert(utf8.encode(user)).toString();
    final param=PurchaseParam(productDetails:p,applicationUserName:hash);
    await InAppPurchase.instance.buyNonConsumable(purchaseParam:param);
  }
}

class PremiumPage extends StatefulWidget {
  const PremiumPage({super.key});
  @override State<PremiumPage> createState()=>_PremiumPageState();
}
class _PremiumPageState extends State<PremiumPage>{
  List<ProductDetails> products=[];String message='';bool busy=false;
  Future<void> load()async{
    if(!BillingService.configured||BillingService.owner==null||busy)return;
    setState(()=>busy=true);
    try{
      final health=await OptionalBackend.request('/health');
      if(health['billing']!=true)throw StateError('Billing server is disabled');
      if(!await InAppPurchase.instance.isAvailable())throw StateError('Google Play unavailable');
      final result=await InAppPurchase.instance.queryProductDetails(BillingService.ids);
      if(mounted)setState((){products=result.productDetails;message=result.error?.message??(products.isEmpty?'No test products available':'');});
      await BillingService.refresh();
    }catch(e){if(mounted)setState(()=>message=e is StateError?e.message.toString():'Store unavailable');}
    finally{if(mounted)setState(()=>busy=false);}
  }
  @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:const Text('WordMaster Premium')),body:ListView(padding:const EdgeInsets.all(20),children:[
    const Text('Premium / إزالة الإعلانات',style:TextStyle(fontSize:24,fontWeight:FontWeight.bold)),
    const Text('Paid products are disabled in the default development build. No real prices or purchase buttons are shown without a configured store and verification server.'),
    ValueListenableBuilder<bool>(valueListenable:BillingService.active,builder:(_,active,__)=>Text(active?'Verified ad-free entitlement':'No verified entitlement')),
    if(BillingService.configured&&BillingService.owner!=null)...[
      OutlinedButton(onPressed:busy?null:load,child:const Text('Load available test products')),
      for(final p in products)Card(child:ListTile(title:Text(p.title),subtitle:Text(p.description),trailing:FilledButton(onPressed:busy?null:()async{try{await BillingService.buy(p);}catch(_){if(mounted)setState(()=>message='Unable to start purchase');}},child:Text(p.price)))),
      OutlinedButton(onPressed:busy?null:()async{try{final health=await OptionalBackend.request('/health');if(health['billing']!=true)throw StateError('Disabled');await InAppPurchase.instance.restorePurchases();}catch(_){if(mounted)setState(()=>message='Restore unavailable');}},child:const Text('Restore purchases')),
    ],
    if(busy)const LinearProgressIndicator(),
    Text(message),
    ValueListenableBuilder<String>(valueListenable:BillingService.status,builder:(_,text,__)=>Text(text)),
  ]));
}
