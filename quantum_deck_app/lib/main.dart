import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'engine/game_controller.dart';
import 'models/player_model.dart';
import 'screens/game_table_screen.dart';
import 'screens/home_screen.dart';
import 'theme/quantum_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Lock Quantum Deck strictly to Android landscape command-deck mode.
  await SystemChrome.setPreferredOrientations(const [
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);

  runApp(const QuantumDeckApp());
}

class QuantumDeckApp extends StatefulWidget {
  const QuantumDeckApp({super.key});

  @override
  State<QuantumDeckApp> createState() => _QuantumDeckAppState();
}

class _QuantumDeckAppState extends State<QuantumDeckApp> {
  final QuantumGameController _controller = QuantumGameController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Quantum Deck: Marriage Protocol',
      debugShowCheckedModeBanner: false,
      theme: QuantumTheme.buildTheme(),
      home: ListenableBuilder(
        listenable: _controller,
        builder: (context, _) {
          if (_controller.phase == GamePhase.lobby) {
            return HomeScreen(controller: _controller);
          }
          return GameTableScreen(controller: _controller);
        },
      ),
    );
  }
}
