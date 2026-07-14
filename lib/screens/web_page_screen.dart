import 'dart:async';

import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

/// Shows a web page (Privacy Policy / Support) inside a WebView.
///
/// The remote URL is loaded first. If there is no internet connection or the
/// page fails to load, a bundled offline copy (black text on a white
/// background) is shown instead, so the content is ALWAYS available.
class WebPageScreen extends StatefulWidget {
  const WebPageScreen({
    super.key,
    required this.title,
    required this.url,
    required this.fallbackAsset,
  });

  final String title;
  final String url;
  final String fallbackAsset;

  @override
  State<WebPageScreen> createState() => _WebPageScreenState();
}

class _WebPageScreenState extends State<WebPageScreen> {
  late final WebViewController _controller;

  bool _loading = true;
  bool _remoteLoaded = false;
  bool _usedFallback = false;
  Timer? _timeoutTimer;

  @override
  void initState() {
    super.initState();

    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(Colors.white)
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageStarted: (_) {
            if (mounted) setState(() => _loading = true);
          },
          onPageFinished: (String url) {
            _timeoutTimer?.cancel();
            if (!_usedFallback) _remoteLoaded = true;
            if (mounted) setState(() => _loading = false);
          },
          onWebResourceError: (WebResourceError error) {
            // Only react to failures of the main document, not sub-resources.
            final bool isMainFrame = error.isForMainFrame ?? true;
            if (isMainFrame && !_remoteLoaded) {
              _loadFallback();
            }
          },
        ),
      );

    _loadRemote();
  }

  void _loadRemote() {
    _controller.loadRequest(Uri.parse(widget.url));
    // Safety net: if the network stalls, fall back to the offline copy so the
    // user is never stuck on a blank page.
    _timeoutTimer?.cancel();
    _timeoutTimer = Timer(const Duration(seconds: 6), () {
      if (!_remoteLoaded && !_usedFallback) {
        _loadFallback();
      }
    });
  }

  void _loadFallback() {
    if (_usedFallback) return;
    _usedFallback = true;
    _timeoutTimer?.cancel();
    _controller.loadFlutterAsset(widget.fallbackAsset);
  }

  @override
  void dispose() {
    _timeoutTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Text(widget.title),
        backgroundColor: const Color(0xFF43A047),
        foregroundColor: Colors.white,
      ),
      body: Stack(
        children: <Widget>[
          WebViewWidget(controller: _controller),
          if (_loading)
            const Center(
              child: CircularProgressIndicator(
                color: Color(0xFF43A047),
              ),
            ),
        ],
      ),
    );
  }
}
