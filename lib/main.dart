import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';

import 'controllers/auth_controller.dart';
import 'controllers/challenge_controller.dart';
import 'controllers/profile_controller.dart';
import 'controllers/settings_controller.dart';
import 'controllers/workout_controller.dart';
import 'core/theme/app_theme.dart';
import 'data/db/app_database.dart';
import 'data/repositories/auth_repository.dart';
import 'data/repositories/challenge_repository.dart';
import 'data/repositories/profile_repository.dart';
import 'data/repositories/workout_repository.dart';
import 'services/biometric_service.dart';
import 'services/sensors/sensor_hub.dart';
import 'ui/screens/login_screen.dart';
import 'ui/widgets/snow_overlay.dart';

/// Smart Fit Pro — Proyecto integrador Parcial 3 (UPFIM · Desarrollo de Aplicaciones Móviles)
///
/// Arquitectura por capas:
///   ui/           → pantallas (1 archivo por interfaz) y widgets reutilizables
///   controllers/  → estado y lógica de la app (ChangeNotifier + Provider)
///   domain/       → lógica pura: señales, estadísticas, política de contraseñas
///   services/     → hardware y sistema: biometría, sensores, GPS, permisos, widget, compartir
///   data/         → modelos, SQLite (v2 con migración) y repositorios
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('es');
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
  ));

  final settings = SettingsController();
  await settings.load(); // tema y nieve guardados

  final db = AppDatabase.instance;
  final authRepo = AuthRepository(db);
  final workoutRepo = WorkoutRepository(db);
  final profileRepo = ProfileRepository(db);
  final challengeRepo = ChallengeRepository(db);

  runApp(
    MultiProvider(
      providers: [
        Provider<WorkoutRepository>.value(value: workoutRepo),
        ChangeNotifierProvider.value(value: settings),
        ChangeNotifierProvider(create: (_) => AuthController(authRepo, BiometricService())),
        ChangeNotifierProvider(create: (_) => ProfileController(profileRepo)),
        ChangeNotifierProvider(create: (_) => ChallengeController(challengeRepo, workoutRepo)),
        ChangeNotifierProvider(create: (_) => WorkoutController(SensorHub(), workoutRepo)),
      ],
      child: const SmartFitProApp(),
    ),
  );
}

class SmartFitProApp extends StatefulWidget {
  const SmartFitProApp({super.key});

  @override
  State<SmartFitProApp> createState() => _SmartFitProAppState();
}

class _SmartFitProAppState extends State<SmartFitProApp> {
  AppPalette? _lastPalette;

  /// Al cambiar la paleta, marca TODO el árbol para redibujar con el nuevo color
  /// sin perder la navegación ni el estado (no se reinicia la app).
  void _rebuildAll(BuildContext context) {
    void rebuild(Element el) {
      el.markNeedsBuild();
      el.visitChildren(rebuild);
    }

    (context as Element).visitChildren(rebuild);
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsController>();
    if (_lastPalette != null && _lastPalette != settings.palette) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _rebuildAll(context);
      });
    }
    _lastPalette = settings.palette;

    return MaterialApp(
      title: 'Smart Fit Pro',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.build(settings.palette),
      home: const LoginScreen(),
      builder: (context, child) => SnowOverlay(
        enabled: settings.snowEnabled,
        density: settings.snowDensity,
        child: child ?? const SizedBox.shrink(),
      ),
    );
  }
}
