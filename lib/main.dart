import 'dart:async';
import 'dart:ui';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:onesignal_flutter/onesignal_flutter.dart';
import 'core/app_config.dart';
import 'core/theme_engine.dart';
import 'screens/splash_screen.dart';
import 'state/miss_you_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);

  try {
    await Firebase.initializeApp();
    FlutterError.onError = FirebaseCrashlytics.instance.recordFlutterFatalError;
    PlatformDispatcher.instance.onError = (error, stack) {
      FirebaseCrashlytics.instance.recordError(error, stack, fatal: true);
      return true;
    };
  } catch (_) {}

  try {
    OneSignal.initialize(AppConfig.oneSignalAppId);
  } catch (_) {}

  final controller = MissYouController();
  // Only fast local SharedPreferences load — ZERO network waits so offline opens instantly!
  await controller.loadFastLocalState();

  runApp(MissYouApp(controller: controller));

  // Start Firebase sync, OneSignal login & GitHub update watcher in background
  unawaited(controller.startBackgroundServices());
}

class MissYouApp extends StatefulWidget {
  final MissYouController controller;
  const MissYouApp({super.key, required this.controller});

  @override
  State<MissYouApp> createState() => _MissYouAppState();
}

class _MissYouAppState extends State<MissYouApp> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    widget.controller.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    widget.controller.handleLifecycleChanged(state);
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.controller,
      builder: (context, _) {
        final p = widget.controller.palette;
        SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          systemNavigationBarColor: Colors.transparent,
          statusBarIconBrightness: p.isLight ? Brightness.dark : Brightness.light,
          systemNavigationBarIconBrightness: p.isLight ? Brightness.dark : Brightness.light,
        ));
        return MaterialApp(
          title: 'Miss You',
          debugShowCheckedModeBanner: false,
          theme: ThemeEngine.buildMaterialTheme(p),
          home: SplashScreen(controller: widget.controller),
        );
      },
    );
  }
}
