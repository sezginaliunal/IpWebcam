import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'core/constants/app_constants.dart';
import 'presentation/bindings/bindings.dart';
import 'presentation/pages/pages.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);
  runApp(const CameraApp());
}

class CameraApp extends StatelessWidget {
  const CameraApp({super.key});

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      title: 'IP Camera',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF0A0A0F),
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFF00E5FF),
          surface: Color(0xFF0A0A0F),
        ),
        fontFamily: 'Roboto',
      ),
      initialBinding: AppBinding(),
      initialRoute: AppConstants.routeHome,
      getPages: [
        GetPage(
          name: AppConstants.routeHome,
          page: () => const HomePage(),
        ),
        GetPage(
          name: AppConstants.routeCamera,
          page: () => const CameraPage(),
          binding: CameraBinding(),
          transition: Transition.fadeIn,
        ),
        GetPage(
          name: AppConstants.routeSettings,
          page: () => const SettingsPage(),
          transition: Transition.rightToLeft,
        ),
      ],
    );
  }
}
