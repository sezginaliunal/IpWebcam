import 'dart:io';
import 'dart:convert';

// ─── Models ───────────────────────────────────────────────────────────────────

enum MessageType {
  registerCamera,
  watchCamera,
  offer,
  answer,
  ice,
  viewerJoin,
  viewerLeave,
  cameraDisconnected,
  heartbeat,
  unknown;

  static MessageType fromString(String value) => switch (value) {
    'register_camera' => registerCamera,
    'watch_camera' => watchCamera,
    'offer' => offer,
    'answer' => answer,
    'ice' => ice,
    'viewer_join' => viewerJoin,
    'viewer_leave' => viewerLeave,
    'camera_disconnected' => cameraDisconnected,
    'heartbeat' => heartbeat,
    _ => unknown,
  };

  String get value => switch (this) {
    registerCamera => 'register_camera',
    watchCamera => 'watch_camera',
    offer => 'offer',
    answer => 'answer',
    ice => 'ice',
    viewerJoin => 'viewer_join',
    viewerLeave => 'viewer_leave',
    cameraDisconnected => 'camera_disconnected',
    heartbeat => 'heartbeat',
    unknown => 'unknown',
  };
}

sealed class SignalingMessage {
  const SignalingMessage();

  static SignalingMessage fromJson(Map<String, dynamic> json) {
    final type = MessageType.fromString(json['type'] as String? ?? '');
    return switch (type) {
      MessageType.registerCamera => RegisterCameraMessage(
        cameraId: json['cameraId'] as String,
      ),
      MessageType.watchCamera => WatchCameraMessage(
        cameraId: json['cameraId'] as String,
      ),
      MessageType.offer => OfferMessage(
        cameraId: json['cameraId'] as String,
        sdp: json['sdp'] as String,
      ),
      MessageType.answer => AnswerMessage(
        cameraId: json['cameraId'] as String,
        sdp: json['sdp'] as String,
      ),
      MessageType.ice => IceMessage(
        cameraId: json['cameraId'] as String,
        candidate: json['candidate'] as Map<String, dynamic>,
      ),
      MessageType.heartbeat => HeartbeatMessage(
        cameraId: json['cameraId'] as String? ?? '',
      ),
      _ => UnknownMessage(),
    };
  }
}

final class RegisterCameraMessage extends SignalingMessage {
  final String cameraId;
  const RegisterCameraMessage({required this.cameraId});
}

final class WatchCameraMessage extends SignalingMessage {
  final String cameraId;
  const WatchCameraMessage({required this.cameraId});
}

final class OfferMessage extends SignalingMessage {
  final String cameraId;
  final String sdp;
  const OfferMessage({required this.cameraId, required this.sdp});
}

final class AnswerMessage extends SignalingMessage {
  final String cameraId;
  final String sdp;
  const AnswerMessage({required this.cameraId, required this.sdp});
}

final class IceMessage extends SignalingMessage {
  final String cameraId;
  final Map<String, dynamic> candidate;
  const IceMessage({required this.cameraId, required this.candidate});
}

final class HeartbeatMessage extends SignalingMessage {
  final String cameraId;
  const HeartbeatMessage({required this.cameraId});
}

final class UnknownMessage extends SignalingMessage {
  const UnknownMessage();
}

// ─── Session Model ─────────────────────────────────────────────────────────────

final class CameraSession {
  final String id;
  final WebSocket socket;
  final DateTime connectedAt;
  int viewerCount;

  CameraSession({
    required this.id,
    required this.socket,
    required this.connectedAt,
    this.viewerCount = 0,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'connectedAt': connectedAt.toIso8601String(),
    'viewerCount': viewerCount,
  };
}

// ─── Repository Interface ──────────────────────────────────────────────────────

abstract interface class ISessionRepository {
  void registerCamera(String id, WebSocket socket);
  void removeCamera(WebSocket socket);
  void addViewer(String cameraId, WebSocket socket);
  void removeViewer(WebSocket socket);
  CameraSession? getCamera(String id);
  Set<WebSocket> getViewers(String cameraId);
  List<Map<String, dynamic>> getCameraList();
}

// ─── Repository Implementation ─────────────────────────────────────────────────

final class SessionRepository implements ISessionRepository {
  final _cameras = <String, CameraSession>{};
  final _viewers = <String, Set<WebSocket>>{};

  @override
  void registerCamera(String id, WebSocket socket) {
    _cameras[id] = CameraSession(
      id: id,
      socket: socket,
      connectedAt: DateTime.now(),
    );
    _viewers[id] ??= {};
    print('[${_timestamp()}] 📷 Camera registered: $id');
  }

  @override
  void removeCamera(WebSocket socket) {
    final entry = _cameras.entries
        .where((e) => e.value.socket == socket)
        .firstOrNull;
    if (entry != null) {
      final id = entry.key;
      _cameras.remove(id);
      // Notify all viewers
      for (final viewer in _viewers[id] ?? {}) {
        _safeSend(
          viewer,
          jsonEncode({'type': MessageType.cameraDisconnected.value}),
        );
      }
      _viewers.remove(id);
      print('[${_timestamp()}] 📷 Camera disconnected: $id');
    }
  }

  @override
  void addViewer(String cameraId, WebSocket socket) {
    _viewers[cameraId] ??= {};
    _viewers[cameraId]!.add(socket);
    final cam = _cameras[cameraId];
    if (cam != null) {
      cam.viewerCount = _viewers[cameraId]!.length;
    }
    print(
      '[${_timestamp()}] 👁️  Viewer added to: $cameraId (total: ${_viewers[cameraId]!.length})',
    );
  }

  @override
  void removeViewer(WebSocket socket) {
    for (final entry in _viewers.entries) {
      if (entry.value.remove(socket)) {
        final cam = _cameras[entry.key];
        if (cam != null) {
          cam.viewerCount = entry.value.length;
        }
        print('[${_timestamp()}] 👁️  Viewer removed from: ${entry.key}');
      }
    }
  }

  @override
  CameraSession? getCamera(String id) => _cameras[id];

  @override
  Set<WebSocket> getViewers(String cameraId) => _viewers[cameraId] ?? {};

  @override
  List<Map<String, dynamic>> getCameraList() =>
      _cameras.values.map((c) => c.toJson()).toList();

  void _safeSend(WebSocket socket, String message) {
    try {
      socket.add(message);
    } catch (_) {}
  }

  String _timestamp() => DateTime.now().toIso8601String().substring(11, 19);
}

// ─── Signal Handler ────────────────────────────────────────────────────────────

final class SignalingHandler {
  final ISessionRepository _repo;

  SignalingHandler(this._repo);

  void handle(WebSocket socket, String rawMessage) {
    try {
      final json = jsonDecode(rawMessage) as Map<String, dynamic>;
      final message = SignalingMessage.fromJson(json);

      switch (message) {
        case RegisterCameraMessage(:final cameraId):
          _repo.registerCamera(cameraId, socket);

        case WatchCameraMessage(:final cameraId):
          _repo.addViewer(cameraId, socket);
          final camera = _repo.getCamera(cameraId);
          camera?.socket.add(
            jsonEncode({'type': MessageType.viewerJoin.value}),
          );

        case OfferMessage(:final cameraId, :final sdp):
          final camera = _repo.getCamera(cameraId);
          if (camera != null && socket != camera.socket) {
            camera.socket.add(rawMessage);
          }
          for (final v in _repo.getViewers(cameraId)) {
            if (v != socket) v.add(rawMessage);
          }

        case AnswerMessage(:final cameraId):
          final camera = _repo.getCamera(cameraId);
          if (camera != null) camera.socket.add(rawMessage);
          for (final v in _repo.getViewers(cameraId)) {
            if (v != socket) v.add(rawMessage);
          }

        case IceMessage(:final cameraId):
          final camera = _repo.getCamera(cameraId);
          if (camera != null && socket != camera.socket) {
            camera.socket.add(rawMessage);
          }
          for (final v in _repo.getViewers(cameraId)) {
            if (v != socket) v.add(rawMessage);
          }

        case HeartbeatMessage():
          socket.add(jsonEncode({'type': 'heartbeat_ack'}));

        case UnknownMessage():
          print('[WARN] Unknown message: $rawMessage');
      }
    } catch (e) {
      print('[ERROR] Failed to handle message: $e');
    }
  }

  void handleDisconnect(WebSocket socket) {
    _repo.removeCamera(socket);
    _repo.removeViewer(socket);
  }
}

// ─── Server ────────────────────────────────────────────────────────────────────

final class IPCameraServer {
  final ISessionRepository _repo;
  late final SignalingHandler _handler;

  IPCameraServer(this._repo) {
    _handler = SignalingHandler(_repo);
  }

  Future<void> start({int port = 8080}) async {
    final server = await HttpServer.bind(InternetAddress.anyIPv4, port);
    print('🚀 IP Camera Server running on port $port');

    await for (final request in server) {
      _addCorsHeaders(request.response);

      if (request.method == 'OPTIONS') {
        request.response
          ..statusCode = HttpStatus.ok
          ..close();
        continue;
      }

      switch (request.uri.path) {
        case '/cameras':
          await _handleCameraList(request);
        case '/ws':
          await _handleWebSocket(request);
        case '/health':
          await _handleHealth(request);
        default:
          request.response
            ..statusCode = HttpStatus.notFound
            ..write('Not found')
            ..close();
      }
    }
  }

  void _addCorsHeaders(HttpResponse response) {
    response.headers
      ..add('Access-Control-Allow-Origin', '*')
      ..add('Access-Control-Allow-Methods', 'GET, POST, OPTIONS')
      ..add('Access-Control-Allow-Headers', '*');
  }

  Future<void> _handleCameraList(HttpRequest request) async {
    final cameras = _repo.getCameraList();
    request.response
      ..headers.contentType = ContentType.json
      ..write(jsonEncode({'cameras': cameras, 'count': cameras.length}))
      ..close();
  }

  Future<void> _handleHealth(HttpRequest request) async {
    request.response
      ..headers.contentType = ContentType.json
      ..write(
        jsonEncode({
          'status': 'ok',
          'timestamp': DateTime.now().toIso8601String(),
        }),
      )
      ..close();
  }

  Future<void> _handleWebSocket(HttpRequest request) async {
    if (!WebSocketTransformer.isUpgradeRequest(request)) {
      request.response
        ..statusCode = HttpStatus.badRequest
        ..write('WebSocket upgrade required')
        ..close();
      return;
    }

    final socket = await WebSocketTransformer.upgrade(request);

    socket.listen(
      (message) {
        if (message is String) {
          _handler.handle(socket, message);
        }
      },
      onDone: () => _handler.handleDisconnect(socket),
      onError: (e) {
        print('[ERROR] WebSocket error: $e');
        _handler.handleDisconnect(socket);
      },
      cancelOnError: false,
    );
  }
}

// ─── Entry Point ───────────────────────────────────────────────────────────────

void main() async {
  final repo = SessionRepository();
  final server = IPCameraServer(repo);
  await server.start(port: 8080);
}
