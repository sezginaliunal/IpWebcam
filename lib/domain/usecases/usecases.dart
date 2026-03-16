import '../entities/camera_entities.dart';
import '../repositories/repositories.dart';
import '../../core/errors/failures.dart';

abstract interface class UseCase<T, P> {
  Future<Result<T>> execute(P params);
}

// ─── Params ───────────────────────────────────────────────────────────────────

final class StartCameraParams {
  final CameraConfig config;
  const StartCameraParams(this.config);
}

final class ConnectServerParams {
  final String serverUrl;
  final String cameraId;
  const ConnectServerParams({required this.serverUrl, required this.cameraId});
}

// ─── Use Cases ────────────────────────────────────────────────────────────────

final class StartCameraUseCase implements UseCase<void, StartCameraParams> {
  final ICameraRepository _repo;
  const StartCameraUseCase(this._repo);

  @override
  Future<Result<void>> execute(StartCameraParams params) =>
      _repo.initializeCamera(params.config);
}

final class StopCameraUseCase {
  final ICameraRepository _repo;
  const StopCameraUseCase(this._repo);

  Future<void> execute() => _repo.disposeCamera();
}

final class SwitchCameraUseCase {
  final ICameraRepository _repo;
  const SwitchCameraUseCase(this._repo);

  Future<Result<void>> execute() => _repo.switchCamera();
}

final class ConnectServerUseCase
    implements UseCase<void, ConnectServerParams> {
  final ISignalingRepository _repo;
  const ConnectServerUseCase(this._repo);

  @override
  Future<Result<void>> execute(ConnectServerParams params) =>
      _repo.connect(params.serverUrl, params.cameraId);
}

final class DisconnectServerUseCase {
  final ISignalingRepository _repo;
  const DisconnectServerUseCase(this._repo);

  Future<void> execute() => _repo.disconnect();
}

final class LoadSettingsUseCase {
  final ISettingsRepository _repo;
  const LoadSettingsUseCase(this._repo);

  Future<CameraConfig> execute() => _repo.loadConfig();
}

final class SaveSettingsUseCase {
  final ISettingsRepository _repo;
  const SaveSettingsUseCase(this._repo);

  Future<void> execute(CameraConfig config) => _repo.saveConfig(config);
}
