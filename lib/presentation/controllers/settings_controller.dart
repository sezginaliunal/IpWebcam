import 'package:get/get.dart';
import '../../domain/entities/camera_entities.dart';
import '../../domain/usecases/usecases.dart';

final class SettingsController extends GetxController {
  final LoadSettingsUseCase _loadSettings;
  final SaveSettingsUseCase _saveSettings;

  SettingsController({
    required LoadSettingsUseCase loadSettings,
    required SaveSettingsUseCase saveSettings,
  })  : _loadSettings = loadSettings,
        _saveSettings = saveSettings;

  final _config = Rx<CameraConfig?>(null);
  final isLoading = false.obs;

  CameraConfig? get config => _config.value;

  @override
  void onInit() {
    super.onInit();
    loadConfig();
  }

  Future<void> loadConfig() async {
    isLoading.value = true;
    _config.value = await _loadSettings.execute();
    isLoading.value = false;
  }

  Future<void> updateServerUrl(String url) async {
    if (_config.value == null) return;
    final updated = _config.value!.copyWith(serverUrl: url);
    await _saveSettings.execute(updated);
    _config.value = updated;
  }

  Future<void> updateCameraId(String id) async {
    if (_config.value == null) return;
    final updated = _config.value!.copyWith(cameraId: id);
    await _saveSettings.execute(updated);
    _config.value = updated;
  }

  Future<void> updateQuality(VideoQuality quality) async {
    if (_config.value == null) return;
    final updated = _config.value!.copyWith(quality: quality);
    await _saveSettings.execute(updated);
    _config.value = updated;
  }
}
