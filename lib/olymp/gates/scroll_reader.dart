import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

/// Small WebView used by the mortal realm to surface legal pages
/// (privacy policy, support) without dragging the user into the
/// gray oracle veil.
class ScrollReader extends StatefulWidget {
  final String title;
  final String url;

  const ScrollReader({super.key, required this.title, required this.url});

  @override
  State<ScrollReader> createState() => _ScrollReaderState();
}

class _ScrollReaderState extends State<ScrollReader> {
  late final WebViewController _wv;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _wv = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(const Color(0xFF0B1A3A))
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageStarted: (_) {
            if (mounted) setState(() => _loading = true);
          },
          onPageFinished: (_) {
            if (mounted) setState(() => _loading = false);
          },
        ),
      )
      ..loadRequest(Uri.parse(widget.url));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0B1A3A),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0B1A3A),
        foregroundColor: Colors.white,
        elevation: 0,
        title: Text(widget.title),
      ),
      body: Stack(
        children: [
          WebViewWidget(controller: _wv),
          if (_loading)
            const Center(
              child: CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(Color(0xFFFFCC44)),
              ),
            ),
        ],
      ),
    );
  }
}
