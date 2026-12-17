import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:iot_signals/core/di/injection.dart';
import 'package:iot_signals/core/presentation/home_page.dart';
import 'package:iot_signals/features/ble/presentation/bloc/ble_cubit.dart';
import 'package:iot_signals/features/wifi/presentation/bloc/cubit/wifi_event_cubit.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  // Garante que os bindings nativos (EventChannel / BLE) estejam prontos
  // antes de registrar dependências.
  WidgetsFlutterBinding.ensureInitialized();

  // Permite ativar o modo simulação (Wi-Fi + BLE) via CLI sem alterar código:
  // flutter run --dart-define=SIMULATION=true
  const isSimulation = bool.fromEnvironment('SIMULATION', defaultValue: false);

  setupDependencies(simulationMode: isSimulation);

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'IoT Signals',
      theme: ThemeData(colorScheme: .fromSeed(seedColor: Colors.deepPurple)),
      // MultiBlocProvider fornece os Cubits das duas features para a HomePage.
      home: MultiBlocProvider(
        providers: [
          BlocProvider(
            create: (_) => sl<WifiEventCubit>()..startMonitoring(),
          ),
          BlocProvider(
            create: (_) => sl<BleCubit>(),
          ),
        ],
        child: const HomePage(),
      ),
    );
  }
}
