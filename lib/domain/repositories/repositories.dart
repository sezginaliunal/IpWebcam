import '../entities/camera_entities.dart';
import '../../core/errors/failures.dart';

abstract interface class ICameraRepository {
  /// Initialize camera stream
  Future<Result<void>> initializeCamera(CameraConfig config);

  /// Release camera resources
  Future<void> disposeCamera();

  /// Switch camera facing
  Future<Result<void>> switchCamera();

  /// Toggle flashlight
  Future<Result<void>> toggleFlash();

  /// Update video quality
  Future<Result<void>> setQuality(VideoQuality quality);
}

abstract interface class ISignalingRepository {
  /// Connect to signaling server
  Future<Result<void>> connect(String serverUrl, String cameraId);

  /// Disconnect from server
  Future<void> disconnect();

  /// Send raw JSON message
  void send(Map<String, dynamic> json);

  /// Stream of incoming messages
  Stream<SignalingMessage> get messages;

  /// Connection status stream
  Stream<ConnectionStatus> get connectionStatus;
}

abstract interface class IWebRTCRepository {
  /// Create peer connection
  Future<Result<void>> createPeerConnection(CameraConfig config);

  /// Create and send offer
  Future<Result<void>> createOffer(String cameraId);

  /// Handle incoming answer
  Future<Result<void>> handleAnswer(String sdp);

  /// Add ICE candidate
  Future<Result<void>> addIceCandidate(Map<String, dynamic> candidate);

  /// Close peer connection
  Future<void> closePeerConnection();
}

abstract interface class ISettingsRepository {
  Future<CameraConfig> loadConfig();
  Future<void> saveConfig(CameraConfig config);
}
