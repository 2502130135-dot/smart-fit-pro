import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../controllers/auth_controller.dart';
import '../../controllers/challenge_controller.dart';
import '../../controllers/profile_controller.dart';
import '../../controllers/workout_controller.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/activity_type.dart';
import 'challenges_screen.dart';
import 'dashboard_screen.dart';
import 'home_screen.dart';
import 'login_screen.dart';
import 'profile_screen.dart';
import 'stats_screen.dart';

/// Contenedor principal con navegación inferior (5 pestañas).
///
/// NOTA DE BATERÍA: no se usa IndexedStack a propósito. Al cambiar de pestaña la
/// pantalla anterior se destruye (dispose) y libera sus listeners de vista previa.
/// Solo la sesión de entrenamiento activa sigue midiendo.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  @override
  void initState() {
    super.initState();
    // Carga perfil (peso, estatura, objetivos) y retos del usuario
    // (después del primer frame para no notificar durante el build)
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final id = context.read<AuthController>().user?.id;
      if (id != null) {
        context.read<ProfileController>().load(id);
        context.read<ChallengeController>().load(id);
      }
    });
  }

  void _goTo(int i) => setState(() => _index = i);

  void _startActivity(ActivityType a) {
    context.read<WorkoutController>().setActivity(a);
    _goTo(1);
  }

  Future<void> _logout() async {
    final workout = context.read<WorkoutController>();
    if (workout.isActiveSession) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Entrenamiento en curso'),
          content: const Text('Si cierras sesión se descartará el entrenamiento actual.'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Salir')),
          ],
        ),
      );
      if (ok != true) return;
    }
    await workout.shutdown();
    if (!mounted) return;
    context.read<ProfileController>().clear();
    context.read<ChallengeController>().clear();
    context.read<AuthController>().logout();
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final running = context.select<WorkoutController, bool>((w) => w.isActiveSession);

    final pages = <Widget>[
      HomeScreen(onStartActivity: _startActivity, onOpenChallenges: () => _goTo(2)),
      const DashboardScreen(),
      const ChallengesScreen(),
      const StatsScreen(),
      ProfileScreen(onLogout: _logout),
    ];

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 20,
        title: Text.rich(
          TextSpan(children: [
            const TextSpan(text: 'SMART '),
            TextSpan(text: 'FIT', style: TextStyle(color: AppColors.accent)),
            const TextSpan(text: ' PRO', style: TextStyle(fontSize: 14, letterSpacing: 3)),
          ]),
          style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 22, fontStyle: FontStyle.italic),
        ),
        actions: [
          if (running)
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child: ActionChip(
                avatar: const Icon(Icons.fiber_manual_record, color: AppColors.danger, size: 14),
                label: const Text('En curso'),
                backgroundColor: AppColors.surfaceHigh,
                side: BorderSide.none,
                onPressed: () => _goTo(1),
              ),
            ),
        ],
      ),
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 200),
        child: KeyedSubtree(key: ValueKey(_index), child: pages[_index]),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: _goTo,
        destinations: const [
          NavigationDestination(
              icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home_rounded), label: 'Inicio'),
          NavigationDestination(
              icon: Icon(Icons.directions_run_outlined),
              selectedIcon: Icon(Icons.directions_run),
              label: 'Entrenar'),
          NavigationDestination(
              icon: Icon(Icons.emoji_events_outlined),
              selectedIcon: Icon(Icons.emoji_events),
              label: 'Retos'),
          NavigationDestination(
              icon: Icon(Icons.bar_chart_outlined),
              selectedIcon: Icon(Icons.bar_chart_rounded),
              label: 'Estadísticas'),
          NavigationDestination(
              icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person), label: 'Perfil'),
        ],
      ),
    );
  }
}
