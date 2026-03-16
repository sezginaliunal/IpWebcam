import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:web_socket_channel/io.dart';
import '../../core/constants/app_constants.dart';
import '../../domain/entities/camera_entities.dart';
import '../models/camera_models.dart';

// ─── WebSocket DataSource ──────────────────────────────────────────────────────

abstract interface class IWebSocketDataSource {
  Future<void> connect(String url);
  void send(Map<String, dynamic> json);
  void disconnect();
  Stream<String> get rawMessages;
  Stream<ConnectionStatus> get statusStream;
}

final class WebSocketDataSource implements IWebSocketDataSource {
  IOWebSocketChannel? _channel;
  final _messageController = StreamController<String>.broadcast();
  final _statusController =
      StreamController<ConnectionStatus>.broadcast();
  Timer? _heartbeatTimer;
  Timer? _reconnectTimer;
  String? _lastUrl;
  int _reconnectAttempts = 0;

  @override
  Stream<String> get rawMessages => _messageController.stream;

  @override
  Stream<ConnectionStatus> get statusStream => _statusController.stream;

  @override
  Future<void> connect(String url) async {
    _lastUrl = url;
    _reconnectAttempts = 0;
    await _doConnect(url);
  }

  Future<void> _doConnect(String url) async {
    try {
      _statusController.add(ConnectionStatus.connecting);
      _channel = IOWebSocketChannel.connect(
        Uri.parse(url),
        pingInterval: const Duration(seconds: 10),
      );

      // Wait for connection
      await _channel!.ready;

      _statusController.add(ConnectionStatus.connected);
      _reconnectAttempts = 0;

      _channel!.stream.listen(
        (message) {
          if (message is String) {
            _messageController.add(message);
          }
        },
        onDone: _handleDisconnect,
        onError: (e) {
          _statusController.add(ConnectionStatus.error);
          _handleDisconnect();
        },
        cancelOnError: false,
      );

      _startHeartbeat();
    } catch (e) {
      _statusController.add(ConnectionStatus.error);
      _scheduleReconnect();
    }
  }

  void _handleDisconnect() {
    _heartbeatTimer?.cancel();
    _statusController.add(ConnectionStatus.disconnected);
    _scheduleReconnect();
  }

  void _scheduleReconnect() {
    if (_reconnectAttempts >= AppConstants.maxReconnectAttempts) return;
    if (_lastUrl == null) return;

    _reconnectAttempts++;
    _statusController.add(ConnectionStatus.reconnecting);

    _reconnectTimer?.cancel();
    _reconnectTimer = Timer(
      Duration(
          milliseconds: AppConstants.reconnectDelayMs * _reconnectAttempts),
      () => _doConnect(_lastUrl!),
    );
  }

  void _startHeartbeat() {
    _heartbeatTimer?.cancel();
    _heartbeatTimer = Timer.periodic(
      const Duration(milliseconds: AppConstants.heartbeatIntervalMs),
      (_) => send({'type': 'heartbeat'}),
    );
  }

  @override
  void send(Map<String, dynamic> json) {
    try {
      _channel?.sink.add(jsonEncode(json));
    } catch (_) {}
  }

  @override
  void disconnect() {
    _heartbeatTimer?.cancel();
    _reconnectTimer?.cancel();
    _lastUrl = null;
    _channel?.sink.close(WebSocketStatus.normalClosure);
    _statusController.add(ConnectionStatus.disconnected);
  }

  void dispose() {
    disconnect();
    _messageController.close();
    _statusController.close();
  }
}

// ─── Camera DataSource ────────────────────────────────────────────────────────

abstract interface class ICameraDataSource {
  Future<void> initialize(CameraConfig config);
  Future<void> dispose();
  Future<void> switchFacing();
  MediaStream? get stream;
  RTCVideoRenderer get renderer;
}

final class CameraDataSource implements ICameraDataSource {
  final RTCVideoRenderer _renderer = RTCVideoRenderer();
  MediaStream? _stream;
  CameraFacing _currentFacing = CameraFacing.back;

  @override
  MediaStream? get stream => _stream;

  @override
  RTCVideoRenderer get renderer => _renderer;

  @override
  Future<void> initialize(CameraConfig config) async {
    await _renderer.initialize();
    _currentFacing = config.facing;
    await _startStream(config.quality, config.facing);
  }

  Future<void> _startStream(VideoQuality quality, CameraFacing facing) async {
    await _stream?.dispose();

    final constraints = _buildConstraints(quality, facing);
    _stream = await navigator.mediaDevices.getUserMedia(constraints);
    _renderer.srcObject = _stream;
  }

  Map<String, dynamic> _buildConstraints(
    VideoQuality quality,
    CameraFacing facing,
  ) {
    final base = switch (quality) {
      VideoQuality.high => AppConstants.videoConstraintsHigh,
      VideoQuality.medium => AppConstants.videoConstraintsMedium,
      VideoQuality.low => AppConstants.videoConstraintsLow,
    };

    return {
      ...base,
      'video': {
        ...(base['video'] as Map<String, dynamic>),
        'facingMode': facing.facingMode,
      },
    };
  }

  @override
  Future<void> switchFacing() async {
    _currentFacing = _currentFacing == CameraFacing.back
        ? CameraFacing.front
        : CameraFacing.back;

    // Get current quality from stream tracks
    await _startStream(VideoQuality.medium, _currentFacing);
  }

  @override
  Future<void> dispose() async {
    await _stream?.dispose();
    _stream = null;
    _renderer.dispose();
  }
}

// ─── WebRTC DataSource ────────────────────────────────────────────────────────

abstract interface class IWebRTCDataSource {
  Future<void> createConnection(
    CameraConfig config,
    MediaStream stream,
    void Function(Map<String, dynamic>) onIce,
  );
  Future<RTCSessionDescription> createOffer();
  Future<void> setRemoteAnswer(String sdp);
  Future<void> addIceCandidate(Map<String, dynamic> candidate);
  Future<void> close();
}

final class WebRTCDataSource implements IWebRTCDataSource {
  RTCPeerConnection? _peer;

  @override
  Future<void> createConnection(
    CameraConfig config,
    MediaStream stream,
    void Function(Map<String, dynamic>) onIce,
  ) async {
    await _peer?.close();

    _peer = await createPeerConnection(AppConstants.rtcConfig);

    for (final track in stream.getTracks()) {
      await _peer!.addTrack(track, stream);
    }

    _peer!.onIceCandidate = (candidate) {
      if (candidate.candidate != null) {
        onIce(candidate.toMap());
      }
    };

    _peer!.onConnectionState = (state) {
      // can be exposed via stream if needed
    };
  }

  @override
  Future<RTCSessionDescription> createOffer() async {
    final offer = await _peer!.createOffer({
      'offerToReceiveVideo': false,
      'offerToReceiveAudio': false,
    });
    await _peer!.setLocalDescription(offer);
    return offer;
  }

  @override
  Future<void> setRemoteAnswer(String sdp) async {
    await _peer?.setRemoteDescription(RTCSessionDescription(sdp, 'answer'));
  }

  @override
  Future<void> addIceCandidate(Map<String, dynamic> candidate) async {
    await _peer?.addCandidate(
      RTCIceCandidate(
        candidate['candidate'] as String,
        candidate['sdpMid'] as String?,
        candidate['sdpMLineIndex'] as int?,
      ),
    );
  }

  @override
  Future<void> close() async {
    await _peer?.close();
    _peer = null;
  }
}

// ─── Settings DataSource ──────────────────────────────────────────────────────

abstract interface class ISettingsDataSource {
  Future<CameraConfigModel?> loadConfig();
  Future<void> saveConfig(CameraConfigModel model);
}

final class SettingsDataSource implements ISettingsDataSource {
  static const _key = 'camera_config';

  @override
  Future<CameraConfigModel?> loadConfig() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null) return null;
    try {
      return CameraConfigModel.fromJson(
          jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> saveConfig(CameraConfigModel model) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, jsonEncode(model.toJson()));
  }
}
