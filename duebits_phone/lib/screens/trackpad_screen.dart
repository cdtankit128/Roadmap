import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../main.dart'; // Import to use C styling class

class TrackpadScreen extends StatefulWidget {
  const TrackpadScreen({super.key});

  @override
  State<TrackpadScreen> createState() => _TrackpadScreenState();
}

class _TrackpadScreenState extends State<TrackpadScreen> {
  WebSocket? _socket;
  String _status = 'Connecting...';
  bool _connected = false;
  double _sensitivity = 1.5;
  bool _useClipboardTyping = false;

  // Touch tracking
  final Map<int, Offset> _pointers = {};
  Offset? _lastSinglePointerOffset;
  bool _isDrag = false;
  DateTime? _pointerDownTime;



  String _serverUrl = '';
  String _deviceId = '';

  // Advanced gestures & keyboard state
  DateTime? _lastTapTime;
  bool _isDraggingMode = false;

  final FocusNode _keyboardFocusNode = FocusNode();
  final TextEditingController _keyboardController = TextEditingController(text: ' ');
  bool _isKeyboardOpen = false;

  @override
  void initState() {
    super.initState();
    // Enable full immersive mode for trackpad
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    _loadSettingsAndConnect();

    _keyboardFocusNode.addListener(() {
      if (mounted) {
        setState(() {
          _isKeyboardOpen = _keyboardFocusNode.hasFocus;
        });
      }
    });
  }


  Future<void> _loadSettingsAndConnect() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _serverUrl = prefs.getString('duebits-server-url') ?? '';
      _deviceId = prefs.getString('duebits-device-id') ?? '';
      _sensitivity = prefs.getDouble('duebits-phone-trackpad-sensitivity') ?? 1.5;
      _useClipboardTyping = prefs.getBool('duebits-phone-use-clipboard-typing') ?? false;
    });

    if (_serverUrl.isEmpty || _deviceId.isEmpty) {
      setState(() {
        _status = 'Not paired with desktop';
      });
      return;
    }

    _connect();
  }

  void _connect() async {
    setState(() {
      _status = 'Connecting...';
      _connected = false;
    });

    // Convert HTTP URL to WS URL (connecting on the same port 8642)
    String wsUrl = _serverUrl;
    wsUrl = wsUrl.replaceAll('http://', 'ws://').replaceAll('https://', 'wss://');

    final targetWs = '$wsUrl/ws?role=phone&device_id=$_deviceId';
    debugPrint('[TRACKPAD] Phone connecting to: $targetWs');

    try {
      _socket = await WebSocket.connect(targetWs).timeout(const Duration(seconds: 5));
      setState(() {
        _status = 'Connected';
        _connected = true;
      });

      _socket!.listen(
        (message) {
          _handleIncomingMessage(message as String);
        },
        onDone: () => _onDisconnected(),
        onError: (e) => _onDisconnected(),
        cancelOnError: true,
      );
    } catch (e) {
      setState(() {
        _status = 'Connection failed';
        _connected = false;
      });
    }
  }

  void _onDisconnected() {
    if (mounted) {
      setState(() {
        _status = 'Disconnected';
        _connected = false;
        _socket = null;
      });
    }
  }

  void _handleIncomingMessage(String raw) {
    try {
      final data = jsonDecode(raw) as Map<String, dynamic>;
      final type = data['type'] as String?;
      if (type == 'clipboard') {
        final text = data['text'] as String?;
        if (text != null) {
          Clipboard.setData(ClipboardData(text: text));
          _showMsg('Clipboard copied from PC!');
        }
      }
    } catch (_) {}
  }

  Future<void> _sendClipboardToPC() async {
    if (!_connected) {
      _showMsg('Not connected to server');
      return;
    }
    try {
      final clipboardData = await Clipboard.getData(Clipboard.kTextPlain);
      final text = clipboardData?.text;
      if (text == null || text.trim().isEmpty) {
        _showMsg('Phone clipboard is empty');
        return;
      }
      _sendEvent({
        'type': 'clipboard',
        'text': text,
      });
      HapticFeedback.mediumImpact();
      _showMsg('Clipboard sent & pasted on PC!');
    } catch (e) {
      _showMsg('Failed to read clipboard: $e');
    }
  }

  void _requestClipboardFromPC() {
    if (!_connected) {
      _showMsg('Not connected to server');
      return;
    }
    _sendEvent({
      'type': 'request_clipboard',
    });
    HapticFeedback.mediumImpact();
  }

  void _showMsg(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: const Color(0xFF1E1E24),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _sendEvent(Map<String, dynamic> event) {
    if (_socket != null && _connected) {
      _socket!.add(jsonEncode(event));
    }
  }

  Future<void> _saveSensitivity(double val) async {
    setState(() => _sensitivity = val);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble('duebits-phone-trackpad-sensitivity', val);
  }

  Future<void> _saveTypingMode(bool val) async {
    setState(() => _useClipboardTyping = val);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('duebits-phone-use-clipboard-typing', val);
  }

  void _toggleKeyboard() {
    if (_isKeyboardOpen) {
      _keyboardFocusNode.unfocus();
    } else {
      _keyboardFocusNode.requestFocus();
    }
  }

  void _handlePointerDown(PointerDownEvent event) {
    setState(() {
      _pointers[event.pointer] = event.position;
    });

    if (_pointers.length == 1) {
      _lastSinglePointerOffset = event.position;
      _isDrag = false;
      _pointerDownTime = DateTime.now();

      // Double tap to drag detection (tap again within 300ms)
      final now = DateTime.now();
      if (_lastTapTime != null && now.difference(_lastTapTime!).inMilliseconds < 300) {
        _isDraggingMode = true;
        _sendEvent({'type': 'drag_start'});
        HapticFeedback.heavyImpact();
      } else {
        _isDraggingMode = false;
      }
    }
  }

  void _handlePointerMove(PointerMoveEvent event) {
    setState(() {
      _pointers[event.pointer] = event.position;
    });

    if (_pointers.length == 1 && _lastSinglePointerOffset != null) {
      final delta = event.position - _lastSinglePointerOffset!;
      _lastSinglePointerOffset = event.position;

      if (delta.distance > 0.1) {
        _isDrag = true;
        _sendEvent({
          'type': 'move',
          'dx': delta.dx * _sensitivity,
          'dy': delta.dy * _sensitivity,
        });
      }
    } else if (_pointers.length == 2) {
      final deltaY = event.delta.dy;
      if (deltaY.abs() > 0.2) {
        _sendEvent({
          'type': 'scroll',
          'dy': deltaY * _sensitivity * 0.4,
        });
      }
    }
  }

  void _handlePointerUp(PointerEvent event) {
    final downTime = _pointerDownTime;
    final isDrag = _isDrag;
    final initialPointersCount = _pointers.length;

    setState(() {
      _pointers.remove(event.pointer);
    });

    if (_isDraggingMode) {
      if (_pointers.isEmpty) {
        _isDraggingMode = false;
        _sendEvent({'type': 'drag_end'});
        HapticFeedback.mediumImpact();
        _lastTapTime = null;
      }
      return;
    }

    if (initialPointersCount == 1 && downTime != null && !isDrag) {
      final duration = DateTime.now().difference(downTime);
      if (duration.inMilliseconds < 250) {
        _sendEvent({
          'type': 'click',
          'button': 'left',
        });
        HapticFeedback.lightImpact();
      }
      _lastTapTime = DateTime.now();
    } else if (initialPointersCount == 1 && isDrag) {
      _lastTapTime = null;
    } else if (initialPointersCount == 2 && downTime != null) {
      final duration = DateTime.now().difference(downTime);
      if (duration.inMilliseconds < 250) {
        _sendEvent({
          'type': 'click',
          'button': 'right',
        });
        HapticFeedback.mediumImpact();
      }
      _lastTapTime = null;
    }

    if (_pointers.isEmpty) {
      _lastSinglePointerOffset = null;
      _pointerDownTime = null;
    }
  }

  @override
  void dispose() {
    _socket?.close();
    _keyboardFocusNode.dispose();
    _keyboardController.dispose();
    // Restore default system UI overlay on exit
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.manual, overlays: SystemUiOverlay.values);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: C.bgVoid,
      body: Stack(
        children: [
          // Hidden TextField for keyboard input capture
          Positioned(
            left: -100,
            top: -100,
            width: 1,
            height: 1,
            child: TextField(
              focusNode: _keyboardFocusNode,
              controller: _keyboardController,
              keyboardType: TextInputType.text,
              textInputAction: TextInputAction.done,
              onChanged: (text) {
                if (text.isEmpty) {
                  _sendEvent({
                    'type': 'keyboard',
                    'action': 'key',
                    'key': 'backspace',
                  });
                  _keyboardController.text = ' ';
                } else if (text.length > 1) {
                  final typedText = text.substring(1);
                  _sendEvent({
                    'type': 'keyboard',
                    'action': 'type',
                    'text': typedText,
                    'use_clipboard': _useClipboardTyping,
                  });
                  _keyboardController.text = ' ';
                }
              },
              onSubmitted: (val) {
                _sendEvent({
                  'type': 'keyboard',
                  'action': 'key',
                  'key': 'enter',
                });
                _keyboardController.text = ' ';
                _keyboardFocusNode.requestFocus();
              },
            ),
          ),

          // Touch board Area
          Positioned.fill(
            child: Listener(
              onPointerDown: _handlePointerDown,
              onPointerMove: _handlePointerMove,
              onPointerUp: _handlePointerUp,
              onPointerCancel: _handlePointerUp,
              child: Container(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: Alignment.center,
                    radius: 1.2,
                    colors: [
                      const Color(0xFF18181B),
                      C.bgVoid,
                    ],
                  ),
                ),
                child: Center(
                  child: Opacity(
                    opacity: 0.08,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.touch_app_rounded, size: 90, color: Colors.white),
                        const SizedBox(height: 16),
                        Text(
                          'T O U C H P A D',
                          style: GoogleFonts.inter(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                            letterSpacing: 8,
                          ),
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'Slide: Move Cursor  ·  Tap: Left Click\n2-Finger Tap: Right Click  ·  2-Finger Drag: Scroll\nDouble-Tap & Hold: Drag and Drop',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Colors.white, fontSize: 12, height: 1.5),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),

          // Glowing touch point markers
          ..._pointers.entries.map((entry) {
            final offset = entry.value;
            return Positioned(
              left: offset.dx - 32,
              top: offset.dy - 32,
              child: IgnorePointer(
                child: Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: _isDraggingMode ? Colors.orange.withOpacity(0.12) : C.teal.withOpacity(0.12),
                    border: Border.all(
                      color: _isDraggingMode ? Colors.orange.withOpacity(0.5) : C.teal.withOpacity(0.4),
                      width: 1.5,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: (_isDraggingMode ? Colors.orange : C.teal).withOpacity(0.25),
                        blurRadius: 18,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),

          // Upper Controls (AppBar & Sensitivity Slider)
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: Container(
              padding: EdgeInsets.fromLTRB(16, MediaQuery.of(context).padding.top + 10, 16, 16),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    C.bgVoid.withOpacity(0.9),
                    C.bgVoid.withOpacity(0.0),
                  ],
                ),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      GestureDetector(
                        onTap: () => Navigator.of(context).pop(),
                        child: Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.white.withOpacity(0.05),
                            border: Border.all(color: Colors.white.withOpacity(0.08)),
                          ),
                          child: const Icon(Icons.arrow_back_ios_new_rounded, size: 18, color: Colors.white70),
                        ),
                      ),
                      Column(
                        children: [
                          Text(
                            'Duebits Remote',
                            style: GoogleFonts.cormorant(
                              fontSize: 20,
                              fontWeight: FontWeight.w400,
                              letterSpacing: 3,
                              color: Colors.white70,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              Container(
                                width: 8,
                                height: 8,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: _connected ? Colors.green : Colors.orange,
                                  boxShadow: [
                                    BoxShadow(
                                      color: (_connected ? Colors.green : Colors.orange).withOpacity(0.5),
                                      blurRadius: 6,
                                      spreadRadius: 1,
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                _status,
                                style: GoogleFonts.inter(
                                  fontSize: 10,
                                  color: Colors.white38,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      Row(
                        children: [
                          GestureDetector(
                            onTap: _toggleKeyboard,
                            child: Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: _isKeyboardOpen ? C.teal.withOpacity(0.2) : Colors.white.withOpacity(0.05),
                                border: Border.all(
                                  color: _isKeyboardOpen ? C.teal.withOpacity(0.5) : Colors.white.withOpacity(0.08),
                                ),
                              ),
                              child: Icon(
                                _isKeyboardOpen ? Icons.keyboard_hide_rounded : Icons.keyboard_rounded,
                                size: 18,
                                color: _isKeyboardOpen ? C.teal : Colors.white70,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          GestureDetector(
                            onTap: _sendClipboardToPC,
                            child: Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: Colors.white.withOpacity(0.05),
                                border: Border.all(color: Colors.white.withOpacity(0.08)),
                              ),
                              child: const Icon(Icons.content_paste_go_rounded, size: 18, color: Colors.white70),
                            ),
                          ),
                          const SizedBox(width: 8),
                          GestureDetector(
                            onTap: _requestClipboardFromPC,
                            child: Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: Colors.white.withOpacity(0.05),
                                border: Border.all(color: Colors.white.withOpacity(0.08)),
                              ),
                              child: const Icon(Icons.copy_all_rounded, size: 18, color: Colors.white70),
                            ),
                          ),
                          const SizedBox(width: 8),
                          GestureDetector(
                            onTap: _connect,
                            child: Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: Colors.white.withOpacity(0.05),
                                border: Border.all(color: Colors.white.withOpacity(0.08)),
                              ),
                              child: const Icon(Icons.refresh_rounded, size: 18, color: Colors.white70),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  // Sensitivity Slider
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    decoration: BoxDecoration(
                      color: C.bgCard.withOpacity(0.6),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.white.withOpacity(0.05)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.speed_rounded, size: 16, color: Colors.white54),
                        const SizedBox(width: 10),
                        const Text(
                          'Speed',
                          style: TextStyle(color: Colors.white70, fontSize: 11, fontWeight: FontWeight.w600),
                        ),
                        Expanded(
                          child: SliderTheme(
                            data: SliderThemeData(
                              activeTrackColor: C.teal,
                              inactiveTrackColor: Colors.white10,
                              thumbColor: C.teal,
                              overlayColor: C.teal.withOpacity(0.2),
                              trackHeight: 3,
                              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
                            ),
                            child: Slider(
                              value: _sensitivity,
                              min: 0.5,
                              max: 3.0,
                              divisions: 25,
                              onChanged: _saveSensitivity,
                            ),
                          ),
                        ),
                        Text(
                          '${_sensitivity.toStringAsFixed(1)}x',
                          style: GoogleFonts.inter(color: C.teal, fontSize: 11, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  // Typing Mode Container
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                    decoration: BoxDecoration(
                      color: C.bgCard.withOpacity(0.6),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.white.withOpacity(0.05)),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.keyboard_alt_outlined, size: 16, color: Colors.white54),
                            const SizedBox(width: 10),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Clipboard Paste Mode',
                                  style: GoogleFonts.inter(
                                    color: Colors.white70, 
                                    fontSize: 11, 
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Bypasses browser keyboard blocks',
                                  style: GoogleFonts.inter(
                                    color: Colors.white30, 
                                    fontSize: 9,
                                    fontWeight: FontWeight.w300,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                        Transform.scale(
                          scale: 0.8,
                          child: Switch(
                            value: _useClipboardTyping,
                            activeColor: C.teal,
                            activeTrackColor: C.teal.withOpacity(0.3),
                            inactiveThumbColor: Colors.white38,
                            inactiveTrackColor: Colors.white10,
                            onChanged: (val) {
                              _saveTypingMode(val);
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Typing status banner
          if (_isKeyboardOpen)
            Positioned(
              bottom: 110,
              left: 20,
              right: 20,
              child: AnimatedOpacity(
                opacity: _isKeyboardOpen ? 1.0 : 0.0,
                duration: const Duration(milliseconds: 200),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  decoration: BoxDecoration(
                    color: C.teal.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: C.teal.withOpacity(0.3)),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.keyboard_alt_outlined, size: 14, color: C.teal),
                      const SizedBox(width: 8),
                      Text(
                        'Keyboard Active. Start typing...',
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          color: C.teal,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

          // Media and System Controller Bar (Visible when keyboard is hidden)
          if (!_isKeyboardOpen)
            Positioned(
              bottom: 108,
              left: 20,
              right: 20,
              child: Container(
                height: 56,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                decoration: BoxDecoration(
                  color: C.bgCard.withOpacity(0.5),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.white.withOpacity(0.04)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _buildMediaButton(
                      icon: Icons.skip_previous_rounded,
                      onTap: () => _sendEvent({'type': 'media_key', 'key': 'prev'}),
                    ),
                    _buildMediaButton(
                      icon: Icons.volume_down_rounded,
                      onTap: () => _sendEvent({'type': 'media_key', 'key': 'volume_down'}),
                    ),
                    _buildMediaButton(
                      icon: Icons.play_arrow_rounded,
                      onTap: () => _sendEvent({'type': 'media_key', 'key': 'play_pause'}),
                    ),
                    _buildMediaButton(
                      icon: Icons.volume_up_rounded,
                      onTap: () => _sendEvent({'type': 'media_key', 'key': 'volume_up'}),
                    ),
                    _buildMediaButton(
                      icon: Icons.skip_next_rounded,
                      onTap: () => _sendEvent({'type': 'media_key', 'key': 'next'}),
                    ),
                    Container(
                      width: 1,
                      height: 24,
                      color: Colors.white12,
                    ),
                    _buildMediaButton(
                      icon: Icons.lock_person_rounded,
                      iconColor: Colors.orangeAccent,
                      onTap: () {
                        _sendEvent({'type': 'system_action', 'action': 'lock'});
                        HapticFeedback.heavyImpact();
                      },
                    ),
                  ],
                ),
              ),
            ),

          // Lower Accessibility Click Buttons
          Positioned(
            bottom: 24,
            left: 20,
            right: 20,
            child: Container(
              height: 72,
              decoration: BoxDecoration(
                color: C.bgCard.withOpacity(0.75),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.white.withOpacity(0.06)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: GestureDetector(
                      onTapDown: (_) {
                        _sendEvent({'type': 'click', 'button': 'left'});
                        HapticFeedback.lightImpact();
                      },
                      child: Container(
                        decoration: const BoxDecoration(
                          color: Colors.transparent,
                          borderRadius: BorderRadius.only(
                            topLeft: Radius.circular(20),
                            bottomLeft: Radius.circular(20),
                          ),
                        ),
                        child: Center(
                          child: Text(
                            'L E F T',
                            style: GoogleFonts.inter(
                              fontSize: 12,
                              color: Colors.white70,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 2,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  Container(
                    width: 1,
                    height: 36,
                    color: Colors.white12,
                  ),
                  Expanded(
                    child: GestureDetector(
                      onTapDown: (_) {
                        _sendEvent({'type': 'click', 'button': 'right'});
                        HapticFeedback.mediumImpact();
                      },
                      child: Container(
                        decoration: const BoxDecoration(
                          color: Colors.transparent,
                          borderRadius: BorderRadius.only(
                            topRight: Radius.circular(20),
                            bottomRight: Radius.circular(20),
                          ),
                        ),
                        child: Center(
                          child: Text(
                            'R I G H T',
                            style: GoogleFonts.inter(
                              fontSize: 12,
                              color: Colors.white70,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 2,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMediaButton({
    required IconData icon,
    required VoidCallback onTap,
    Color iconColor = Colors.white70,
  }) {
    return GestureDetector(
      onTap: () {
        onTap();
        HapticFeedback.lightImpact();
      },
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.white.withOpacity(0.03),
        ),
        child: Icon(icon, size: 20, color: iconColor),
      ),
    );
  }
}
