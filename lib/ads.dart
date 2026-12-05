import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'billing.dart';
class TestAds {
  static bool ready=false;
  static Future<bool> init() async {
    if(BillingService.noAds)return false;
    if(ready)return true;
    final c=Completer<bool>();
    void finish(bool v){if(!c.isCompleted)c.complete(v);}
    ConsentInformation.instance.requestConsentInfoUpdate(ConsentRequestParameters(),() {
      ConsentForm.loadAndShowConsentFormIfRequired((error) async {
        try{if(await ConsentInformation.instance.canRequestAds()){await MobileAds.instance.initialize();ready=true;finish(true);}else{finish(false);}}catch(_){finish(false);}
      });
    },(error){finish(false);});
    return c.future.timeout(const Duration(seconds:20),onTimeout:()=>false);
  }
  static Future<bool> reward() async {
    if(!ready||BillingService.noAds)return false;
    final c=Completer<bool>();bool earned=false;
    void finish(bool v){if(!c.isCompleted)c.complete(v);}
    await RewardedAd.load(adUnitId:'ca-app-pub-3940256099942544/5224354917',request:const AdRequest(),rewardedAdLoadCallback:RewardedAdLoadCallback(onAdLoaded:(ad){
      ad.fullScreenContentCallback=FullScreenContentCallback(onAdDismissedFullScreenContent:(a){a.dispose();finish(earned);},onAdFailedToShowFullScreenContent:(a,e){a.dispose();finish(false);});
      ad.show(onUserEarnedReward:(_,__) {earned=true;});
    },onAdFailedToLoad:(_){finish(false);}));
    return c.future;
  }
  static DateTime? lastFullScreen;
  static bool showing=false;
  static Future<void> interstitial(bool Function() allowed) async {
    if(!ready||BillingService.noAds||showing||(lastFullScreen!=null&&DateTime.now().difference(lastFullScreen!)<const Duration(minutes:5)))return;
    showing=true;
    try{
      await InterstitialAd.load(adUnitId:'ca-app-pub-3940256099942544/1033173712',request:const AdRequest(),adLoadCallback:InterstitialAdLoadCallback(onAdLoaded:(ad){
        if(BillingService.noAds||!allowed()){ad.dispose();showing=false;return;}
        lastFullScreen=DateTime.now();
        ad.fullScreenContentCallback=FullScreenContentCallback(onAdDismissedFullScreenContent:(a){a.dispose();showing=false;},onAdFailedToShowFullScreenContent:(a,e){a.dispose();showing=false;});
        ad.show();
      },onAdFailedToLoad:(_){showing=false;}));
    }catch(_){showing=false;}
  }
  static void privacy(){ConsentForm.showPrivacyOptionsForm((_){});}
}
class TestBanner extends StatefulWidget {
  const TestBanner({super.key});
  @override State<TestBanner> createState()=>_TestBannerState();
}
class _TestBannerState extends State<TestBanner>{
  BannerAd? ad;bool loaded=false;
  @override void initState(){super.initState();if(!TestAds.ready||BillingService.noAds)return;ad=BannerAd(adUnitId:'ca-app-pub-3940256099942544/6300978111',size:AdSize.banner,request:const AdRequest(),listener:BannerAdListener(onAdLoaded:(_){if(mounted)setState(()=>loaded=true);},onAdFailedToLoad:(a,e){if(mounted)setState(()=>loaded=false);}));ad!.load();}
  @override void dispose(){ad?.dispose();super.dispose();}
  @override Widget build(BuildContext context)=>loaded&&ad!=null?SafeArea(top:false,child:Center(child:SizedBox(width:ad!.size.width.toDouble(),height:ad!.size.height.toDouble(),child:AdWidget(ad:ad!)))):const SizedBox.shrink();
}

class TestNative extends StatefulWidget{
  const TestNative({super.key});
  @override State<TestNative> createState()=>_TestNativeState();
}
class _TestNativeState extends State<TestNative>{
  NativeAd? ad;bool loaded=false;
  @override void initState(){
    super.initState();
    if(!TestAds.ready||BillingService.noAds)return;
    ad=NativeAd(adUnitId:'ca-app-pub-3940256099942544/2247696110',request:const AdRequest(),
      listener:NativeAdListener(onAdLoaded:(_){if(mounted)setState(()=>loaded=true);},onAdFailedToLoad:(a,e){if(mounted)setState(()=>loaded=false);}),
      nativeTemplateStyle:NativeTemplateStyle(templateType:TemplateType.small));
    ad!.load();
  }
  @override void dispose(){ad?.dispose();super.dispose();}
  @override Widget build(BuildContext context)=>loaded&&ad!=null?Card(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
    const Padding(padding:EdgeInsets.all(8),child:Text('Ad • TEST / إعلان تجريبي')),
    SizedBox(height:120,child:AdWidget(ad:ad!)),
  ])):const SizedBox.shrink();
}
