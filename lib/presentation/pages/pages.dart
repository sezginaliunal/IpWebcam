import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import 'package:get/get.dart';
import '../../domain/entities/camera_entities.dart';
import '../controllers/camera_controller.dart';
import '../controllers/settings_controller.dart';

// ─── Home Page ────────────────────────────────────────────────────────────────

class HomePage extends GetView<SettingsController> {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0A0F),
      body: SafeArea(
        child: Obx(() {
          if (controller.isLoading.value) {
            return const Center(
              child: CircularProgressIndicator(color: Color(0xFF00E5FF)),
            );
          }
          return _HomeBody(controller: controller);
        }),
      ),
    );
  }
}

class _HomeBody extends StatelessWidget {
  final SettingsController controller;
  const _HomeBody({required this.controller});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 20),
          // Logo + title
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: const Color(0xFF00E5FF).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: const Color(0xFF00E5FF).withOpacity(0.3),
                  ),
                ),
                child: const Icon(
                  Icons.videocam,
                  color: Color(0xFF00E5FF),
                  size: 26,
                ),
              ),
              const SizedBox(width: 16),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'IP CAMERA',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 3,
                    ),
                  ),
                  Text(
                    'Production Ready',
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.4),
                      fontSize: 12,
                      letterSpacing: 1,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 48),
          // Config card
          Obx(() {
            final config = controller.config;
            if (config == null) return const SizedBox();
            return _ConfigCard(config: config);
          }),
          const SizedBox(height: 24),
          // Start button
          SizedBox(
            width: double.infinity,
            height: 56,
            child: ElevatedButton(
              onPressed: () {
                if (controller.config != null) {
                  Get.toNamed('/camera');
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF00E5FF),
                foregroundColor: Colors.black,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                elevation: 0,
              ),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.play_arrow_rounded, size: 28),
                  SizedBox(width: 8),
                  Text(
                    'START STREAMING',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 2,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: OutlinedButton(
              onPressed: () => Get.toNamed('/settings'),
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.white,
                side: BorderSide(color: Colors.white.withOpacity(0.2)),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.settings_outlined, size: 20),
                  SizedBox(width: 8),
                  Text('SETTINGS'),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ConfigCard extends StatelessWidget {
  final CameraConfig config;
  const _ConfigCard({required this.config});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.04),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withOpacity(0.08)),
      ),
      child: Column(
        children: [
          _InfoRow(
            icon: Icons.label_outline,
            label: 'Camera ID',
            value: config.cameraId,
          ),
          const SizedBox(height: 16),
          _InfoRow(
            icon: Icons.dns_outlined,
            label: 'Server',
            value: config.serverUrl,
          ),
          const SizedBox(height: 16),
          _InfoRow(
            icon: Icons.hd_outlined,
            label: 'Quality',
            value: config.quality.label,
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: const Color(0xFF00E5FF), size: 18),
        const SizedBox(width: 12),
        Text(
          label,
          style: TextStyle(
            color: Colors.white.withOpacity(0.4),
            fontSize: 12,
            letterSpacing: 0.5,
          ),
        ),
        const Spacer(),
        Flexible(
          child: Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.end,
          ),
        ),
      ],
    );
  }
}

// ─── Camera Page ──────────────────────────────────────────────────────────────

class CameraPage extends StatefulWidget {
  const CameraPage({super.key});

  @override
  State<CameraPage> createState() => _CameraPageState();
}

class _CameraPageState extends State<CameraPage> {
  late final CameraController _ctrl;
  bool _started = false;

  @override
  void initState() {
    super.initState();
    _ctrl = Get.find<CameraController>();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);

    // Fire exactly once after the first frame
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_started) return;
      _started = true;
      final config = Get.find<SettingsController>().config;
      if (config != null) {
        _ctrl.initialize(config);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          RTCVideoView(
            _ctrl.renderer,
            objectFit: RTCVideoViewObjectFit.RTCVideoViewObjectFitCover,
            mirror: false,
          ),
          _CameraOverlay(controller: _ctrl),
        ],
      ),
    );
  }
}

class _CameraOverlay extends StatelessWidget {
  final CameraController controller;
  const _CameraOverlay({required this.controller});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Top bar
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                // Back
                _CircleButton(
                  icon: Icons.arrow_back_ios_new_rounded,
                  onTap: () {
                    SystemChrome.setEnabledSystemUIMode(
                      SystemUiMode.edgeToEdge,
                    );
                    Get.back();
                  },
                ),
                const SizedBox(width: 12),
                // Status pill
                Obx(
                  () => _StatusPill(status: controller.connectionStatus.value),
                ),
                const Spacer(),
                // Viewer count
                Obx(
                  () => _ViewerBadge(count: controller.stats.value.viewerCount),
                ),
              ],
            ),
          ),
        ),

        const Spacer(),

        // Error banner
        Obx(() {
          final err = controller.errorMessage.value;
          if (err == null) return const SizedBox();
          return _ErrorBanner(message: err, onRetry: controller.reconnect);
        }),

        // Bottom controls
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                // Stats row
                Obx(() => _StatsRow(stats: controller.stats.value)),
                const SizedBox(height: 20),
                // Controls
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Obx(
                      () => _CircleButton(
                        icon: controller.isTorchOn.value
                            ? Icons.flashlight_on
                            : Icons.flashlight_off_outlined,
                        onTap: controller.toggleFlash,
                        active: controller.isTorchOn.value,
                      ),
                    ),
                    const SizedBox(width: 24),
                    // Main REC indicator
                    Obx(
                      () => _RecButton(state: controller.streamingState.value),
                    ),
                    const SizedBox(width: 24),
                    _CircleButton(
                      icon: Icons.flip_camera_ios_outlined,
                      onTap: controller.switchCamera,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _StatusPill extends StatelessWidget {
  final ConnectionStatus status;
  const _StatusPill({required this.status});

  @override
  Widget build(BuildContext context) {
    final color = switch (status) {
      ConnectionStatus.connected => const Color(0xFF00E676),
      ConnectionStatus.connecting => const Color(0xFFFFD740),
      ConnectionStatus.reconnecting => const Color(0xFFFF9100),
      ConnectionStatus.error => const Color(0xFFFF5252),
      ConnectionStatus.disconnected => Colors.white54,
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.15),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.4)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(
            status.label.toUpperCase(),
            style: TextStyle(
              color: color,
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 1,
            ),
          ),
        ],
      ),
    );
  }
}

class _ViewerBadge extends StatelessWidget {
  final int count;
  const _ViewerBadge({required this.count});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.5),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withOpacity(0.15)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.visibility_outlined,
            color: Colors.white70,
            size: 14,
          ),
          const SizedBox(width: 6),
          Text(
            '$count',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatsRow extends StatelessWidget {
  final StreamStats stats;
  const _StatsRow({required this.stats});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.5),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withOpacity(0.1)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _StatItem(label: 'UPTIME', value: stats.formattedUptime),
          _StatDivider(),
          _StatItem(label: 'VIEWERS', value: '${stats.viewerCount}'),
        ],
      ),
    );
  }
}

class _StatItem extends StatelessWidget {
  final String label;
  final String value;
  const _StatItem({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.w700,
            fontFeatures: [FontFeature.tabularFigures()],
          ),
        ),
        Text(
          label,
          style: TextStyle(
            color: Colors.white.withOpacity(0.4),
            fontSize: 9,
            letterSpacing: 1.5,
          ),
        ),
      ],
    );
  }
}

class _StatDivider extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      height: 28,
      color: Colors.white.withOpacity(0.1),
    );
  }
}

class _RecButton extends StatelessWidget {
  final StreamingState state;
  const _RecButton({required this.state});

  @override
  Widget build(BuildContext context) {
    final isLive = state.isLive;
    return Container(
      width: 72,
      height: 72,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: isLive
            ? const Color(0xFFFF1744).withOpacity(0.15)
            : Colors.white.withOpacity(0.1),
        border: Border.all(
          color: isLive
              ? const Color(0xFFFF1744)
              : Colors.white.withOpacity(0.3),
          width: 2,
        ),
      ),
      child: Center(
        child: isLive
            ? const Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.circle, color: Color(0xFFFF1744), size: 20),
                  SizedBox(height: 2),
                  Text(
                    'LIVE',
                    style: TextStyle(
                      color: Color(0xFFFF1744),
                      fontSize: 9,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.5,
                    ),
                  ),
                ],
              )
            : Icon(
                Icons.circle_outlined,
                color: Colors.white.withOpacity(0.5),
                size: 28,
              ),
      ),
    );
  }
}

class _CircleButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final bool active;
  const _CircleButton({
    required this.icon,
    required this.onTap,
    this.active = false,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 52,
        height: 52,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: active
              ? const Color(0xFF00E5FF).withOpacity(0.2)
              : Colors.black.withOpacity(0.5),
          border: Border.all(
            color: active
                ? const Color(0xFF00E5FF).withOpacity(0.6)
                : Colors.white.withOpacity(0.2),
          ),
        ),
        child: Icon(
          icon,
          color: active ? const Color(0xFF00E5FF) : Colors.white,
          size: 22,
        ),
      ),
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const _ErrorBanner({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFFFF1744).withOpacity(0.2),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFFF1744).withOpacity(0.4)),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline, color: Color(0xFFFF1744), size: 18),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(color: Colors.white70, fontSize: 13),
            ),
          ),
          TextButton(
            onPressed: onRetry,
            child: const Text(
              'RETRY',
              style: TextStyle(
                color: Color(0xFFFF1744),
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Settings Page ────────────────────────────────────────────────────────────

class SettingsPage extends GetView<SettingsController> {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final serverCtrl = TextEditingController();
    final cameraIdCtrl = TextEditingController();

    return Obx(() {
      final config = controller.config;
      if (config != null) {
        serverCtrl.text = config.serverUrl;
        cameraIdCtrl.text = config.cameraId;
      }

      return Scaffold(
        backgroundColor: const Color(0xFF0A0A0F),
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          foregroundColor: Colors.white,
          title: const Text(
            'SETTINGS',
            style: TextStyle(letterSpacing: 3, fontSize: 15),
          ),
          elevation: 0,
        ),
        body: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            _SectionLabel('CONNECTION'),
            const SizedBox(height: 12),
            _SettingsField(
              controller: serverCtrl,
              label: 'Server URL',
              hint: 'ws://192.168.x.x:8080/ws',
              icon: Icons.dns_outlined,
              onSubmit: controller.updateServerUrl,
            ),
            const SizedBox(height: 12),
            _SettingsField(
              controller: cameraIdCtrl,
              label: 'Camera ID',
              hint: 'cam_unique_id',
              icon: Icons.label_outline,
              onSubmit: controller.updateCameraId,
            ),
            const SizedBox(height: 28),
            _SectionLabel('VIDEO QUALITY'),
            const SizedBox(height: 12),
            _QualitySelector(
              selected: config?.quality ?? VideoQuality.medium,
              onSelect: controller.updateQuality,
            ),
            const SizedBox(height: 32),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: () {
                  controller.updateServerUrl(serverCtrl.text);
                  controller.updateCameraId(cameraIdCtrl.text);
                  Get.back();
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF00E5FF),
                  foregroundColor: Colors.black,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: const Text(
                  'SAVE',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    letterSpacing: 2,
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    });
  }
}

class _SectionLabel extends StatelessWidget {
  final String text;
  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: TextStyle(
        color: Colors.white.withOpacity(0.4),
        fontSize: 11,
        fontWeight: FontWeight.w600,
        letterSpacing: 2,
      ),
    );
  }
}

class _SettingsField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final String hint;
  final IconData icon;
  final void Function(String) onSubmit;

  const _SettingsField({
    required this.controller,
    required this.label,
    required this.hint,
    required this.icon,
    required this.onSubmit,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.04),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withOpacity(0.08)),
      ),
      child: TextField(
        controller: controller,
        style: const TextStyle(color: Colors.white, fontSize: 14),
        onSubmitted: onSubmit,
        decoration: InputDecoration(
          labelText: label,
          labelStyle: TextStyle(color: Colors.white.withOpacity(0.4)),
          hintText: hint,
          hintStyle: TextStyle(color: Colors.white.withOpacity(0.2)),
          prefixIcon: Icon(icon, color: const Color(0xFF00E5FF), size: 20),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 16,
          ),
        ),
      ),
    );
  }
}

class _QualitySelector extends StatelessWidget {
  final VideoQuality selected;
  final void Function(VideoQuality) onSelect;
  const _QualitySelector({required this.selected, required this.onSelect});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: VideoQuality.values
          .map(
            (q) => Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: GestureDetector(
                  onTap: () => onSelect(q),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    height: 52,
                    decoration: BoxDecoration(
                      color: selected == q
                          ? const Color(0xFF00E5FF).withOpacity(0.15)
                          : Colors.white.withOpacity(0.04),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: selected == q
                            ? const Color(0xFF00E5FF)
                            : Colors.white.withOpacity(0.08),
                      ),
                    ),
                    child: Center(
                      child: Text(
                        q.shortLabel,
                        style: TextStyle(
                          color: selected == q
                              ? const Color(0xFF00E5FF)
                              : Colors.white54,
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          )
          .toList(),
    );
  }
}
