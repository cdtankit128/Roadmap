import 'dart:async';
import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:otp/otp.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/intro_audio_service.dart';
import '../services/trackpad_receiver_service.dart';

// ══════════════════════════════════════════════════════════════════
//  DUEBITS Lock Screen — Ethos Minimalist Redesign (V5)
//  ══════════════════════════════════════════════════════════════════

class _EthosPalette {
  static const background = Color(0xFF080808);
  static const textMain = Color(0xFFFFFFFF);
  static const textDim = Color(0x38FFFFFF); // 0.22 opacity
  static const textMuted = Color(0x26FFFFFF); // 0.15 opacity
  static const border = Color(0x12FFFFFF); // 0.07 opacity
  static const glass = Color(0x05FFFFFF); // 0.02 opacity
  static const error = Color(0x80FF6464);
}

// SharedPreferences keys
const _twoFaEnabledPref = 'duebits-2fa-enabled';
const _twoFaSecretPref = 'duebits-2fa-secret';
const _phoneUnlockEnabledPref = 'duebits-phone-unlock-enabled';
const _phoneServerUrlPref = 'duebits-phone-server-url';
const _phoneDeviceIdPref = 'duebits-phone-device-id';
const _phoneSharedSecretPref = 'duebits-phone-shared-secret';

class LockScreen extends StatefulWidget {
  final Widget child;
  const LockScreen({super.key, required this.child});

  @override
  State<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends State<LockScreen> with TickerProviderStateMixin {
  bool _loading = true;
  bool _unlocked = false;
  bool _showingQuotePage = false;

  // TOTP state
  bool _totpEnabled = false;
  String _totpSecret = '';

  // Phone unlock state
  bool _phoneEnabled = false;
  String _serverUrl = '';
  String _deviceId = '';
  String _sharedSecret = '';
  String? _requestId;
  Timer? _pollTimer;
  Timer? _remoteCommandTimer;
  Timer? _settingsCheckTimer;
  String _phoneStatus = 'Waiting for phone approval';

  // Persistent HTTP client
  final http.Client _client = http.Client();

  // TOTP UI state
  final List<TextEditingController> _controllers =
      List.generate(6, (_) => TextEditingController());
  final List<FocusNode> _focusNodes = List.generate(6, (_) => FocusNode());
  String? _error;
  bool _verifying = false;
  int _remainingSeconds = 30;
  Timer? _countdownTimer;

  // Animation Controllers
  late AnimationController _breatheController;
  late AnimationController _entranceController;
  late AnimationController _lockFadeOutController;
  late AnimationController _quotePageController;

  @override
  void initState() {
    super.initState();
    
    _breatheController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 6),
    )..repeat(reverse: true);

    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );

    _lockFadeOutController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );

    _quotePageController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );

    // Setup physical keyboard listeners for backspace key to handle empty fields
    for (int i = 0; i < 6; i++) {
      _focusNodes[i].onKeyEvent = (node, event) {
        if (event is KeyDownEvent && event.logicalKey == LogicalKeyboardKey.backspace) {
          if (_controllers[i].text.isEmpty && i > 0) {
            _focusNodes[i - 1].requestFocus();
            _controllers[i - 1].clear();
            return KeyEventResult.handled;
          }
        }
        return KeyEventResult.ignored;
      };
    }

    _checkAuth();
  }

  Future<void> _checkAuth() async {
    final prefs = await SharedPreferences.getInstance();

    _totpEnabled = prefs.getBool(_twoFaEnabledPref) ?? false;
    _totpSecret = prefs.getString(_twoFaSecretPref) ?? '';
    _phoneEnabled = prefs.getBool(_phoneUnlockEnabledPref) ?? false;
    _serverUrl = prefs.getString(_phoneServerUrlPref) ?? '';
    _deviceId = prefs.getString(_phoneDeviceIdPref) ?? '';
    _sharedSecret = prefs.getString(_phoneSharedSecretPref) ?? '';

    final totpActive = _totpEnabled && _totpSecret.isNotEmpty;
    final phoneActive = _phoneEnabled && _serverUrl.isNotEmpty && _deviceId.isNotEmpty;

    // Start trackpad receiver service immediately if server settings exist,
    // so it connects and receives mouse/touchpad signals even when locked.
    if (_serverUrl.isNotEmpty && _deviceId.isNotEmpty) {
      TrackpadReceiverService().start(serverUrl: _serverUrl, deviceId: _deviceId);
    }

    if (!totpActive && !phoneActive) {
      setState(() {
        _loading = false;
        _unlocked = true;
      });
      _startSettingsCheck();
      return;
    }

    setState(() => _loading = false);
    _entranceController.forward();

    if (totpActive) {
      _startCountdown();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_focusNodes.isNotEmpty && _focusNodes[0].canRequestFocus) {
          _focusNodes[0].requestFocus();
        }
      });
    }

    if (phoneActive) {
      _startPhoneUnlock();
    }
  }

  void _startCountdown() {
    final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    _remainingSeconds = 30 - (now % 30);
    _countdownTimer?.cancel();
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      setState(() {
        _remainingSeconds--;
        if (_remainingSeconds <= 0) _remainingSeconds = 30;
      });
    });
  }

  void _verifyTotp() {
    final code = _controllers.map((c) => c.text).join();
    if (code.length != 6) {
      _triggerError();
      return;
    }

    setState(() {
      _verifying = true;
      _error = null;
    });

    final now = DateTime.now().millisecondsSinceEpoch;
    final gen = OTP.generateTOTPCodeString(
      _totpSecret, now,
      algorithm: Algorithm.SHA1, isGoogle: true, length: 6,
    );
    final prev = OTP.generateTOTPCodeString(
      _totpSecret, now - 30000,
      algorithm: Algorithm.SHA1, isGoogle: true, length: 6,
    );
    final next = OTP.generateTOTPCodeString(
      _totpSecret, now + 30000,
      algorithm: Algorithm.SHA1, isGoogle: true, length: 6,
    );

    if (code == gen || code == prev || code == next) {
      _unlock();
    } else {
      _triggerError();
    }
  }

  void _triggerError() {
    setState(() {
      _error = 'Invalid authentication code';
      _verifying = false;
    });
    for (var c in _controllers) { c.clear(); }
    _focusNodes[0].requestFocus();
    // In a real app we might add a shake animation controller here
  }

  String _hmacSign(String data, String secret) {
    final key = utf8.encode(secret);
    final bytes = utf8.encode(data);
    return Hmac(sha256, key).convert(bytes).toString();
  }

  Future<void> _startPhoneUnlock() async {
    try {
      final timestamp = DateTime.now().millisecondsSinceEpoch ~/ 1000;
      final signature = _hmacSign('$_deviceId:$timestamp', _sharedSecret);

      final resp = await _client.post(
        Uri.parse('$_serverUrl/unlock-request'),
        headers: {'Content-Type': 'application/json', 'ngrok-skip-browser-warning': '1'},
        body: jsonEncode({
          'device_id': _deviceId,
          'timestamp': timestamp,
          'signature': signature,
        }),
      ).timeout(const Duration(seconds: 10));

      if (resp.statusCode == 200) {
        final data = jsonDecode(resp.body);
        _requestId = data['request_id'] as String?;
        setState(() => _phoneStatus = 'Waiting for phone approval');
        _pollTimer?.cancel();
        _pollTimer = Timer.periodic(const Duration(seconds: 2), (_) => _checkApproval());
      } else {
        final err = jsonDecode(resp.body)['error'] ?? 'Unknown error';
        setState(() => _phoneStatus = 'Security Error: $err');
      }
    } catch (e) {
      setState(() => _phoneStatus = 'Link unstable. Use TOTP.');
    }
  }

  Future<void> _checkApproval() async {
    if (_requestId == null || _unlocked) return;
    try {
      final resp = await _client.get(
        Uri.parse('$_serverUrl/unlock-request/status?request_id=$_requestId'),
        headers: {'ngrok-skip-browser-warning': '1'},
      ).timeout(const Duration(seconds: 5));

      if (resp.statusCode == 200) {
        final data = jsonDecode(resp.body);
        if (data['status'] == 'approved') {
          setState(() => _phoneStatus = 'Approved. Initializing session...');
          Future.delayed(const Duration(milliseconds: 800), () => _unlock());
        }
      }
    } catch (_) {}
  }

  void _unlock() {
    _pollTimer?.cancel();
    _countdownTimer?.cancel();
    setState(() => _verifying = false);
    IntroAudioService().fadeOut();

    // Stage 1: Fade out the lock screen
    _lockFadeOutController.forward().then((_) {
      if (!mounted) return;
      // Stage 2: Show the quote interstitial
      setState(() => _showingQuotePage = true);
      _quotePageController.forward();

      // Stage 3: After 4 seconds, transition to the main app
      Future.delayed(const Duration(milliseconds: 4000), () {
        if (!mounted) return;
        _quotePageController.reverse().then((_) {
          if (!mounted) return;
          setState(() => _unlocked = true);
          if (_serverUrl.isNotEmpty && _deviceId.isNotEmpty) {
            TrackpadReceiverService().start(serverUrl: _serverUrl, deviceId: _deviceId);
          }
          if (_phoneEnabled && _serverUrl.isNotEmpty && _deviceId.isNotEmpty) {
            _settingsCheckTimer?.cancel();
            _startRemoteCommandPolling();
          } else {
            _startSettingsCheck();
          }
        });
      });
    });
  }

  void _startSettingsCheck() {
    if (_settingsCheckTimer?.isActive == true) return;
    _settingsCheckTimer = Timer.periodic(const Duration(seconds: 3), (_) => _recheckPhoneSettings());
  }

  Future<void> _recheckPhoneSettings() async {
    if (_remoteCommandTimer?.isActive == true) return;
    final prefs = await SharedPreferences.getInstance();
    final enabled = prefs.getBool(_phoneUnlockEnabledPref) ?? false;
    final url = prefs.getString(_phoneServerUrlPref) ?? '';
    final devId = prefs.getString(_phoneDeviceIdPref) ?? '';
    
    if (url.isNotEmpty && devId.isNotEmpty) {
      _serverUrl = url;
      _deviceId = devId;
      _sharedSecret = prefs.getString(_phoneSharedSecretPref) ?? '';
      TrackpadReceiverService().start(serverUrl: _serverUrl, deviceId: _deviceId);
    }
    
    if (enabled && url.isNotEmpty && devId.isNotEmpty) {
      _phoneEnabled = enabled;
      _settingsCheckTimer?.cancel();
      _startRemoteCommandPolling();
    }
  }

  void _startRemoteCommandPolling() {
    _remoteCommandTimer?.cancel();
    _remoteCommandTimer = Timer.periodic(const Duration(seconds: 2), (_) => _checkRemoteCommands());
  }

  Future<void> _checkRemoteCommands() async {
    if (!_phoneEnabled || _serverUrl.isEmpty) return;
    try {
      final resp = await _client.get(
        Uri.parse('$_serverUrl/remote/command/pending?device_id=$_deviceId'),
        headers: {'ngrok-skip-browser-warning': '1'},
      ).timeout(const Duration(seconds: 5));

      if (resp.statusCode == 200) {
        final data = jsonDecode(resp.body);
        final commands = (data['commands'] as List?) ?? [];
        for (final cmd in commands) {
          final commandId = cmd['command_id'] as String;
          final command = cmd['command'] as String;
          await _client.post(
            Uri.parse('$_serverUrl/remote/command/ack'),
            headers: {'Content-Type': 'application/json', 'ngrok-skip-browser-warning': '1'},
            body: jsonEncode({'command_id': commandId}),
          );
          if (command == 'lock') {
            _remoteCommandTimer?.cancel();
            setState(() {
              _unlocked = false;
              _requestId = null;
            });
            TrackpadReceiverService().stop();
            _checkAuth();
            return;
          } else if (command == 'minimize') {
            const platform = MethodChannel('duebits/window');
            try { await platform.invokeMethod('minimize'); } catch (_) {}
          }
        }
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    for (var c in _controllers) {
      c.dispose();
    }
    for (var f in _focusNodes) {
      f.dispose();
    }
    _breatheController.dispose();
    _entranceController.dispose();
    _lockFadeOutController.dispose();
    _quotePageController.dispose();
    _countdownTimer?.cancel();
    _pollTimer?.cancel();
    _remoteCommandTimer?.cancel();
    _settingsCheckTimer?.cancel();
    TrackpadReceiverService().stop();
    _client.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        backgroundColor: _EthosPalette.background,
        body: Center(child: CircularProgressIndicator(color: Colors.white10, strokeWidth: 1)),
      );
    }

    if (_unlocked) return widget.child;


    // Show quote interstitial page after lock screen fades out
    if (_showingQuotePage) {
      return Scaffold(
        backgroundColor: _EthosPalette.background,
        body: _QuoteInterstitial(
          animationController: _quotePageController,
          breatheController: _breatheController,
        ),
      );
    }

    return Scaffold(
      backgroundColor: _EthosPalette.background,
      body: FadeTransition(
        opacity: Tween<double>(begin: 1.0, end: 0.0).animate(
          CurvedAnimation(parent: _lockFadeOutController, curve: Curves.easeInOut),
        ),
        child: Stack(
          children: [
            // Ambient Glow
            Center(
              child: AnimatedBuilder(
                animation: _breatheController,
                builder: (context, child) {
                  return Container(
                    width: 600 * (1.0 + 0.15 * _breatheController.value),
                    height: 600 * (1.0 + 0.15 * _breatheController.value),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [Colors.white.withValues(alpha: 0.025), Colors.transparent],
                      ),
                    ),
                  );
                },
              ),
            ),
            
            // Subtle Vignette
            const Positioned.fill(child: _VignetteOverlay()),

            // Main Content
            Center(
              child: SingleChildScrollView(
                child: FadeTransition(
                  opacity: _entranceController,
                  child: SlideTransition(
                    position: Tween<Offset>(begin: const Offset(0, 0.05), end: Offset.zero)
                        .animate(CurvedAnimation(parent: _entranceController, curve: Curves.easeOutQuart)),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 40),
                      child: SizedBox(
                        width: 400,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            // Lock Mark
                            const _LockMark(),
                            const SizedBox(height: 32),
                            
                            // Heading
                            Text(
                              'DUEBITS',
                              style: GoogleFonts.cormorant(
                                fontSize: 56,
                                fontWeight: FontWeight.w300,
                                letterSpacing: 20,
                                color: _EthosPalette.textMain,
                                shadows: [const Shadow(color: Colors.white12, blurRadius: 40)],
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'VERIFY YOUR IDENTITY',
                              style: GoogleFonts.inter(
                                fontSize: 11,
                                fontWeight: FontWeight.w200,
                                letterSpacing: 6,
                                color: _EthosPalette.textDim,
                              ),
                            ),
                            const SizedBox(height: 52),

                            // Phone Waiting
                            if (_phoneEnabled && _serverUrl.isNotEmpty) ...[
                              _buildPhoneWaiting(),
                              const SizedBox(height: 28),
                            ],

                            // Divider
                            if (_totpEnabled && _totpSecret.isNotEmpty) ...[
                              _buildDivider(),
                              const SizedBox(height: 24),
                              
                              // OTP Input
                              _buildOtpGrid(),
                              const SizedBox(height: 20),
                              
                              // Timer & Resend
                              _buildTimerRow(),
                              const SizedBox(height: 36),
                              
                              // Verify Button
                              _buildVerifyButton(),
                            ],

                            const SizedBox(height: 24),
                            
                            // Hint
                            const _AuthHint(),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPhoneWaiting() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: _EthosPalette.glass,
        border: Border.all(color: _EthosPalette.border),
      ),
      child: Stack(
        children: [
          Row(
            children: [
              const _WaitingDot(),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _phoneStatus,
                      style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w300, color: Colors.white.withOpacity(0.7)),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'Check your device for a notification',
                      style: GoogleFonts.inter(fontSize: 10, fontWeight: FontWeight.w200, color: Colors.white.withOpacity(0.25)),
                    ),
                  ],
                ),
              ),
            ],
          ),
          // Sweep Animation at the bottom
          Positioned(
            bottom: -20, // Inside the padding
            left: 0,
            right: 0,
            child: const _SweepLine(),
          ),
        ],
      ),
    );
  }

  Widget _buildDivider() {
    return Row(
      children: [
        Expanded(child: Container(height: 1, color: _EthosPalette.border)),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Text(
            'OR ENTER CODE',
            style: GoogleFonts.inter(fontSize: 9, letterSpacing: 3, color: Colors.white12),
          ),
        ),
        Expanded(child: Container(height: 1, color: _EthosPalette.border)),
      ],
    );
  }

  Widget _buildOtpGrid() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: List.generate(6, (i) => _EthosOtpField(
        controller: _controllers[i],
        focusNode: _focusNodes[i],
        error: _error != null,
        onChanged: (val) {
          if (val.isNotEmpty && i < 5) _focusNodes[i + 1].requestFocus();
          if (_controllers.every((c) => c.text.isNotEmpty)) _verifyTotp();
        },
        onBackspace: () {
          if (_controllers[i].text.isEmpty && i > 0) {
            _focusNodes[i - 1].requestFocus();
          }
        },
      )),
    );
  }

  Widget _buildTimerRow() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        RichText(
          text: TextSpan(
            style: GoogleFonts.inter(fontSize: 10, fontWeight: FontWeight.w200, color: Colors.white12),
            children: [
              const TextSpan(text: 'Code refreshes in '),
              TextSpan(
                text: '${_remainingSeconds}s',
                style: const TextStyle(color: Colors.white38, fontWeight: FontWeight.w300),
              ),
            ],
          ),
        ),
        Text(
          'RESEND',
          style: GoogleFonts.inter(fontSize: 10, fontWeight: FontWeight.w200, color: Colors.white12, letterSpacing: 1),
        ),
      ],
    );
  }

  Widget _buildVerifyButton() {
    return InkWell(
      onTap: _verifying ? null : _verifyTotp,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 17),
        decoration: BoxDecoration(
          border: Border.all(color: Colors.white.withOpacity(0.15)),
        ),
        child: Center(
          child: _verifying 
            ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 1, color: Colors.white30))
            : Text(
                'VERIFY & CONTINUE',
                style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.w300, letterSpacing: 4, color: Colors.white70),
              ),
        ),
      ),
    );
  }
}

// ── Components ──

class _VignetteOverlay extends StatelessWidget {
  const _VignetteOverlay();
  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: RadialGradient(
          radius: 1.2,
          colors: [Colors.transparent, Colors.black.withOpacity(0.85)],
          stops: const [0.4, 1.0],
        ),
      ),
    );
  }
}

class _LockMark extends StatelessWidget {
  const _LockMark();
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 52, height: 52,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white.withOpacity(0.1)),
        boxShadow: [BoxShadow(color: Colors.white.withOpacity(0.04), blurRadius: 40)],
      ),
      child: Center(
        child: Icon(Icons.lock_outline, color: Colors.white.withOpacity(0.55), size: 20),
      ),
    );
  }
}

class _WaitingDot extends StatefulWidget {
  const _WaitingDot();
  @override
  State<_WaitingDot> createState() => _WaitingDotState();
}

class _WaitingDotState extends State<_WaitingDot> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 1600))..repeat(reverse: true);
  }
  @override
  void dispose() { _controller.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) {
    return FadeTransition(opacity: Tween<double>(begin: 0.4, end: 1.0).animate(_controller), child: Container(width: 7, height: 7, decoration: const BoxDecoration(shape: BoxShape.circle, color: Colors.white38)));
  }
}

class _SweepLine extends StatefulWidget {
  const _SweepLine();
  @override
  State<_SweepLine> createState() => _SweepLineState();
}

class _SweepLineState extends State<_SweepLine> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: const Duration(seconds: 3))..repeat();
  }
  @override
  void dispose() { _controller.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return SizedBox(
          height: 1,
          width: double.infinity,
          child: FractionallySizedBox(
            alignment: Alignment.centerLeft,
            widthFactor: _controller.value < 0.5 ? _controller.value * 2 : 1.0,
            child: Opacity(
              opacity: _controller.value < 0.5 ? _controller.value * 2 : (1.0 - (_controller.value - 0.5) * 2),
              child: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(colors: [Colors.transparent, Colors.white24, Colors.transparent]),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _EthosOtpField extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode focusNode;
  final bool error;
  final ValueChanged<String> onChanged;
  final VoidCallback onBackspace;
  const _EthosOtpField({required this.controller, required this.focusNode, required this.error, required this.onChanged, required this.onBackspace});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 50,
      child: TextField(
        controller: controller,
        focusNode: focusNode,
        textAlign: TextAlign.center,
        maxLength: 1,
        keyboardType: TextInputType.number,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        style: GoogleFonts.cormorant(fontSize: 32, fontWeight: FontWeight.w300, color: Colors.white.withOpacity(0.9)),
        cursorColor: Colors.white30,
        decoration: InputDecoration(
          counterText: '',
          hintText: '·',
          hintStyle: TextStyle(color: Colors.white10),
          enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: error ? _EthosPalette.error : Colors.white12)),
          focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: error ? _EthosPalette.error : Colors.white54)),
        ),
        onChanged: (val) {
          if (val.isEmpty) onBackspace();
          onChanged(val);
        },
      ),
    );
  }
}

class _AuthHint extends StatelessWidget {
  const _AuthHint();
  @override
  Widget build(BuildContext context) {
    return RichText(
      textAlign: TextAlign.center,
      text: TextSpan(
        style: GoogleFonts.inter(fontSize: 10, fontWeight: FontWeight.w200, color: Colors.white.withValues(alpha: 0.15), letterSpacing: 1),
        children: [
          const TextSpan(text: 'OPEN AUTHENTICATOR'),
          const TextSpan(text: '  \u00b7  '),
          const TextSpan(text: 'USE RECOVERY CODE'),
        ],
      ),
    );
  }
}

// \u2500\u2500 Quote Interstitial (full-screen cinematic transition) \u2500\u2500

class _QuoteInterstitial extends StatelessWidget {
  final AnimationController animationController;
  final AnimationController breatheController;
  const _QuoteInterstitial({required this.animationController, required this.breatheController});

  static const Map<String, String> _userQuote = {
    'text': '\u201cQuantity in hard work, but quality in execution.\u201d',
    'source': 'DUEBITS REFLECTION',
  };

  @override
  Widget build(BuildContext context) {
    const quote = _userQuote;

    final fadeIn = CurvedAnimation(
      parent: animationController,
      curve: const Interval(0.0, 0.6, curve: Curves.easeOut),
    );
    final slideUp = Tween<Offset>(begin: const Offset(0, 0.08), end: Offset.zero).animate(
      CurvedAnimation(parent: animationController, curve: const Interval(0.0, 0.7, curve: Curves.easeOutCubic)),
    );
    final lineFade = CurvedAnimation(
      parent: animationController,
      curve: const Interval(0.3, 0.8, curve: Curves.easeOut),
    );
    final sourceFade = CurvedAnimation(
      parent: animationController,
      curve: const Interval(0.5, 1.0, curve: Curves.easeOut),
    );

    return Stack(
      children: [
        // Background breathing glow
        Center(
          child: AnimatedBuilder(
            animation: breatheController,
            builder: (context, child) {
              return Container(
                width: 800 * (1.0 + 0.12 * breatheController.value),
                height: 800 * (1.0 + 0.12 * breatheController.value),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [Colors.white.withValues(alpha: 0.018), Colors.transparent],
                  ),
                ),
              );
            },
          ),
        ),

        // Vignette
        const Positioned.fill(child: _VignetteOverlay()),

        // Centered quote content
        Center(
          child: SlideTransition(
            position: slideUp,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 60),
              child: SizedBox(
                width: 560,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Quote icon
                    FadeTransition(
                      opacity: fadeIn,
                      child: Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
                          color: Colors.white.withValues(alpha: 0.02),
                        ),
                        child: Icon(
                          Icons.format_quote_rounded,
                          color: Colors.white.withValues(alpha: 0.5),
                          size: 28,
                        ),
                      ),
                    ),
                    const SizedBox(height: 40),

                    // Quote text
                    FadeTransition(
                      opacity: fadeIn,
                      child: Text(
                        quote['text']!,
                        textAlign: TextAlign.center,
                        style: GoogleFonts.cormorant(
                          fontSize: 34,
                          fontWeight: FontWeight.w300,
                          height: 1.5,
                          color: Colors.white.withValues(alpha: 0.9),
                          fontStyle: FontStyle.italic,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                    const SizedBox(height: 32),

                    // Decorative line
                    FadeTransition(
                      opacity: lineFade,
                      child: Container(
                        width: 60,
                        height: 1,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              Colors.transparent,
                              Colors.white.withValues(alpha: 0.2),
                              Colors.transparent,
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Source attribution
                    FadeTransition(
                      opacity: sourceFade,
                      child: Text(
                        quote['source']!,
                        style: GoogleFonts.inter(
                          fontSize: 10,
                          fontWeight: FontWeight.w300,
                          letterSpacing: 5,
                          color: Colors.white.withValues(alpha: 0.25),
                        ),
                      ),
                    ),
                    const SizedBox(height: 60),

                    // Subtle DUEBITS label
                    FadeTransition(
                      opacity: sourceFade,
                      child: Text(
                        'D U E B I T S',
                        style: GoogleFonts.cormorant(
                          fontSize: 14,
                          fontWeight: FontWeight.w300,
                          letterSpacing: 12,
                          color: Colors.white.withValues(alpha: 0.1),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

