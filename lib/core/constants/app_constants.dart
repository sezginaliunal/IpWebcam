abstract final class AppConstants {
  // WebRTC
  static const iceServers = [
    {'urls': 'stun:stun.l.google.com:19302'},
    {'urls': 'stun:stun1.l.google.com:19302'},
  ];

  static const rtcConfig = {
    'iceServers': iceServers,
    'iceTransportPolicy': 'all',
    'bundlePolicy': 'max-bundle',
    'rtcpMuxPolicy': 'require',
  };

  // Video constraints
  static const videoConstraintsHigh = {
    'video': {
      'facingMode': 'environment',
      'width': {'ideal': 1920, 'max': 1920},
      'height': {'ideal': 1080, 'max': 1080},
      'frameRate': {'ideal': 30, 'max': 30},
    },
    'audio': false,
  };

  static const videoConstraintsMedium = {
    'video': {
      'facingMode': 'environment',
      'width': {'ideal': 1280, 'max': 1280},
      'height': {'ideal': 720, 'max': 720},
      'frameRate': {'ideal': 24, 'max': 30},
    },
    'audio': false,
  };

  static const videoConstraintsLow = {
    'video': {
      'facingMode': 'environment',
      'width': {'ideal': 640, 'max': 640},
      'height': {'ideal': 480, 'max': 480},
      'frameRate': {'ideal': 15, 'max': 24},
    },
    'audio': false,
  };

  // Reconnection
  static const reconnectDelayMs = 3000;
  static const maxReconnectAttempts = 10;
  static const heartbeatIntervalMs = 15000;

  // Routes
  static const routeHome = '/';
  static const routeCamera = '/camera';
  static const routeSettings = '/settings';
}

abstract final class StorageKeys {
  static const serverUrl = 'server_url';
  static const cameraId = 'camera_id';
  static const videoQuality = 'video_quality';
}
