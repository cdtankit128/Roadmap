import 'dart:async';
import 'dart:convert';
import 'dart:ffi';
import 'dart:io';
import 'dart:isolate';
import 'package:ffi/ffi.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:win32/win32.dart';
import 'app_state_service.dart';

class _IsolateParams {
  final String serverUrl;
  final String deviceId;
  final SendPort mainSendPort;

  _IsolateParams({
    required this.serverUrl,
    required this.deviceId,
    required this.mainSendPort,
  });
}

class TrackpadReceiverService {
  static final TrackpadReceiverService _instance = TrackpadReceiverService._internal();
  factory TrackpadReceiverService() => _instance;
  TrackpadReceiverService._internal();

  Isolate? _isolate;
  SendPort? _toIsolatePort;

  Future<void> start({required String serverUrl, required String deviceId}) async {
    if (_isolate != null) return;

    final receivePort = ReceivePort();
    _isolate = await Isolate.spawn(
      _isolateEntry,
      _IsolateParams(
        serverUrl: serverUrl,
        deviceId: deviceId,
        mainSendPort: receivePort.sendPort,
      ),
    );

    receivePort.listen((message) {
      if (message is SendPort) {
        _toIsolatePort = message;
        debugPrint('[TRACKPAD] Isolate started and channel established');
      } else if (message is Map<String, dynamic>) {
        final type = message['type'] as String?;
        if (type == 'clipboard') {
          final text = message['text'] as String?;
          if (text != null) {
            _setClipboardAndPaste(text);
          }
        } else if (type == 'request_clipboard') {
          _sendClipboardToIsolate();
        } else if (type == 'keyboard_type') {
          final text = message['text'] as String?;
          if (text != null) {
            _handleProgrammaticType(text);
          }
        } else if (type == 'keyboard_backspace') {
          _handleProgrammaticBackspace();
        }
      }
    });
  }

  void stop() {
    _toIsolatePort?.send('stop');
    _isolate?.kill(priority: Isolate.beforeNextEvent);
    _isolate = null;
    _toIsolatePort = null;
    debugPrint('[TRACKPAD] Isolate stopped');
  }

  Future<void> _setClipboardAndPaste(String text) async {
    try {
      await Clipboard.setData(ClipboardData(text: text));
      debugPrint('[TRACKPAD] Clipboard synced from phone: $text');
      
      // 1. Try injecting directly into active WebView if one exists
      final success = await _tryWebViewTextInjection(text);
      if (!success) {
        // 2. Fallback: Tell background isolate to simulate Win32 paste
        _toIsolatePort?.send({'action': 'paste'});
      }
    } catch (e) {
      debugPrint('[TRACKPAD] Failed to set clipboard: $e');
    }
  }

  Future<void> _sendClipboardToIsolate() async {
    try {
      final data = await Clipboard.getData(Clipboard.kTextPlain);
      final text = data?.text;
      if (text != null) {
        _toIsolatePort?.send({
          'type': 'clipboard',
          'text': text,
        });
      }
    } catch (e) {
      debugPrint('[TRACKPAD] Failed to read clipboard: $e');
    }
  }

  Future<void> _handleProgrammaticType(String text) async {
    // 1. Try JavaScript text injection if a WebView is active
    final success = await _tryWebViewTextInjection(text);
    if (!success) {
      // 2. Fall back to global keystroke simulation if no WebView is active or focused
      _toIsolatePort?.send({'action': 'type_fallback', 'text': text});
    }
  }

  Future<void> _handleProgrammaticBackspace() async {
    // 1. Try JavaScript backspace if a WebView is active
    final success = await _tryWebViewBackspace();
    if (!success) {
      // 2. Fall back to global virtual key simulation if no WebView is active or focused
      _toIsolatePort?.send({'action': 'backspace_fallback'});
    }
  }

  Future<bool> _tryWebViewTextInjection(String text) async {
    final controller = AppStateService().activeWebviewController;
    if (controller == null) return false;
    try {
      final escaped = jsonEncode(text);
      final result = await controller.executeScript('''
        (function() {
          const text = $escaped;
          const active = document.activeElement;
          if (active && (active.tagName === 'INPUT' || active.tagName === 'TEXTAREA' || active.isContentEditable)) {
            if (active.isContentEditable) {
              active.innerText += text;
            } else {
              const start = active.selectionStart || active.value.length;
              const end = active.selectionEnd || active.value.length;
              const val = active.value;
              active.value = val.substring(0, start) + text + val.substring(end);
              active.setSelectionRange(start + text.length, start + text.length);
            }
            active.dispatchEvent(new Event('input', { bubbles: true }));
            active.dispatchEvent(new Event('change', { bubbles: true }));
            return "success";
          }
          return "fail";
        })()
      ''');
      return result == 'success' || result == '"success"';
    } catch (_) {
      return false;
    }
  }

  Future<bool> _tryWebViewBackspace() async {
    final controller = AppStateService().activeWebviewController;
    if (controller == null) return false;
    try {
      final result = await controller.executeScript('''
        (function() {
          const active = document.activeElement;
          if (active && (active.tagName === 'INPUT' || active.tagName === 'TEXTAREA' || active.isContentEditable)) {
            if (active.isContentEditable) {
              if (active.innerText.length > 0) {
                active.innerText = active.innerText.slice(0, -1);
              }
            } else {
              const start = active.selectionStart;
              const end = active.selectionEnd;
              if (start !== null && end !== null) {
                const val = active.value;
                if (start === end && start > 0) {
                  active.value = val.substring(0, start - 1) + val.substring(end);
                  active.setSelectionRange(start - 1, start - 1);
                } else if (start !== end) {
                  active.value = val.substring(0, start) + val.substring(end);
                  active.setSelectionRange(start, start);
                }
              }
            }
            active.dispatchEvent(new Event('input', { bubbles: true }));
            active.dispatchEvent(new Event('change', { bubbles: true }));
            return "success";
          }
          return "fail";
        })()
      ''');
      return result == 'success' || result == '"success"';
    } catch (_) {
      return false;
    }
  }
}

// Top-level Isolate Entry Point to run off the main UI thread
void _isolateEntry(_IsolateParams params) async {
  final fromMainPort = ReceivePort();
  params.mainSendPort.send(fromMainPort.sendPort);

  WebSocket? socket;
  bool isRunning = true;
  Timer? reconnectTimer;

  void connect() async {
    if (!isRunning) return;
    reconnectTimer?.cancel();

    // Convert HTTP URL to WS URL (connecting on the same port 8642)
    String wsUrl = params.serverUrl;
    wsUrl = wsUrl.replaceAll('http://', 'ws://').replaceAll('https://', 'wss://');

    final targetWs = '$wsUrl/ws?role=desktop&device_id=${params.deviceId}';

    try {
      socket = await WebSocket.connect(targetWs).timeout(const Duration(seconds: 5));
      
      socket!.listen(
        (message) {
          _handleIsolateMessage(message as String, params.mainSendPort);
        },
        onDone: () {
          if (isRunning) {
            reconnectTimer = Timer(const Duration(seconds: 5), connect);
          }
        },
        onError: (error) {
          if (isRunning) {
            reconnectTimer = Timer(const Duration(seconds: 5), connect);
          }
        },
        cancelOnError: true,
      );
    } catch (_) {
      if (isRunning) {
        reconnectTimer = Timer(const Duration(seconds: 5), connect);
      }
    }
  }

  fromMainPort.listen((msg) {
    if (msg == 'stop') {
      isRunning = false;
      reconnectTimer?.cancel();
      socket?.close();
      Isolate.current.kill();
    } else if (msg is Map<String, dynamic>) {
      final action = msg['action'] as String?;
      if (action == 'paste') {
        _simulatePaste();
      } else if (action == 'type_fallback') {
        final text = msg['text'] as String?;
        if (text != null) {
          _typeUnicode(text);
        }
      } else if (action == 'backspace_fallback') {
        _typeVirtualKey(VK_BACK);
      } else {
        socket?.add(jsonEncode(msg));
      }
    }
  });

  connect();
}

void _handleIsolateMessage(String raw, SendPort mainSendPort) {
  try {
    final data = jsonDecode(raw) as Map<String, dynamic>;
    final type = data['type'] as String?;

    switch (type) {
      case 'clipboard':
        final text = data['text'] as String?;
        if (text != null) {
          mainSendPort.send({'type': 'clipboard', 'text': text});
        }
        break;
      case 'request_clipboard':
        mainSendPort.send({'type': 'request_clipboard'});
        break;
      case 'move':
        final dx = (data['dx'] as num).toDouble();
        final dy = (data['dy'] as num).toDouble();
        _simulateRelativeMove(dx, dy);
        break;
      case 'click':
        final button = data['button'] as String?;
        _clickMouse(button ?? 'left');
        break;
      case 'scroll':
        final dy = (data['dy'] as num).toDouble();
        _scrollMouse(dy);
        break;
      case 'keyboard':
        final action = data['action'] as String?;
        if (action == 'type') {
          final text = data['text'] as String?;
          final useClipboard = data['use_clipboard'] as bool? ?? false;
          if (text != null) {
            if (useClipboard) {
              mainSendPort.send({'type': 'clipboard', 'text': text});
            } else {
              mainSendPort.send({'type': 'keyboard_type', 'text': text});
            }
          }
        } else if (action == 'key') {
          final key = data['key'] as String?;
          if (key == 'backspace') {
            mainSendPort.send({'type': 'keyboard_backspace'});
          } else if (key == 'enter') {
            _typeVirtualKey(VK_RETURN);
          }
        }
        break;
      case 'drag_start':
        _mouseDragStart();
        break;
      case 'drag_end':
        _mouseDragEnd();
        break;
      case 'system_action':
        final action = data['action'] as String?;
        if (action == 'lock') {
          LockWorkStation();
        }
        break;
      case 'media_key':
        final key = data['key'] as String?;
        if (key == 'volume_up') {
          _typeVirtualKey(VK_VOLUME_UP);
        } else if (key == 'volume_down') {
          _typeVirtualKey(VK_VOLUME_DOWN);
        } else if (key == 'volume_mute') {
          _typeVirtualKey(VK_VOLUME_MUTE);
        } else if (key == 'play_pause') {
          _typeVirtualKey(VK_MEDIA_PLAY_PAUSE);
        } else if (key == 'next') {
          _typeVirtualKey(VK_MEDIA_NEXT_TRACK);
        } else if (key == 'prev') {
          _typeVirtualKey(VK_MEDIA_PREV_TRACK);
        }
        break;
    }
  } catch (_) {}
}

// Windows OS Input Simulation inside Background Isolate
void _simulateRelativeMove(double dx, double dy) {
  // 1. Release any cursor clipping trap
  try {
    ClipCursor(nullptr);
  } catch (_) {}

  bool movedDirect = false;
  final point = calloc<POINT>();
  try {
    if (GetCursorPos(point) != 0) {
      final newX = point.ref.x + dx.round();
      final newY = point.ref.y + dy.round();

      // Move the global cursor
      if (SetCursorPos(newX, newY) != 0) {
        movedDirect = true;
      }

      // Also deliver a targeted WM_MOUSEMOVE message to the window under the target position
      // to bypass low-level hooks discarding global inputs
      final targetPoint = calloc<POINT>();
      try {
        targetPoint.ref.x = newX;
        targetPoint.ref.y = newY;
        final hwnd = WindowFromPoint(targetPoint.ref);
        if (hwnd != 0) {
          final clientPoint = calloc<POINT>();
          try {
            clientPoint.ref.x = newX;
            clientPoint.ref.y = newY;
            if (ScreenToClient(hwnd, clientPoint) != 0) {
              final lParam = (clientPoint.ref.y << 16) | (clientPoint.ref.x & 0xFFFF);
              PostMessage(hwnd, WM_MOUSEMOVE, 0, lParam);
              movedDirect = true;
            }
          } finally {
            free(clientPoint);
          }
        }
      } finally {
        free(targetPoint);
      }
    }
  } catch (_) {
  } finally {
    free(point);
  }

  if (!movedDirect) {
    final input = calloc<INPUT>();
    try {
      input.ref.type = INPUT_MOUSE;
      input.ref.mi.dx = dx.round();
      input.ref.mi.dy = dy.round();
      input.ref.mi.mouseData = 0;
      // MOUSEEVENTF_MOVE specifies relative mouse movement
      input.ref.mi.dwFlags = MOUSEEVENTF_MOVE;
      input.ref.mi.time = 0;
      input.ref.mi.dwExtraInfo = 0;

      SendInput(1, input, sizeOf<INPUT>());
    } finally {
      free(input);
    }
  }
}

void _clickMouse(String button) {
  bool clickedDirect = false;
  final point = calloc<POINT>();
  try {
    if (GetCursorPos(point) != 0) {
      final hwnd = WindowFromPoint(point.ref);
      if (hwnd != 0) {
        final clientPoint = calloc<POINT>();
        try {
          clientPoint.ref.x = point.ref.x;
          clientPoint.ref.y = point.ref.y;
          if (ScreenToClient(hwnd, clientPoint) != 0) {
            final lParam = (clientPoint.ref.y << 16) | (clientPoint.ref.x & 0xFFFF);
            if (button == 'left') {
              SendMessage(hwnd, WM_LBUTTONDOWN, 0x0001, lParam); // 0x0001 is MK_LBUTTON
              SendMessage(hwnd, WM_LBUTTONUP, 0, lParam);
              clickedDirect = true;
            } else if (button == 'right') {
              SendMessage(hwnd, WM_RBUTTONDOWN, 0x0002, lParam); // 0x0002 is MK_RBUTTON
              SendMessage(hwnd, WM_RBUTTONUP, 0, lParam);
              clickedDirect = true;
            }
          }
        } finally {
          free(clientPoint);
        }
      }
    }
  } catch (_) {
  } finally {
    free(point);
  }

  if (!clickedDirect) {
    final input = calloc<INPUT>();
    try {
      input.ref.type = INPUT_MOUSE;
      input.ref.mi.dx = 0;
      input.ref.mi.dy = 0;
      input.ref.mi.mouseData = 0;
      input.ref.mi.time = 0;
      input.ref.mi.dwExtraInfo = 0;

      if (button == 'left') {
        input.ref.mi.dwFlags = MOUSEEVENTF_LEFTDOWN;
        SendInput(1, input, sizeOf<INPUT>());
        input.ref.mi.dwFlags = MOUSEEVENTF_LEFTUP;
        SendInput(1, input, sizeOf<INPUT>());
      } else if (button == 'right') {
        input.ref.mi.dwFlags = MOUSEEVENTF_RIGHTDOWN;
        SendInput(1, input, sizeOf<INPUT>());
        input.ref.mi.dwFlags = MOUSEEVENTF_RIGHTUP;
        SendInput(1, input, sizeOf<INPUT>());
      }
    } finally {
      free(input);
    }
  }
}

void _scrollMouse(double dy) {
  final input = calloc<INPUT>();
  try {
    input.ref.type = INPUT_MOUSE;
    input.ref.mi.dx = 0;
    input.ref.mi.dy = 0;
    input.ref.mi.time = 0;
    input.ref.mi.dwExtraInfo = 0;
    input.ref.mi.dwFlags = MOUSEEVENTF_WHEEL;
    
    // Win32 MOUSEEVENTF_WHEEL expects WHEEL_DELTA (120) multiplied by scrolling amount
    // Invert the dy delta so that sliding down scrolls down.
    final scrollAmount = -(dy.round() * 40);
    input.ref.mi.mouseData = scrollAmount;

    SendInput(1, input, sizeOf<INPUT>());
  } finally {
    free(input);
  }
}

const int _keyeventfUnicode = 0x0004;

void _typeUnicode(String text) {
  final inputs = calloc<INPUT>(text.length * 2);
  try {
    for (int i = 0; i < text.length; i++) {
      final codeUnit = text.codeUnitAt(i);

      // Key down
      final idxDown = i * 2;
      inputs[idxDown].type = INPUT_KEYBOARD;
      inputs[idxDown].ki.wVk = 0;
      inputs[idxDown].ki.wScan = codeUnit;
      inputs[idxDown].ki.dwFlags = _keyeventfUnicode;
      inputs[idxDown].ki.time = 0;
      inputs[idxDown].ki.dwExtraInfo = 0;

      // Key up
      final idxUp = idxDown + 1;
      inputs[idxUp].type = INPUT_KEYBOARD;
      inputs[idxUp].ki.wVk = 0;
      inputs[idxUp].ki.wScan = codeUnit;
      inputs[idxUp].ki.dwFlags = _keyeventfUnicode | KEYEVENTF_KEYUP;
      inputs[idxUp].ki.time = 0;
      inputs[idxUp].ki.dwExtraInfo = 0;
    }
    SendInput(text.length * 2, inputs, sizeOf<INPUT>());
  } finally {
    free(inputs);
  }
}

void _typeVirtualKey(int vk) {
  final inputs = calloc<INPUT>(2);
  try {
    // Key down
    inputs[0].type = INPUT_KEYBOARD;
    inputs[0].ki.wVk = vk;
    inputs[0].ki.wScan = 0;
    inputs[0].ki.dwFlags = 0;
    inputs[0].ki.time = 0;
    inputs[0].ki.dwExtraInfo = 0;

    // Key up
    inputs[1].type = INPUT_KEYBOARD;
    inputs[1].ki.wVk = vk;
    inputs[1].ki.wScan = 0;
    inputs[1].ki.dwFlags = KEYEVENTF_KEYUP;
    inputs[1].ki.time = 0;
    inputs[1].ki.dwExtraInfo = 0;

    SendInput(2, inputs, sizeOf<INPUT>());
  } finally {
    free(inputs);
  }
}

void _mouseDragStart() {
  final input = calloc<INPUT>();
  try {
    input.ref.type = INPUT_MOUSE;
    input.ref.mi.dx = 0;
    input.ref.mi.dy = 0;
    input.ref.mi.mouseData = 0;
    input.ref.mi.dwFlags = MOUSEEVENTF_LEFTDOWN;
    input.ref.mi.time = 0;
    input.ref.mi.dwExtraInfo = 0;

    SendInput(1, input, sizeOf<INPUT>());
  } finally {
    free(input);
  }
}

void _mouseDragEnd() {
  final input = calloc<INPUT>();
  try {
    input.ref.type = INPUT_MOUSE;
    input.ref.mi.dx = 0;
    input.ref.mi.dy = 0;
    input.ref.mi.mouseData = 0;
    input.ref.mi.dwFlags = MOUSEEVENTF_LEFTUP;
    input.ref.mi.time = 0;
    input.ref.mi.dwExtraInfo = 0;

    SendInput(1, input, sizeOf<INPUT>());
  } finally {
    free(input);
  }
}

void _simulatePaste() {
  // 1. Dual-Injection: Try sending WM_PASTE message directly to the focused window control
  final threadInfo = calloc<GUITHREADINFO>();
  try {
    threadInfo.ref.cbSize = sizeOf<GUITHREADINFO>();
    if (GetGUIThreadInfo(0, threadInfo) != 0) {
      final hwndFocus = threadInfo.ref.hwndFocus;
      final hwndActive = threadInfo.ref.hwndActive;
      final targetHwnd = hwndFocus != 0 ? hwndFocus : hwndActive;
      if (targetHwnd != 0) {
        SendMessage(targetHwnd, WM_PASTE, 0, 0);
      }
    } else {
      final hwndForeground = GetForegroundWindow();
      if (hwndForeground != 0) {
        SendMessage(hwndForeground, WM_PASTE, 0, 0);
      }
    }
  } catch (_) {
    // Fail silently, fallback to keystroke simulation
  } finally {
    free(threadInfo);
  }

  // 2. Also simulate Ctrl+V keystrokes as a secondary global method in case WM_PASTE was ignored
  final inputs = calloc<INPUT>(4);
  try {
    inputs[0].type = INPUT_KEYBOARD;
    inputs[0].ki.wVk = VK_CONTROL;
    inputs[0].ki.wScan = 0;
    inputs[0].ki.dwFlags = 0;
    inputs[0].ki.time = 0;
    inputs[0].ki.dwExtraInfo = 0;

    inputs[1].type = INPUT_KEYBOARD;
    inputs[1].ki.wVk = 0x56; // V key
    inputs[1].ki.wScan = 0;
    inputs[1].ki.dwFlags = 0;
    inputs[1].ki.time = 0;
    inputs[1].ki.dwExtraInfo = 0;

    inputs[2].type = INPUT_KEYBOARD;
    inputs[2].ki.wVk = 0x56; // V key
    inputs[2].ki.wScan = 0;
    inputs[2].ki.dwFlags = KEYEVENTF_KEYUP;
    inputs[2].ki.time = 0;
    inputs[2].ki.dwExtraInfo = 0;

    inputs[3].type = INPUT_KEYBOARD;
    inputs[3].ki.wVk = VK_CONTROL;
    inputs[3].ki.wScan = 0;
    inputs[3].ki.dwFlags = KEYEVENTF_KEYUP;
    inputs[3].ki.time = 0;
    inputs[3].ki.dwExtraInfo = 0;

    SendInput(4, inputs, sizeOf<INPUT>());
  } finally {
    free(inputs);
  }
}
