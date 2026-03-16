import 'package:flutter/foundation.dart';

// ─── Enums ────────────────────────────────────────────────────────────────────

enum ConnectionStatus {
  disconnected,
  connecting,
  connected,
  reconnecting,
  error;

  bool get isActive => this == connected || this == reconnecting;

  String get label => switch (this) {
        disconnected => 'Disconnected',
        connecting => 'Connecting...',
        connected => 'Connected',
        reconnecting => 'Reconnecting...',
        error => 'Error',
      };
}

enum VideoQuality {
  high,
  medium,
  low;

  String get label => switch (this) {
        high => 'HD 1080p',
        medium => 'HD 720p',
        low => 'SD 480p',
      };

  String get shortLabel => switch (this) {
        high => '1080p',
        medium => '720p',
        low => '480p',
      };
}

enum CameraFacing {
  front,
  back;

  String get facingMode => this == front ? 'user' : 'environment';
}

enum StreamingState {
  idle,
  initializing,
  streaming,
  paused,
  error;

  bool get isLive => this == streaming;
}

// ─── Entities ─────────────────────────────────────────────────────────────────

@immutable
final class CameraConfig {
  final String cameraId;
  final String serverUrl;
  final VideoQuality quality;
  final CameraFacing facing;

  const CameraConfig({
    required this.cameraId,
    required this.serverUrl,
    this.quality = VideoQuality.medium,
    this.facing = CameraFacing.back,
  });

  CameraConfig copyWith({
    String? cameraId,
    String? serverUrl,
    VideoQuality? quality,
    CameraFacing? facing,
  }) =>
      CameraConfig(
        cameraId: cameraId ?? this.cameraId,
        serverUrl: serverUrl ?? this.serverUrl,
        quality: quality ?? this.quality,
        facing: facing ?? this.facing,
      );
}

@immutable
final class StreamStats {
  final int viewerCount;
  final Duration uptime;
  final int framesSent;
  final double fps;

  const StreamStats({
    this.viewerCount = 0,
    this.uptime = Duration.zero,
    this.framesSent = 0,
    this.fps = 0,
  });

  StreamStats copyWith({
    int? viewerCount,
    Duration? uptime,
    int? framesSent,
    double? fps,
  }) =>
      StreamStats(
        viewerCount: viewerCount ?? this.viewerCount,
        uptime: uptime ?? this.uptime,
        framesSent: framesSent ?? this.framesSent,
        fps: fps ?? this.fps,
      );

  String get formattedUptime {
    final h = uptime.inHours;
    final m = uptime.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = uptime.inSeconds.remainder(60).toString().padLeft(2, '0');
    return h > 0 ? '$h:$m:$s' : '$m:$s';
  }
}

// ─── Signaling Messages ───────────────────────────────────────────────────────

enum SignalingMessageType {
  registerCamera,
  watchCamera,
  offer,
  answer,
  ice,
  viewerJoin,
  viewerLeave,
  cameraDisconnected,
  heartbeat,
  heartbeatAck,
  unknown;

  static SignalingMessageType fromString(String v) => switch (v) {
        'register_camera' => registerCamera,
        'watch_camera' => watchCamera,
        'offer' => offer,
        'answer' => answer,
        'ice' => ice,
        'viewer_join' => viewerJoin,
        'viewer_leave' => viewerLeave,
        'camera_disconnected' => cameraDisconnected,
        'heartbeat' => heartbeat,
        'heartbeat_ack' => heartbeatAck,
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
        heartbeatAck => 'heartbeat_ack',
        unknown => 'unknown',
      };
}

sealed class SignalingMessage {
  const SignalingMessage();

  static SignalingMessage fromJson(Map<String, dynamic> json) {
    final type =
        SignalingMessageType.fromString(json['type'] as String? ?? '');
    return switch (type) {
      SignalingMessageType.viewerJoin => const ViewerJoinMessage(),
      SignalingMessageType.viewerLeave => const ViewerLeaveMessage(),
      SignalingMessageType.answer =>
        AnswerMessage(sdp: json['sdp'] as String),
      SignalingMessageType.ice =>
        IceCandidateMessage(candidate: json['candidate'] as Map<String, dynamic>),
      SignalingMessageType.heartbeatAck => const HeartbeatAckMessage(),
      SignalingMessageType.cameraDisconnected =>
        const CameraDisconnectedMessage(),
      _ => UnknownSignalingMessage(raw: json),
    };
  }
}

final class ViewerJoinMessage extends SignalingMessage {
  const ViewerJoinMessage();
}

final class ViewerLeaveMessage extends SignalingMessage {
  const ViewerLeaveMessage();
}

final class AnswerMessage extends SignalingMessage {
  final String sdp;
  const AnswerMessage({required this.sdp});
}

final class IceCandidateMessage extends SignalingMessage {
  final Map<String, dynamic> candidate;
  const IceCandidateMessage({required this.candidate});
}

final class HeartbeatAckMessage extends SignalingMessage {
  const HeartbeatAckMessage();
}

final class CameraDisconnectedMessage extends SignalingMessage {
  const CameraDisconnectedMessage();
}

final class UnknownSignalingMessage extends SignalingMessage {
  final Map<String, dynamic> raw;
  const UnknownSignalingMessage({required this.raw});
}
