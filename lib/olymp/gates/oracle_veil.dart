import 'dart:async';
import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';

import '../core/aether_probe.dart';
import '../core/archives_keeper.dart';
import '../core/herald_relay.dart';
import '../core/mortal_http_envoy.dart';
import 'aether_broken_gate.dart';

// ============================================================
// ORACLE VEIL - full-screen WebView shell (gray realm UI)
// ============================================================
// Holds the WebView that paints the remote URL. Wires up the
// full set of Android fixes: immersive system UI, status-bar
// padding only in portrait, third-party cookies, file picker,
// media autoplay, safe-area CSS kill, and the keyboard scroll-
// into-view shim.
// ============================================================

/// Prewarm hook called from the gateway before navigating to the
/// veil. Currently a no-op - exposed so the deferred import can
/// schedule the constructor.
Future<void> awakenVeilEngine() async {}

class OracleVeil extends StatefulWidget {
  final String startUrl;
  final ArchivesKeeper keeper;
  final HeraldRelay relay;
  final AetherProbe probe;

  const OracleVeil({
    super.key,
    required this.startUrl,
    required this.keeper,
    required this.relay,
    required this.probe,
  });

  @override
  State<OracleVeil> createState() => _OracleVeilState();
}

class _OracleVeilState extends State<OracleVeil>
    with WidgetsBindingObserver {
  late final WebViewController _wv;
  bool _pageLoading = true;
  StreamSubscription<List<ConnectivityResult>>? _aetherSub;
  bool _brokenShown = false;

  String? _lastMainUrl;
  int _redirectRetries = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    SystemChrome.setPreferredOrientations(const [
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
    _enterImmersive();

    _wv = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setUserAgent(mortalEnvoy.userAgent)
      ..setBackgroundColor(Colors.black)
      ..enableZoom(false)
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageStarted: (_) {
            if (mounted) setState(() => _pageLoading = true);
          },
          onPageFinished: (_) {
            if (mounted) setState(() => _pageLoading = false);
            _redirectRetries = 0;
            _injectSafeAreaKill();
            _injectKeyboardShim();
          },
          onWebResourceError: (err) {
            if (err.isForMainFrame != true) return;
            final desc = err.description.toLowerCase();
            final tooManyRedirects =
                desc.contains('too_many_redirects') ||
                    desc.contains('too many redirects') ||
                    err.errorCode == -1007 ||
                    err.errorCode == -9;
            if (tooManyRedirects &&
                _lastMainUrl != null &&
                _redirectRetries < 3) {
              _redirectRetries++;
              _wv.loadRequest(Uri.parse(_lastMainUrl!));
              return;
            }
            _maybeShowBroken();
          },
          onHttpError: (_) {},
          onNavigationRequest: (request) {
            final uri = Uri.tryParse(request.url);
            if (uri == null) return NavigationDecision.prevent;
            final scheme = uri.scheme;
            if (scheme == 'http' ||
                scheme == 'https' ||
                scheme == 'about' ||
                scheme == 'data' ||
                scheme == 'blob') {
              if (request.isMainFrame) _lastMainUrl = request.url;
              return NavigationDecision.navigate;
            }
            _openExternal(uri);
            return NavigationDecision.prevent;
          },
        ),
      );

    _configureAndroid();
    _wv.loadRequest(Uri.parse(widget.startUrl));

    widget.relay.onCarriedUrl = (url) {
      if (mounted) _wv.loadRequest(Uri.parse(url));
    };

    _aetherSub = widget.probe.aetherStream.listen((results) {
      if (results.every((r) => r == ConnectivityResult.none)) {
        _maybeShowBroken();
      }
    });
  }

  void _enterImmersive() {
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _enterImmersive();
  }

  Future<void> _maybeShowBroken() async {
    if (_brokenShown) return;
    final hasAny = await widget.probe.hasAnyLink();
    if (hasAny) return;
    if (!mounted) return;
    _brokenShown = true;

    final cur = await _wv.currentUrl() ?? widget.startUrl;
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => AetherBrokenGate(
          retryBuilder: (_) => OracleVeil(
            startUrl: cur,
            keeper: widget.keeper,
            relay: widget.relay,
            probe: widget.probe,
          ),
        ),
      ),
    );
  }

  void _configureAndroid() {
    if (!Platform.isAndroid) return;
    if (_wv.platform is! AndroidWebViewController) return;
    final ctrl = _wv.platform as AndroidWebViewController;
    ctrl.setMediaPlaybackRequiresUserGesture(false);
    ctrl.setOnShowFileSelector(_chooseFiles);

    final cookies = AndroidWebViewCookieManager(
      AndroidWebViewCookieManagerCreationParams
          .fromPlatformWebViewCookieManagerCreationParams(
        const PlatformWebViewCookieManagerCreationParams(),
      ),
    );
    cookies.setAcceptThirdPartyCookies(ctrl, true);
  }

  Future<List<String>> _chooseFiles(FileSelectorParams params) async {
    try {
      final result = await FilePicker.platform.pickFiles(
        allowMultiple: params.mode == FileSelectorMode.openMultiple,
        type: FileType.any,
      );
      if (result == null) return const [];
      return result.files
          .where((f) => f.path != null)
          .map((f) => Uri.file(f.path!).toString())
          .toList(growable: false);
    } catch (_) {
      return const [];
    }
  }

  void _injectKeyboardShim() {
    _wv.runJavaScript('''
(function() {
  if (window.__olympKbApplied) return;
  window.__olympKbApplied = true;

  function isField(n) {
    return n && (n.tagName === 'INPUT' || n.tagName === 'TEXTAREA' || n.isContentEditable);
  }
  function pullUp() {
    var n = document.activeElement;
    if (!isField(n)) return;
    var v = window.visualViewport;
    if (v) {
      var r = n.getBoundingClientRect();
      var floor = v.offsetTop + v.height;
      if (r.bottom > floor - 18 || r.top < v.offsetTop) {
        n.scrollIntoView({ behavior: 'auto', block: 'nearest' });
      }
    } else {
      n.scrollIntoView({ behavior: 'auto', block: 'nearest' });
    }
  }
  document.addEventListener('focusin', function(e) {
    if (isField(e.target)) setTimeout(pullUp, 350);
  });
  if (window.visualViewport) {
    var lastH = window.visualViewport.height;
    window.visualViewport.addEventListener('resize', function() {
      var h = window.visualViewport.height;
      if (h < lastH) setTimeout(pullUp, 120);
      lastH = h;
    });
  }
})();
''');
  }

  void _injectSafeAreaKill() {
    _wv.runJavaScript(r'''
(function() {
  if (window.__olympSafeAreaRunning) return;
  window.__olympSafeAreaRunning = true;

  var TAG = '__olympSafeAreaStyle';
  var STYLE =
    ':root{' +
      '--safe-area-inset-top:0px!important;' +
      '--safe-area-inset-right:0px!important;' +
      '--safe-area-inset-bottom:0px!important;' +
      '--safe-area-inset-left:0px!important;' +
      '--sat:0px!important;--sar:0px!important;' +
      '--sab:0px!important;--sal:0px!important;' +
    '}' +
    'html,body,#__nuxt,#__layout,#app,#root,.gameview-mobile-header{' +
      'padding-top:0!important;padding-left:0!important;' +
      'padding-right:0!important;margin-top:0!important;' +
    '}';

  function kbOpen() {
    if (!window.visualViewport) return false;
    return window.visualViewport.height < window.innerHeight * 0.75;
  }

  function pump() {
    if (kbOpen()) return;
    var head = document.head || document.documentElement;
    if (!head) return;
    var meta = document.querySelector('meta[name="viewport"]');
    if (meta && !/viewport-fit\s*=\s*contain/i.test(meta.getAttribute('content') || '')) {
      var c = (meta.getAttribute('content') || '')
        .replace(/,?\s*viewport-fit\s*=\s*\w+/ig, '').trim();
      meta.setAttribute('content', c + (c ? ', ' : '') + 'viewport-fit=contain');
    }
    var node = document.getElementById(TAG);
    if (!node) {
      node = document.createElement('style');
      node.id = TAG;
      head.appendChild(node);
    }
    if (node.textContent !== STYLE) node.textContent = STYLE;
    if (head.lastElementChild !== node) head.appendChild(node);
  }

  pump();
  ['pushState','replaceState'].forEach(function(name) {
    var src = history[name];
    history[name] = function() {
      var r = src.apply(this, arguments);
      setTimeout(pump, 80);
      setTimeout(pump, 400);
      return r;
    };
  });
  window.addEventListener('popstate', function() { setTimeout(pump, 80); });
  setInterval(pump, 2500);
})();
''');
  }

  Future<void> _openExternal(Uri uri) async {
    try {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {}
  }

  Future<void> _onBack() async {
    if (!mounted) return;
    try {
      final canGoBack = await _wv.canGoBack();
      if (kDebugMode) {
        debugPrint('[Veil] back gesture | canGoBack=$canGoBack');
      }
      if (!mounted) return;
      if (canGoBack) {
        await _wv.goBack();
      }
      // Else: stay put. Never exit the app from gray realm.
    } catch (e) {
      if (kDebugMode) debugPrint('[Veil] back error: $e');
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _aetherSub?.cancel();
    widget.relay.onCarriedUrl = null;
    SystemChrome.setEnabledSystemUIMode(
      SystemUiMode.manual,
      overlays: SystemUiOverlay.values,
    );
    SystemChrome.setPreferredOrientations(const [
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final isLandscape = mq.orientation == Orientation.landscape;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (!didPop) await _onBack();
      },
      child: Scaffold(
        backgroundColor: Colors.black,
        resizeToAvoidBottomInset: false,
        body: Stack(
          fit: StackFit.expand,
          children: [
            Padding(
              padding: EdgeInsets.only(
                top: isLandscape ? 0 : mq.viewPadding.top,
                left: isLandscape ? mq.viewPadding.left : 0,
                right: isLandscape ? mq.viewPadding.right : 0,
              ),
              child: WebViewWidget(controller: _wv),
            ),
            if (_pageLoading)
              Container(
                color: Colors.black.withValues(alpha: 0.55),
                child: const Center(
                  child: CircularProgressIndicator(
                    valueColor:
                        AlwaysStoppedAnimation<Color>(Color(0xFFFFCC44)),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
