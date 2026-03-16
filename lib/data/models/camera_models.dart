import '../../domain/entities/camera_entities.dart';

final class CameraConfigModel {
  final String cameraId;
  final String serverUrl;
  final String quality;
  final String facing;

  const CameraConfigModel({
    required this.cameraId,
    required this.serverUrl,
    required this.quality,
    required this.facing,
  });

  factory CameraConfigModel.fromJson(Map<String, dynamic> json) =>
      CameraConfigModel(
        cameraId: json['cameraId'] as String,
        serverUrl: json['serverUrl'] as String,
        quality: json['quality'] as String? ?? 'medium',
        facing: json['facing'] as String? ?? 'back',
      );

  Map<String, dynamic> toJson() => {
        'cameraId': cameraId,
        'serverUrl': serverUrl,
        'quality': quality,
        'facing': facing,
      };

  CameraConfig toEntity() => CameraConfig(
        cameraId: cameraId,
        serverUrl: serverUrl,
        quality: VideoQuality.values.firstWhere(
          (q) => q.name == quality,
          orElse: () => VideoQuality.medium,
        ),
        facing: CameraFacing.values.firstWhere(
          (f) => f.name == facing,
          orElse: () => CameraFacing.back,
        ),
      );

  factory CameraConfigModel.fromEntity(CameraConfig entity) =>
      CameraConfigModel(
        cameraId: entity.cameraId,
        serverUrl: entity.serverUrl,
        quality: entity.quality.name,
        facing: entity.facing.name,
      );
}
