import 'package:flutter/foundation.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'store.dart';

/// Lightweight ad blocker: blocks navigation to known ad hosts,
/// hides common ad elements with injected CSS, and blocks pop-ups.
class Adblock {
  static final total = ValueNotifier<int>(Store.adsHidden);

  static const _hosts = [
    'doubleclick.net', 'googlesyndication.com', 'googleadservices.com', 'adservice.google.com',
    'adnxs.com', 'taboola.com', 'outbrain.com', 'pubmatic.com', 'rubiconproject.com', 'criteo.com',
    'moatads.com', 'scorecardresearch.com', 'amazon-adsystem.com', 'adsrvr.org', 'popads.net',
    'propellerads.com', 'exoclick.com', 'adcolony.com', 'smartadserver.com',
  ];

  static void _add(int n) {
    total.value += n;
    Store.adsHidden = total.value;
  }

  static bool shouldBlock(String url) {
    if (!Store.adblock) return false;
    final h = Uri.tryParse(url)?.host.toLowerCase() ?? '';
    final hit = _hosts.any((d) => h == d || h.endsWith('.$d'));
    if (hit) _add(1);
    return hit;
  }

  static const _js = r'''
(function(){
  if(window.__machaAds){return 0}
  var sel=['ins.adsbygoogle','[id^="google_ads"]','[id*="div-gpt-ad"]','[class*="adsbygoogle"]','[aria-label="Advertisement"]','[data-ad-slot]','iframe[src*="doubleclick"]','iframe[src*="googlesyndication"]','iframe[src*="adservice"]','iframe[src*="taboola"]','iframe[src*="outbrain"]','.ad-banner','.ad-container','.advert','.sponsored-content'].join(',');
  var st=document.createElement('style');st.textContent=sel+'{display:none!important}';
  document.documentElement.appendChild(st);
  window.open=function(){return null};
  window.__machaAds=1;
  return document.querySelectorAll(sel).length;
})()''';

  static Future<void> inject(WebViewController? c) async {
    if (c == null || !Store.adblock) return;
    try {
      final r = await c.runJavaScriptReturningResult(_js);
      final n = int.tryParse('$r') ?? 0;
      if (n > 0) _add(n);
    } catch (_) {}
  }
}
