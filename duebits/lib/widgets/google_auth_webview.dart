import 'package:flutter/material.dart';
import 'package:webview_windows/webview_windows.dart';
import '../theme/duebits_theme.dart';

/// A WebView-based Google OAuth2 login dialog.
/// It monitors the URL for a redirect containing an 'access_token' or 'code'.
class GoogleAuthWebView extends StatefulWidget {
  final String clientId;
  final String redirectUri;
  final String scope;

  const GoogleAuthWebView({
    super.key,
    required this.clientId,
    required this.redirectUri,
    required this.scope,
  });

  @override
  State<GoogleAuthWebView> createState() => _GoogleAuthWebViewState();
}

class _GoogleAuthWebViewState extends State<GoogleAuthWebView> {
  final _controller = WebviewController();
  bool _ready = false;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _initWebview();
  }

  Future<void> _initWebview() async {
    try {
      await _controller.initialize();
      await _controller.setBackgroundColor(DuebitsColors.bgSurface);
      await _controller.setPopupWindowPolicy(WebviewPopupWindowPolicy.deny);

      // Listen to URL changes to detect the successful login redirect
      _controller.url.listen((url) {
        if (url.contains('access_token=')) {
          // Google's implicit flow returns the token in the fragment (#access_token=...)
          // We replace # with ? to parse it easily with Uri
          final fragmentPart = url.split('#').last;
          final params = Uri.splitQueryString(fragmentPart);
          final token = params['access_token'];
          
          if (token != null && mounted) {
            Navigator.of(context).pop(token);
          }
        } else if (url.startsWith(widget.redirectUri)) {
          // Code flow fallback
          final uri = Uri.parse(url);
          final code = uri.queryParameters['code'];
          if (code != null && mounted) {
            Navigator.of(context).pop(code);
          }
        }
      });

      // Construct the Google OAuth2 URL
      final authUrl = 'https://accounts.google.com/o/oauth2/v2/auth'
          '?client_id=${widget.clientId}'
          '&redirect_uri=${Uri.encodeComponent(widget.redirectUri)}'
          '&response_type=token'
          '&scope=${Uri.encodeComponent(widget.scope)}'
          '&prompt=select_account'; // Allow user to switch accounts

      await _controller.loadUrl(authUrl);
      if (mounted) setState(() => _ready = true);
    } catch (e) {
      debugPrint('WebView Auth Error: $e');
      if (mounted) setState(() => _failed = true);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: DuebitsColors.bgSurface,
      appBar: AppBar(
        backgroundColor: DuebitsColors.bgCard,
        elevation: 0,
        title: Text(
          'Google Account Login',
          style: TextStyle(color: DuebitsColors.textPrimary, fontSize: 16),
        ),
        leading: IconButton(
          icon: Icon(Icons.close_rounded, color: DuebitsColors.textMuted),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_failed) {
      return Center(
        child: Text(
          'Failed to load login page.\nPlease check your connection.',
          style: TextStyle(color: DuebitsColors.rose),
        ),
      );
    }

    if (!_ready) {
      return const Center(
        child: CircularProgressIndicator(color: Color(0xFFFF0000)),
      );
    }

    return Webview(_controller);
  }
}
