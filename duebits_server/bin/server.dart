import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:crypto/crypto.dart';
import 'package:shelf/shelf.dart';
import 'package:shelf/shelf_io.dart' as io;
import 'package:shelf_router/shelf_router.dart';
import 'package:shelf_web_socket/shelf_web_socket.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

/// GZIP compression middleware — compresses JSON responses when client supports it
Middleware gzipEncoding() {
  return (Handler handler) {
    return (Request request) async {
      final response = await handler(request);
      final accept = request.headers['accept-encoding'] ?? '';
      if (!accept.contains('gzip')) return response;

      final contentType = response.headers['content-type'] ?? '';
      if (!contentType.contains('application/json')) return response;

      final body = await response.readAsString();
      final compressed = gzip.encode(utf8.encode(body));
      return Response(
        response.statusCode,
        body: compressed,
        headers: {
          ...response.headers,
          'Content-Encoding': 'gzip',
          'Content-Length': compressed.length.toString(),
        },
      );
    };
  };
}

// ══════════════════════════════════════════════════════════════════
//  DUEBITS Auth Server
//  Handles pairing, unlock requests, and approval between
//  Desktop app and Phone companion app.
// ══════════════════════════════════════════════════════════════════

/// Resolve path relative to the server executable's directory
String _binPath(String filename) {
  final scriptDir = File(Platform.script.toFilePath()).parent.path;
  return '$scriptDir${Platform.pathSeparator}$filename';
}

/// Persistent store — pairings survive server restarts via JSON file
class Store {
  // deviceId -> { sharedSecret, phoneId, pairedAt }
  static final Map<String, Map<String, dynamic>> pairings = {};

  // requestId -> { deviceId, timestamp, status, signature }
  static final Map<String, Map<String, dynamic>> unlockRequests = {};

  // commandId -> { deviceId, command, status, createdAt }
  static final Map<String, Map<String, dynamic>> remoteCommands = {};

  // deviceId -> sync JSON data
  static final Map<String, Map<String, dynamic>> syncData = {};

  static String get _pairingsFile => _binPath('pairings.json');
  static String get _syncDataFile => _binPath('sync_data.json');

  /// Load pairings from disk
  static void loadPairings() {
    final file = File(_pairingsFile);
    if (file.existsSync()) {
      try {
        final data = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
        pairings.clear();
        data.forEach((k, v) {
          pairings[k] = Map<String, dynamic>.from(v as Map);
        });
        print('[STORE] Loaded ${pairings.length} pairing(s) from disk');
      } catch (e) {
        print('[STORE] Error loading pairings: $e');
      }
    }
  }

  /// Save pairings to disk
  static void savePairings() {
    try {
      File(_pairingsFile).writeAsStringSync(jsonEncode(pairings));
    } catch (e) {
      print('[STORE] Error saving pairings: $e');
    }
  }

  /// Load sync data from disk
  static void loadSyncData() {
    final file = File(_syncDataFile);
    if (file.existsSync()) {
      try {
        final data = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
        syncData.clear();
        data.forEach((k, v) {
          syncData[k] = Map<String, dynamic>.from(v as Map);
        });
        print('[STORE] Loaded ${syncData.length} sync data record(s) from disk');
      } catch (e) {
        print('[STORE] Error loading sync data: $e');
      }
    }
  }

  /// Save sync data to disk
  static void saveSyncData() {
    try {
      File(_syncDataFile).writeAsStringSync(jsonEncode(syncData));
    } catch (e) {
      print('[STORE] Error saving sync data: $e');
    }
  }
}

/// Generate HMAC-SHA256 signature
String hmacSign(String data, String secret) {
  final key = utf8.encode(secret);
  final bytes = utf8.encode(data);
  return Hmac(sha256, key).convert(bytes).toString();
}

/// Verify timestamp is within 5 minutes
bool isTimestampValid(int timestamp) {
  final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
  return (now - timestamp).abs() < 300; // 5 minutes
}

// ─── Routes ──────────────────────────────────────────────────────

Router buildRouter() {
  final router = Router();

  // Health check
  router.get('/health', (Request req) {
    return Response.ok(
      jsonEncode({'status': 'ok', 'server': 'duebits-auth', 'version': '1.0.0'}),
      headers: {'Content-Type': 'application/json'},
    );
  });

  // Debug endpoint: see all store state
  router.get('/debug/state', (Request req) {
    return Response.ok(
      jsonEncode({
        'pairings': Store.pairings.map((k, v) => MapEntry(k, {
          'phone_id': v['phone_id'],
          'status': v['status'],
          'paired_at': v['paired_at'],
        })),
        'unlock_requests_count': Store.unlockRequests.length,
        'remote_commands': Store.remoteCommands,
      }),
      headers: {'Content-Type': 'application/json'},
    );
  });

  // ── PAIRING ────────────────────────────────────────────────────

  /// Desktop registers a pairing intent
  /// POST /pair/register
  /// Body: { "device_id": "...", "shared_secret": "..." }
  router.post('/pair/register', (Request req) async {
    final body = jsonDecode(await req.readAsString());
    final deviceId = body['device_id'] as String?;
    final sharedSecret = body['shared_secret'] as String?;

    if (deviceId == null || sharedSecret == null) {
      return Response(400,
          body: jsonEncode({'error': 'Missing device_id or shared_secret'}),
          headers: {'Content-Type': 'application/json'});
    }

    Store.pairings[deviceId] = {
      'shared_secret': sharedSecret,
      'phone_id': null,
      'paired_at': null,
      'status': 'pending',
    };
    Store.savePairings();

    print('[PAIR] Registered pairing for device: $deviceId');
    return Response.ok(
      jsonEncode({'status': 'pending', 'device_id': deviceId}),
      headers: {'Content-Type': 'application/json'},
    );
  });

  /// Phone completes pairing
  /// POST /pair/complete
  /// Body: { "device_id": "...", "phone_id": "...", "shared_secret": "...", "device_name": "...", "os": "...", "os_version": "..." }
  router.post('/pair/complete', (Request req) async {
    final body = jsonDecode(await req.readAsString());
    final deviceId = body['device_id'] as String?;
    final phoneId = body['phone_id'] as String?;
    final secret = body['shared_secret'] as String?;
    final deviceName = body['device_name'] as String? ?? 'Unknown Device';
    final os = body['os'] as String? ?? 'Unknown OS';
    final osVersion = body['os_version'] as String? ?? 'Unknown Version';

    if (deviceId == null || phoneId == null || secret == null) {
      return Response(400,
          body: jsonEncode({'error': 'Missing fields'}),
          headers: {'Content-Type': 'application/json'});
    }

    final pairing = Store.pairings[deviceId];
    if (pairing == null) {
      return Response(404,
          body: jsonEncode({'error': 'No pairing found for this device'}),
          headers: {'Content-Type': 'application/json'});
    }

    if (pairing['shared_secret'] != secret) {
      return Response(403,
          body: jsonEncode({'error': 'Secret mismatch'}),
          headers: {'Content-Type': 'application/json'});
    }

    final connectionInfo = req.context['shelf.io.connection_info'] as HttpConnectionInfo?;
    final clientIp = req.headers['x-forwarded-for'] ?? connectionInfo?.remoteAddress.address ?? 'unknown';

    pairing['phone_id'] = phoneId;
    pairing['paired_at'] = DateTime.now().toIso8601String();
    pairing['status'] = 'paired';
    pairing['device_name'] = deviceName;
    pairing['os'] = os;
    pairing['os_version'] = osVersion;
    pairing['client_ip'] = clientIp;
    Store.savePairings();

    print('[PAIR] Pairing complete: device=$deviceId phone=$phoneId device_name="$deviceName" os="$os ($osVersion)" IP=$clientIp');
    return Response.ok(
      jsonEncode({'status': 'paired', 'device_id': deviceId, 'phone_id': phoneId, 'client_ip': clientIp}),
      headers: {'Content-Type': 'application/json'},
    );
  });

  /// Check pairing status
  /// GET /pair/status?device_id=...
  router.get('/pair/status', (Request req) {
    final deviceId = req.url.queryParameters['device_id'];
    if (deviceId == null) {
      return Response(400,
          body: jsonEncode({'error': 'Missing device_id'}),
          headers: {'Content-Type': 'application/json'});
    }

    final pairing = Store.pairings[deviceId];
    if (pairing == null) {
      return Response(404,
          body: jsonEncode({'error': 'Not found'}),
          headers: {'Content-Type': 'application/json'});
    }

    return Response.ok(
      jsonEncode({
        'status': pairing['status'],
        'phone_id': pairing['phone_id'],
        'paired_at': pairing['paired_at'],
      }),
      headers: {'Content-Type': 'application/json'},
    );
  });

  // ── UNLOCK REQUESTS ────────────────────────────────────────────

  /// Desktop sends an unlock request
  /// POST /unlock-request
  /// Body: { "device_id": "...", "timestamp": 123456, "signature": "..." }
  router.post('/unlock-request', (Request req) async {
    final body = jsonDecode(await req.readAsString());
    final deviceId = body['device_id'] as String?;
    final timestamp = body['timestamp'] as int?;
    final signature = body['signature'] as String?;

    if (deviceId == null || timestamp == null || signature == null) {
      return Response(400,
          body: jsonEncode({'error': 'Missing fields'}),
          headers: {'Content-Type': 'application/json'});
    }

    // Verify device is paired
    final pairing = Store.pairings[deviceId];
    if (pairing == null || pairing['status'] != 'paired') {
      return Response(403,
          body: jsonEncode({'error': 'Device not paired'}),
          headers: {'Content-Type': 'application/json'});
    }

    // Verify timestamp freshness
    if (!isTimestampValid(timestamp)) {
      return Response(403,
          body: jsonEncode({'error': 'Timestamp expired'}),
          headers: {'Content-Type': 'application/json'});
    }

    // Verify desktop signature
    final expectedSig = hmacSign('$deviceId:$timestamp', pairing['shared_secret']);
    if (signature != expectedSig) {
      return Response(403,
          body: jsonEncode({'error': 'Invalid signature'}),
          headers: {'Content-Type': 'application/json'});
    }

    // Create unlock request
    final requestId = '${deviceId}_${DateTime.now().millisecondsSinceEpoch}';
    Store.unlockRequests[requestId] = {
      'device_id': deviceId,
      'timestamp': timestamp,
      'status': 'pending',
      'signature': null,
      'created_at': DateTime.now().toIso8601String(),
    };

    print('[UNLOCK] Request created: $requestId for device=$deviceId');
    return Response.ok(
      jsonEncode({'request_id': requestId, 'status': 'pending'}),
      headers: {'Content-Type': 'application/json'},
    );
  });

  /// Phone polls for pending unlock requests
  /// GET /unlock-request/pending?device_id=...
  router.get('/unlock-request/pending', (Request req) {
    final deviceId = req.url.queryParameters['device_id'];
    if (deviceId == null) {
      return Response(400,
          body: jsonEncode({'error': 'Missing device_id'}),
          headers: {'Content-Type': 'application/json'});
    }

    // Find pending requests for this device
    final pending = <Map<String, dynamic>>[];
    Store.unlockRequests.forEach((id, data) {
      if (data['device_id'] == deviceId && data['status'] == 'pending') {
        pending.add({
          'request_id': id,
          'device_id': data['device_id'],
          'timestamp': data['timestamp'],
          'created_at': data['created_at'],
        });
      }
    });

    return Response.ok(
      jsonEncode({'requests': pending}),
      headers: {'Content-Type': 'application/json'},
    );
  });

  /// Phone approves unlock request
  /// POST /unlock-request/approve
  /// Body: { "request_id": "...", "phone_id": "...", "signature": "..." }
  router.post('/unlock-request/approve', (Request req) async {
    final body = jsonDecode(await req.readAsString());
    final requestId = body['request_id'] as String?;
    final phoneId = body['phone_id'] as String?;
    final signature = body['signature'] as String?;

    if (requestId == null || phoneId == null || signature == null) {
      return Response(400,
          body: jsonEncode({'error': 'Missing fields'}),
          headers: {'Content-Type': 'application/json'});
    }

    final request = Store.unlockRequests[requestId];
    if (request == null) {
      return Response(404,
          body: jsonEncode({'error': 'Request not found'}),
          headers: {'Content-Type': 'application/json'});
    }

    // Verify phone is paired with this device
    final deviceId = request['device_id'] as String;
    final pairing = Store.pairings[deviceId];
    if (pairing == null || pairing['phone_id'] != phoneId) {
      return Response(403,
          body: jsonEncode({'error': 'Phone not authorized for this device'}),
          headers: {'Content-Type': 'application/json'});
    }

    // Verify phone's signature
    final expectedSig = hmacSign('$requestId:$phoneId:approve', pairing['shared_secret']);
    if (signature != expectedSig) {
      return Response(403,
          body: jsonEncode({'error': 'Invalid phone signature'}),
          headers: {'Content-Type': 'application/json'});
    }

    // Approve
    request['status'] = 'approved';
    request['signature'] = signature;
    request['approved_at'] = DateTime.now().toIso8601String();

    print('[UNLOCK] Approved: $requestId by phone=$phoneId');
    return Response.ok(
      jsonEncode({'status': 'approved', 'request_id': requestId}),
      headers: {'Content-Type': 'application/json'},
    );
  });

  /// Desktop checks unlock status
  /// GET /unlock-request/status?request_id=...
  router.get('/unlock-request/status', (Request req) {
    final requestId = req.url.queryParameters['request_id'];
    if (requestId == null) {
      return Response(400,
          body: jsonEncode({'error': 'Missing request_id'}),
          headers: {'Content-Type': 'application/json'});
    }

    final request = Store.unlockRequests[requestId];
    if (request == null) {
      return Response(404,
          body: jsonEncode({'error': 'Not found'}),
          headers: {'Content-Type': 'application/json'});
    }

    return Response.ok(
      jsonEncode({
        'status': request['status'],
        'signature': request['signature'],
        'approved_at': request['approved_at'],
      }),
      headers: {'Content-Type': 'application/json'},
    );
  });

  /// Phone denies unlock request
  /// POST /unlock-request/deny
  /// Body: { "request_id": "...", "phone_id": "..." }
  router.post('/unlock-request/deny', (Request req) async {
    final body = jsonDecode(await req.readAsString());
    final requestId = body['request_id'] as String?;
    final phoneId = body['phone_id'] as String?;

    if (requestId == null || phoneId == null) {
      return Response(400,
          body: jsonEncode({'error': 'Missing fields'}),
          headers: {'Content-Type': 'application/json'});
    }

    final request = Store.unlockRequests[requestId];
    if (request == null) {
      return Response(404,
          body: jsonEncode({'error': 'Request not found'}),
          headers: {'Content-Type': 'application/json'});
    }

    final deviceId = request['device_id'] as String;
    final pairing = Store.pairings[deviceId];
    if (pairing == null || pairing['phone_id'] != phoneId) {
      return Response(403,
          body: jsonEncode({'error': 'Phone not authorized'}),
          headers: {'Content-Type': 'application/json'});
    }

    request['status'] = 'denied';
    request['denied_at'] = DateTime.now().toIso8601String();

    print('[UNLOCK] Denied: $requestId by phone=$phoneId');
    return Response.ok(
      jsonEncode({'status': 'denied', 'request_id': requestId}),
      headers: {'Content-Type': 'application/json'},
    );
  });

  // ── UNPAIR ─────────────────────────────────────────────────────

  /// Remove pairing
  /// DELETE /pair?device_id=...
  router.delete('/pair', (Request req) {
    final deviceId = req.url.queryParameters['device_id'];
    if (deviceId == null) {
      return Response(400,
          body: jsonEncode({'error': 'Missing device_id'}),
          headers: {'Content-Type': 'application/json'});
    }

    Store.pairings.remove(deviceId);
    Store.savePairings();
    // Clean up any unlock requests
    Store.unlockRequests.removeWhere((_, v) => v['device_id'] == deviceId);

    print('[PAIR] Removed pairing for device=$deviceId');
    return Response.ok(
      jsonEncode({'status': 'removed'}),
      headers: {'Content-Type': 'application/json'},
    );
  });

  // ── REMOTE COMMANDS ────────────────────────────────────────────

  /// Phone sends a remote command to desktop
  /// POST /remote/command
  /// Body: { "device_id": "...", "phone_id": "...", "command": "lock|minimize" }
  router.post('/remote/command', (Request req) async {
    final body = jsonDecode(await req.readAsString());
    final deviceId = body['device_id'] as String?;
    final phoneId = body['phone_id'] as String?;
    final command = body['command'] as String?;

    if (deviceId == null || phoneId == null || command == null) {
      return Response(400,
          body: jsonEncode({'error': 'Missing fields'}),
          headers: {'Content-Type': 'application/json'});
    }

    // Verify phone is paired with this device
    final pairing = Store.pairings[deviceId];
    if (pairing == null || pairing['phone_id'] != phoneId) {
      return Response(403,
          body: jsonEncode({'error': 'Phone not authorized'}),
          headers: {'Content-Type': 'application/json'});
    }

    // Validate command
    const allowedCommands = ['lock', 'minimize'];
    if (!allowedCommands.contains(command)) {
      return Response(400,
          body: jsonEncode({'error': 'Invalid command. Allowed: $allowedCommands'}),
          headers: {'Content-Type': 'application/json'});
    }

    final commandId = 'cmd_${DateTime.now().millisecondsSinceEpoch}';
    Store.remoteCommands[commandId] = {
      'device_id': deviceId,
      'phone_id': phoneId,
      'command': command,
      'status': 'pending',
      'created_at': DateTime.now().toIso8601String(),
    };

    print('[REMOTE] Command "$command" from phone=$phoneId for device=$deviceId');
    return Response.ok(
      jsonEncode({'command_id': commandId, 'status': 'pending'}),
      headers: {'Content-Type': 'application/json'},
    );
  });

  /// Desktop polls for pending remote commands
  /// GET /remote/command/pending?device_id=...
  router.get('/remote/command/pending', (Request req) {
    final deviceId = req.url.queryParameters['device_id'];
    if (deviceId == null) {
      return Response(400,
          body: jsonEncode({'error': 'Missing device_id'}),
          headers: {'Content-Type': 'application/json'});
    }

    final pending = <Map<String, dynamic>>[];
    Store.remoteCommands.forEach((id, data) {
      if (data['device_id'] == deviceId && data['status'] == 'pending') {
        pending.add({
          'command_id': id,
          'command': data['command'],
          'created_at': data['created_at'],
        });
      }
    });

    return Response.ok(
      jsonEncode({'commands': pending}),
      headers: {'Content-Type': 'application/json'},
    );
  });

  /// Desktop acknowledges command execution
  /// POST /remote/command/ack
  /// Body: { "command_id": "..." }
  router.post('/remote/command/ack', (Request req) async {
    final body = jsonDecode(await req.readAsString());
    final commandId = body['command_id'] as String?;

    if (commandId == null) {
      return Response(400,
          body: jsonEncode({'error': 'Missing command_id'}),
          headers: {'Content-Type': 'application/json'});
    }

    final cmd = Store.remoteCommands[commandId];
    if (cmd == null) {
      return Response(404,
          body: jsonEncode({'error': 'Command not found'}),
          headers: {'Content-Type': 'application/json'});
    }

    cmd['status'] = 'executed';
    cmd['executed_at'] = DateTime.now().toIso8601String();

    print('[REMOTE] Executed: $commandId');
    return Response.ok(
      jsonEncode({'status': 'executed'}),
      headers: {'Content-Type': 'application/json'},
    );
  });

  // ── APK (ANDROID PHONE) OTA UPDATE ─────────────────────────────

  /// Check latest Android app version
  /// GET /app/version
  router.get('/app/version', (Request req) {
    final jsonFile = File(_binPath('app_version.json'));
    if (jsonFile.existsSync()) {
      try {
        final data = jsonDecode(jsonFile.readAsStringSync());
        return Response.ok(
          jsonEncode(data),
          headers: {'Content-Type': 'application/json'},
        );
      } catch (_) {}
    }

    final versionFile = File(_binPath('version.txt'));
    if (!versionFile.existsSync()) {
      return Response.ok(
        jsonEncode({'version': '0.0.0', 'build': 0, 'changelog': 'Initial release'}),
        headers: {'Content-Type': 'application/json'},
      );
    }
    final content = versionFile.readAsStringSync().trim();
    final lines = content.split('\n');
    final versionHeader = lines.isNotEmpty ? lines[0].trim() : '0.0.0+0';
    final changelog = lines.length > 1 ? lines.sublist(1).join('\n').trim() : '• Performance improvements and bug fixes';

    final parts = versionHeader.split('+');
    final version = parts[0];
    final build = parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0;

    final apkFile = File(_binPath('duebits_phone.apk'));
    final sizeBytes = apkFile.existsSync() ? apkFile.lengthSync() : 0;

    return Response.ok(
      jsonEncode({
        'version': version,
        'build': build,
        'changelog': changelog,
        'size_bytes': sizeBytes,
      }),
      headers: {'Content-Type': 'application/json'},
    );
  });

  /// Download latest APK
  /// GET /app/download
  router.get('/app/download', (Request req) {
    final apkFile = File(_binPath('duebits_phone.apk'));
    if (!apkFile.existsSync()) {
      return Response(404,
          body: jsonEncode({'error': 'No APK available'}),
          headers: {'Content-Type': 'application/json'});
    }
    return Response.ok(
      apkFile.openRead(),
      headers: {
        'Content-Type': 'application/vnd.android.package-archive',
        'Content-Disposition': 'attachment; filename="duebits_phone.apk"',
        'Content-Length': apkFile.lengthSync().toString(),
      },
    );
  });

  // ── DESKTOP (WINDOWS) OTA UPDATE ────────────────────────────────

  /// Check latest Desktop version
  /// GET /desktop/version
  router.get('/desktop/version', (Request req) {
    final jsonFile = File(_binPath('desktop_version.json'));
    if (jsonFile.existsSync()) {
      try {
        final data = jsonDecode(jsonFile.readAsStringSync());
        return Response.ok(
          jsonEncode(data),
          headers: {'Content-Type': 'application/json'},
        );
      } catch (_) {}
    }

    final txtFile = File(_binPath('desktop_version.txt'));
    if (!txtFile.existsSync()) {
      return Response.ok(
        jsonEncode({
          'version': '0.0.0',
          'build': 0,
          'changelog': 'Initial release',
        }),
        headers: {'Content-Type': 'application/json'},
      );
    }

    final content = txtFile.readAsStringSync().trim();
    final lines = content.split('\n');
    final versionHeader = lines.isNotEmpty ? lines[0].trim() : '0.0.0+0';
    final changelog = lines.length > 1 ? lines.sublist(1).join('\n').trim() : 'General improvements & bug fixes';

    final parts = versionHeader.split('+');
    final version = parts[0];
    final build = parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0;

    final zipFile = File(_binPath('duebits_windows.zip'));
    final sizeBytes = zipFile.existsSync() ? zipFile.lengthSync() : 0;

    return Response.ok(
      jsonEncode({
        'version': version,
        'build': build,
        'changelog': changelog,
        'size_bytes': sizeBytes,
      }),
      headers: {'Content-Type': 'application/json'},
    );
  });

  /// Download latest Desktop release zip
  /// GET /desktop/download
  router.get('/desktop/download', (Request req) {
    final zipFile = File(_binPath('duebits_windows.zip'));
    if (!zipFile.existsSync()) {
      return Response(404,
          body: jsonEncode({'error': 'No desktop update package available'}),
          headers: {'Content-Type': 'application/json'});
    }
    return Response.ok(
      zipFile.openRead(),
      headers: {
        'Content-Type': 'application/zip',
        'Content-Disposition': 'attachment; filename="duebits_windows.zip"',
        'Content-Length': zipFile.lengthSync().toString(),
        'Accept-Ranges': 'bytes',
      },
    );
  });

  // ── DATA SYNCHRONIZATION ───────────────────────────────────────

  /// POST /sync/upload
  router.post('/sync/upload', (Request req) async {
    try {
      final body = jsonDecode(await req.readAsString());
      final deviceId = body['device_id'] as String?;
      if (deviceId == null) {
        return Response(400,
            body: jsonEncode({'error': 'Missing device_id'}),
            headers: {'Content-Type': 'application/json'});
      }

      // Verify device is paired
      final pairing = Store.pairings[deviceId];
      if (pairing == null || pairing['status'] != 'paired') {
        return Response(403,
            body: jsonEncode({'error': 'Device not paired'}),
            headers: {'Content-Type': 'application/json'});
      }

      // Save sync data
      Store.syncData[deviceId] = Map<String, dynamic>.from(body);
      Store.saveSyncData();

      final connectionInfo = req.context['shelf.io.connection_info'] as HttpConnectionInfo?;
      final clientIp = req.headers['x-forwarded-for'] ?? connectionInfo?.remoteAddress.address ?? 'unknown';

      print('[SYNC] Data uploaded for device=$deviceId IP=$clientIp');
      return Response.ok(
        jsonEncode({'status': 'synced'}),
        headers: {'Content-Type': 'application/json'},
      );
    } catch (e) {
      return Response(500,
          body: jsonEncode({'error': e.toString()}),
          headers: {'Content-Type': 'application/json'});
    }
  });

  /// GET /sync/download
  router.get('/sync/download', (Request req) {
    final deviceId = req.url.queryParameters['device_id'];
    if (deviceId == null) {
      return Response(400,
          body: jsonEncode({'error': 'Missing device_id'}),
          headers: {'Content-Type': 'application/json'});
    }

    // Verify device is paired
    final pairing = Store.pairings[deviceId];
    if (pairing == null || pairing['status'] != 'paired') {
      return Response(403,
          body: jsonEncode({'error': 'Device not paired'}),
          headers: {'Content-Type': 'application/json'});
    }

    final data = Store.syncData[deviceId] ?? <String, dynamic>{};
    final connectionInfo = req.context['shelf.io.connection_info'] as HttpConnectionInfo?;
    final clientIp = req.headers['x-forwarded-for'] ?? connectionInfo?.remoteAddress.address ?? 'unknown';
    print('[SYNC] Data downloaded for device=$deviceId IP=$clientIp');
    return Response.ok(
      jsonEncode(data),
      headers: {'Content-Type': 'application/json'},
    );
  });

  // WebSocket upgrade endpoint for remote trackpad (routed on port 8642)
  router.get('/ws', (Request request) {
    final role = request.url.queryParameters['role'];
    final deviceId = request.url.queryParameters['device_id'];
    
    if (role == null || deviceId == null || (role != 'phone' && role != 'desktop')) {
      return Response(400,
          body: jsonEncode({'error': 'Invalid query parameters'}),
          headers: {'Content-Type': 'application/json'});
    }
    
    final pairing = Store.pairings[deviceId];
    if (pairing == null || pairing['status'] != 'paired') {
      return Response(403,
          body: jsonEncode({'error': 'Device not paired'}),
          headers: {'Content-Type': 'application/json'});
    }
    
    return webSocketHandler((WebSocketChannel socket) {
      WebSocketBroker.addClient(socket, role, deviceId);
    })(request);
  });

  return router;
}

// ─── CORS middleware ─────────────────────────────────────────────
Middleware corsHeaders() {
  return (Handler handler) {
    return (Request request) async {
      if (request.method == 'OPTIONS') {
        return Response.ok('', headers: {
          'Access-Control-Allow-Origin': '*',
          'Access-Control-Allow-Methods': 'GET, POST, DELETE, OPTIONS',
          'Access-Control-Allow-Headers': 'Content-Type, Authorization',
          'Connection': 'keep-alive',
        });
      }
      final response = await handler(request);
      return response.change(headers: {
        'Access-Control-Allow-Origin': '*',
        'Access-Control-Allow-Methods': 'GET, POST, DELETE, OPTIONS',
        'Access-Control-Allow-Headers': 'Content-Type, Authorization',
        'Connection': 'keep-alive',
      });
    };
  };
}

// ─── WebSocket Broker for Remote Trackpad ──────────────────────────
class WebSocketBroker {
  static final Map<String, WebSocketChannel> phones = {};
  static final Map<String, WebSocketChannel> desktops = {};

  static void addClient(WebSocketChannel socket, String role, String deviceId) {
    if (role == 'phone') {
      phones[deviceId]?.sink.close();
      phones[deviceId] = socket;
      print('[WS] Phone connected for device: $deviceId');
    } else if (role == 'desktop') {
      desktops[deviceId]?.sink.close();
      desktops[deviceId] = socket;
      print('[WS] Desktop connected for device: $deviceId');
    }

    socket.stream.listen(
      (message) {
        if (role == 'phone') {
          // Forward message to matching desktop WebSocket
          final desktopSocket = desktops[deviceId];
          desktopSocket?.sink.add(message);
        } else if (role == 'desktop') {
          // Forward message to matching phone WebSocket
          final phoneSocket = phones[deviceId];
          phoneSocket?.sink.add(message);
        }
      },
      onDone: () {
        if (role == 'phone') {
          if (phones[deviceId] == socket) phones.remove(deviceId);
          print('[WS] Phone disconnected for device: $deviceId');
        } else if (role == 'desktop') {
          if (desktops[deviceId] == socket) desktops.remove(deviceId);
          print('[WS] Desktop disconnected for device: $deviceId');
        }
      },
      onError: (e) {
        print('[WS] Socket error ($role, device=$deviceId): $e');
      },
    );
  }
}

// ─── Main ────────────────────────────────────────────────────────
void main() async {
  // Load persisted pairings from disk
  Store.loadPairings();
  Store.loadSyncData();

  final router = buildRouter();

  final handler = const Pipeline()
      .addMiddleware(logRequests())
      .addMiddleware(corsHeaders())
      .addMiddleware(gzipEncoding())
      .addHandler(router.call);

  // Get local IP for display
  final interfaces = await NetworkInterface.list(type: InternetAddressType.IPv4);
  String localIp = 'localhost';
  for (final iface in interfaces) {
    for (final addr in iface.addresses) {
      if (!addr.isLoopback) {
        localIp = addr.address;
        break;
      }
    }
  }

  final port = 8642;
  final server = await io.serve(handler, '0.0.0.0', port);

  print('');
  print('╔══════════════════════════════════════════════════╗');
  print('║      DUEBITS Auth Server v1.0.0                 ║');
  print('╠══════════════════════════════════════════════════╣');
  print('║  Running on:                                    ║');
  print('║    Local:   http://localhost:$port              ║');
  print('║    Network: http://$localIp:$port          ║');
  print('║                                                 ║');
  print('║  Endpoints:                                     ║');
  print('║    POST /pair/register                          ║');
  print('║    POST /pair/complete                          ║');
  print('║    GET  /pair/status                            ║');
  print('║    POST /unlock-request                         ║');
  print('║    GET  /unlock-request/pending                 ║');
  print('║    POST /unlock-request/approve                 ║');
  print('║    GET  /unlock-request/status                  ║');
  print('║    DELETE /pair                                 ║');
  print('╚══════════════════════════════════════════════════╝');
  print('');
}
