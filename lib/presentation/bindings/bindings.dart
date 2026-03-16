import 'package:get/get.dart';
import '../../data/datasources/datasources.dart';
import '../../data/repositories/repositories_impl.dart';
import '../../domain/usecases/usecases.dart';
import '../controllers/camera_controller.dart';
import '../controllers/settings_controller.dart';

final class AppBinding extends Bindings {
  @override
  void dependencies() {
    // ── DataSources (fenix = survive route pop) ──────────────────────────────
    Get.lazyPut<IWebSocketDataSource>(() => WebSocketDataSource(), fenix: true);
    Get.lazyPut<ICameraDataSource>(() => CameraDataSource(), fenix: true);
    Get.lazyPut<IWebRTCDataSource>(() => WebRTCDataSource(), fenix: true);
    Get.lazyPut<ISettingsDataSource>(() => SettingsDataSource(), fenix: true);

    // ── Repositories ─────────────────────────────────────────────────────────
    Get.lazyPut<SignalingRepository>(
      () => SignalingRepository(Get.find<IWebSocketDataSource>()),
      fenix: true,
    );
    Get.lazyPut<CameraRepository>(
      () => CameraRepository(Get.find<ICameraDataSource>()),
      fenix: true,
    );
    Get.lazyPut<WebRTCRepository>(
      () => WebRTCRepository(
        dataSource: Get.find<IWebRTCDataSource>(),
        signaling: Get.find<SignalingRepository>(),
        camera: Get.find<ICameraDataSource>(),
      ),
      fenix: true,
    );
    Get.lazyPut<SettingsRepository>(
      () => SettingsRepository(Get.find<ISettingsDataSource>()),
      fenix: true,
    );

    // ── Use Cases (fenix: true — re-created after route pop) ─────────────────
    Get.lazyPut(
      () => StartCameraUseCase(Get.find<CameraRepository>()),
      fenix: true,
    );
    Get.lazyPut(
      () => StopCameraUseCase(Get.find<CameraRepository>()),
      fenix: true,
    );
    Get.lazyPut(
      () => SwitchCameraUseCase(Get.find<CameraRepository>()),
      fenix: true,
    );
    Get.lazyPut(
      () => ConnectServerUseCase(Get.find<SignalingRepository>()),
      fenix: true,
    );
    Get.lazyPut(
      () => DisconnectServerUseCase(Get.find<SignalingRepository>()),
      fenix: true,
    );
    Get.lazyPut(
      () => LoadSettingsUseCase(Get.find<SettingsRepository>()),
      fenix: true,
    );
    Get.lazyPut(
      () => SaveSettingsUseCase(Get.find<SettingsRepository>()),
      fenix: true,
    );

    // ── Settings controller (global, fenix) ───────────────────────────────────
    Get.lazyPut<SettingsController>(
      () => SettingsController(
        loadSettings: Get.find(),
        saveSettings: Get.find(),
      ),
      fenix: true,
    );
  }
}

final class CameraBinding extends Bindings {
  @override
  void dependencies() {
    // Re-register use cases here as well so they are guaranteed to exist
    // when CameraController is built, even after a previous route pop deleted them.
    // Using Get.put (not lazyPut) so they are available synchronously.
    if (!Get.isRegistered<StartCameraUseCase>()) {
      Get.lazyPut(
        () => StartCameraUseCase(Get.find<CameraRepository>()),
        fenix: true,
      );
    }
    if (!Get.isRegistered<StopCameraUseCase>()) {
      Get.lazyPut(
        () => StopCameraUseCase(Get.find<CameraRepository>()),
        fenix: true,
      );
    }
    if (!Get.isRegistered<SwitchCameraUseCase>()) {
      Get.lazyPut(
        () => SwitchCameraUseCase(Get.find<CameraRepository>()),
        fenix: true,
      );
    }
    if (!Get.isRegistered<ConnectServerUseCase>()) {
      Get.lazyPut(
        () => ConnectServerUseCase(Get.find<SignalingRepository>()),
        fenix: true,
      );
    }
    if (!Get.isRegistered<DisconnectServerUseCase>()) {
      Get.lazyPut(
        () => DisconnectServerUseCase(Get.find<SignalingRepository>()),
        fenix: true,
      );
    }

    Get.lazyPut<CameraController>(
      () => CameraController(
        startCamera: Get.find(),
        stopCamera: Get.find(),
        switchCamera: Get.find(),
        connectServer: Get.find(),
        disconnectServer: Get.find(),
        signalingRepo: Get.find<SignalingRepository>(),
        webrtcRepo: Get.find<WebRTCRepository>(),
        cameraDataSource: Get.find<ICameraDataSource>(),
      ),
      fenix: true,
    );
  }
}
