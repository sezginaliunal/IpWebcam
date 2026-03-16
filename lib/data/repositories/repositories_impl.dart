import 'dart:async';
import 'dart:convert';
import 'package:uuid/uuid.dart';
import '../../core/constants/app_constants.dart';
import '../../core/errors/failures.dart';
import '../../domain/entities/camera_entities.dart';
import '../../domain/repositories/repositories.dart';
import '../datasources/datasources.dart';
import '../models/camera_models.dart';

// ─── Camera Repository ────────────────────────────────────────────────────────

final class CameraRepository implements ICameraRepository {
  final ICameraDataSource _dataSource;
  CameraConfig? _currentConfig;

  CameraRepository(this._dataSource);

  @override
  Future<Result<void>> initializeCamera(CameraConfig config) async {
    try {
      await _dataSource.initialize(config);
      _currentConfig = config;
      return const Success(null);
    } catch (e) {
      return Failure$(CameraFailure('Camera init failed: $e'));
    }
  }

  @override
  Future<void> disposeCamera() async {
    await _dataSource.dispose();
    _currentConfig = null;
  }

  @override
  Future<Result<void>> switchCamera() async {
    try {
      await _dataSource.switchFacing();
      return const Success(null);
    } catch (e) {
      return Failure$(CameraFailure('Switch failed: $e'));
    }
  }

  @override
  Future<Result<void>> toggleFlash() async {
    // Flash control via track constraints
    try {
      final tracks = _dataSource.stream?.getVideoTracks() ?? [];
      for (final track in tracks) {
        await track.applyConstraints({'torch': true});
      }
      return const Success(null);
    } catch (e) {
      return Failure$(CameraFailure('Flash failed: $e'));
    }
  }

  @override
  Future<Result<void>> setQuality(VideoQuality quality) async {
    if (_currentConfig == null) {
      return Failure$(const CameraFailure('Camera not initialized'));
    }
    return initializeCamera(_currentConfig!.copyWith(quality: quality));
  }
}

// ─── Signaling Repository ─────────────────────────────────────────────────────

final class SignalingRepository implements ISignalingRepository {
  final IWebSocketDataSource _ws;
  final _messageController = StreamController<SignalingMessage>.broadcast();
  String? _cameraId;

  SignalingRepository(this._ws) {
    _ws.rawMessages.listen(_parseAndForward);
  }

  void _parseAndForward(String raw) {
    try {
      final json = jsonDecode(raw) as Map<String, dynamic>;
      final msg = SignalingMessage.fromJson(json);
      _messageController.add(msg);
    } catch (_) {}
  }

  @override
  Stream<SignalingMessage> get messages => _messageController.stream;

  @override
  Stream<ConnectionStatus> get connectionStatus => _ws.statusStream;

  @override
  Future<Result<void>> connect(String serverUrl, String cameraId) async {
    try {
      _cameraId = cameraId;

      // Subscribe BEFORE connecting — broadcast streams don't replay,
      // so if we connect first the 'connected' event fires before we listen.
      final connectedFuture = _ws.statusStream
          .firstWhere((s) =>
              s == ConnectionStatus.connected ||
              s == ConnectionStatus.error)
          .timeout(const Duration(seconds: 15));

      await _ws.connect(serverUrl);

      final status = await connectedFuture;
      if (status == ConnectionStatus.error) {
        return Failure$(const WebSocketFailure('Server connection failed'));
      }

      // Register camera
      send({
        'type': SignalingMessageType.registerCamera.value,
        'cameraId': cameraId,
      });

      return const Success(null);
    } catch (e) {
      return Failure$(WebSocketFailure('Connection failed: $e'));
    }
  }

  @override
  Future<void> disconnect() async {
    _ws.disconnect();
    _cameraId = null;
  }

  @override
  void send(Map<String, dynamic> json) => _ws.send(json);

  void dispose() {
    _messageController.close();
  }
}

// ─── WebRTC Repository ────────────────────────────────────────────────────────

final class WebRTCRepository implements IWebRTCRepository {
  final IWebRTCDataSource _dataSource;
  final ISignalingRepository _signaling;
  final ICameraDataSource _camera;

  WebRTCRepository({
    required IWebRTCDataSource dataSource,
    required ISignalingRepository signaling,
    required ICameraDataSource camera,
  })  : _dataSource = dataSource,
        _signaling = signaling,
        _camera = camera;

  @override
  Future<Result<void>> createPeerConnection(CameraConfig config) async {
    try {
      final stream = _camera.stream;
      if (stream == null) {
        return Failure$(const WebRTCFailure('No camera stream available'));
      }

      await _dataSource.createConnection(
        config,
        stream,
        (iceMap) => _signaling.send({
          'type': SignalingMessageType.ice.value,
          'cameraId': config.cameraId,
          'candidate': iceMap,
        }),
      );

      return const Success(null);
    } catch (e) {
      return Failure$(WebRTCFailure('Peer connection failed: $e'));
    }
  }

  @override
  Future<Result<void>> createOffer(String cameraId) async {
    try {
      final offer = await _dataSource.createOffer();
      _signaling.send({
        'type': SignalingMessageType.offer.value,
        'cameraId': cameraId,
        'sdp': offer.sdp,
      });
      return const Success(null);
    } catch (e) {
      return Failure$(WebRTCFailure('Create offer failed: $e'));
    }
  }

  @override
  Future<Result<void>> handleAnswer(String sdp) async {
    try {
      await _dataSource.setRemoteAnswer(sdp);
      return const Success(null);
    } catch (e) {
      return Failure$(WebRTCFailure('Handle answer failed: $e'));
    }
  }

  @override
  Future<Result<void>> addIceCandidate(Map<String, dynamic> candidate) async {
    try {
      await _dataSource.addIceCandidate(candidate);
      return const Success(null);
    } catch (e) {
      return Failure$(WebRTCFailure('Add ICE candidate failed: $e'));
    }
  }

  @override
  Future<void> closePeerConnection() => _dataSource.close();
}

// ─── Settings Repository ──────────────────────────────────────────────────────

final class SettingsRepository implements ISettingsRepository {
  final ISettingsDataSource _dataSource;

  SettingsRepository(this._dataSource);

  @override
  Future<CameraConfig> loadConfig() async {
    final model = await _dataSource.loadConfig();
    if (model != null) return model.toEntity();

    // Default config
    return CameraConfig(
      cameraId: 'cam_${const Uuid().v4().substring(0, 8)}',
      serverUrl: 'ws://192.168.2.21:8080/ws',
    );
  }

  @override
  Future<void> saveConfig(CameraConfig config) =>
      _dataSource.saveConfig(CameraConfigModel.fromEntity(config));
}
