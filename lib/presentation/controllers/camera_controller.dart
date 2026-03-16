import 'dart:async';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import 'package:get/get.dart';
import '../../core/constants/app_constants.dart';
import '../../core/errors/failures.dart';
import '../../data/datasources/datasources.dart';
import '../../data/repositories/repositories_impl.dart';
import '../../domain/entities/camera_entities.dart';
import '../../domain/usecases/usecases.dart';

final class CameraController extends GetxController {
  final StartCameraUseCase _startCamera;
  final StopCameraUseCase _stopCamera;
  final SwitchCameraUseCase _switchCamera;
  final ConnectServerUseCase _connectServer;
  final DisconnectServerUseCase _disconnectServer;
  final SignalingRepository _signalingRepo;
  final WebRTCRepository _webrtcRepo;
  final ICameraDataSource _cameraDataSource;

  CameraController({
    required StartCameraUseCase startCamera,
    required StopCameraUseCase stopCamera,
    required SwitchCameraUseCase switchCamera,
    required ConnectServerUseCase connectServer,
    required DisconnectServerUseCase disconnectServer,
    required SignalingRepository signalingRepo,
    required WebRTCRepository webrtcRepo,
    required ICameraDataSource cameraDataSource,
  })  : _startCamera = startCamera,
        _stopCamera = stopCamera,
        _switchCamera = switchCamera,
        _connectServer = connectServer,
        _disconnectServer = disconnectServer,
        _signalingRepo = signalingRepo,
        _webrtcRepo = webrtcRepo,
        _cameraDataSource = cameraDataSource;

  // ─── Observables ──────────────────────────────────────────────────────────

  final connectionStatus = ConnectionStatus.disconnected.obs;
  final streamingState = StreamingState.idle.obs;
  final stats = StreamStats().obs;
  final errorMessage = RxnString();
  final isTorchOn = false.obs;
  final currentFacing = CameraFacing.back.obs;

  RTCVideoRenderer get renderer => _cameraDataSource.renderer;
  CameraConfig? _config;

  StreamSubscription? _messageSub;
  StreamSubscription? _statusSub;
  Timer? _statsTimer;
  DateTime? _streamStart;

  // ─── Lifecycle ────────────────────────────────────────────────────────────

  @override
  void onReady() {
    super.onReady();
    _subscribeToSignaling();
    _subscribeToStatus();
  }

  @override
  void onClose() {
    _messageSub?.cancel();
    _statusSub?.cancel();
    _statsTimer?.cancel();
    _stopCamera.execute();
    _disconnectServer.execute();
    super.onClose();
  }

  // ─── Public Methods ───────────────────────────────────────────────────────

  Future<void> initialize(CameraConfig config) async {
    _config = config;
    streamingState.value = StreamingState.initializing;
    errorMessage.value = null;

    // Init camera
    final cameraResult =
        await _startCamera.execute(StartCameraParams(config));

    switch (cameraResult) {
      case Failure$(:final failure):
        _setError(failure.message);
        return;
      case Success():
        break;
    }

    // Connect to server
    final serverResult = await _connectServer.execute(
      ConnectServerParams(
        serverUrl: config.serverUrl,
        cameraId: config.cameraId,
      ),
    );

    switch (serverResult) {
      case Failure$(:final failure):
        _setError(failure.message);
        return;
      case Success():
        streamingState.value = StreamingState.streaming;
        _streamStart = DateTime.now();
        _startStatsTimer();
    }
  }

  Future<void> switchCamera() async {
    final result = await _switchCamera.execute();
    switch (result) {
      case Success():
        currentFacing.value = currentFacing.value == CameraFacing.back
            ? CameraFacing.front
            : CameraFacing.back;
      case Failure$(:final failure):
        _setError(failure.message);
    }
  }

  Future<void> toggleFlash() async {
    isTorchOn.toggle();
    // Flash toggle via camera repo
  }

  Future<void> reconnect() async {
    if (_config == null) return;
    errorMessage.value = null;
    await initialize(_config!);
  }

  // ─── Private ──────────────────────────────────────────────────────────────

  void _subscribeToSignaling() {
    _messageSub = _signalingRepo.messages.listen(_handleMessage);
  }

  void _subscribeToStatus() {
    _statusSub = _signalingRepo.connectionStatus.listen((status) {
      connectionStatus.value = status;
      if (status == ConnectionStatus.error) {
        _setError('Connection error. Retrying...');
      }
    });
  }

  void _handleMessage(SignalingMessage message) async {
    if (_config == null) return;

    switch (message) {
      case ViewerJoinMessage():
        stats.update((s) => s?.copyWith(
              viewerCount: (s.viewerCount) + 1,
            ));
        await _createPeerAndOffer();

      case ViewerLeaveMessage():
        stats.update((s) =>
            s?.copyWith(viewerCount: (s.viewerCount - 1).clamp(0, 9999)));

      case AnswerMessage(:final sdp):
        await _webrtcRepo.handleAnswer(sdp);

      case IceCandidateMessage(:final candidate):
        await _webrtcRepo.addIceCandidate(candidate);

      case HeartbeatAckMessage():
        break;

      case CameraDisconnectedMessage():
        _setError('Server disconnected the camera');

      case UnknownSignalingMessage():
        break;
    }
  }

  Future<void> _createPeerAndOffer() async {
    if (_config == null) return;

    final connResult = await _webrtcRepo.createPeerConnection(_config!);
    if (connResult is Failure$) {
      _setError((connResult as Failure$).failure.message);
      return;
    }

    final offerResult = await _webrtcRepo.createOffer(_config!.cameraId);
    if (offerResult is Failure$) {
      _setError((offerResult as Failure$).failure.message);
    }
  }

  void _startStatsTimer() {
    _statsTimer?.cancel();
    _statsTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_streamStart != null) {
        stats.update((s) => s?.copyWith(
              uptime: DateTime.now().difference(_streamStart!),
            ));
      }
    });
  }

  void _setError(String message) {
    errorMessage.value = message;
    streamingState.value = StreamingState.error;
  }
}
