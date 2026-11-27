import 'package:flutter/material.dart';
import 'package:flutter_native_splash/flutter_native_splash.dart';
import 'core/constants/app_strings.dart';
import 'core/theme/app_theme.dart';
import 'providers/app_state.dart';
import 'screens/home/home_screen.dart';
import 'screens/onboarding/onboarding_screen.dart';
import 'services/nfc_service.dart';

Future<void> main() async {
  final binding = WidgetsFlutterBinding.ensureInitialized();
  // Splash с логотипом висит, пока загружаются списки (не меньше ~1 с).
  FlutterNativeSplash.preserve(widgetsBinding: binding);
  NfcService.instance.init();
  await Future.wait([
    appState.init(),
    Future<void>.delayed(const Duration(milliseconds: 1000)),
  ]);
  runApp(const MyApp());
  FlutterNativeSplash.remove();
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        return MaterialApp(
          title: AppStrings.appTitle,
          debugShowCheckedModeBanner: false,
          theme: AppTheme.darkTheme,
          // После онбординга appState.onboardingDone = true,
          // и MaterialApp сам переключается на главный экран.
          home: appState.onboardingDone
              ? const HomePage()
              : const OnboardingScreen(),
        );
      },
    );
  }
}