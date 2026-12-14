import 'package:iot_signals/app_widget.dart';
import 'package:iot_signals/core/di/injection.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  // Garante que os bindings nativos (como EventChannel) estejam prontos
  // antes de registrar dependências ou executar código assíncrono no startup.
  WidgetsFlutterBinding.ensureInitialized();

  // Permite ativar o modo simulação via CLI sem alterar código:
  // flutter run --dart-define=SIMULATION=true
  const isSimulation = bool.fromEnvironment('SIMULATION', defaultValue: false);

  // Inicializa o container de injeção de dependência (get_it).
  setupDependencies(simulationMode: isSimulation);

  runApp(AppWidget());
}
