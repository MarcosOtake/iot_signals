import 'package:get_it/get_it.dart';
import 'package:iot_signals/features/wifi/data/datasources/wifi_signal_datasource.dart';
import 'package:iot_signals/features/wifi/data/repositories/wifi_repository_impl.dart';
import 'package:iot_signals/features/wifi/domain/repositories/wifi_repository.dart';
import 'package:iot_signals/features/wifi/presentation/bloc/cubit/wifi_event_cubit.dart';

/// Instância global do Service Locator (get_it).
/// Convenção de mercado: `sl` = Service Locator.
final GetIt sl = GetIt.instance;

/// Registra todas as dependências do app antes do `runApp`.
///
/// O parâmetro [simulationMode] já deixa o container preparado para a Semana 2:
/// quando o modo simulação for ativado (ex.: emulador), trocamos apenas o
/// datasource registrado aqui, sem alterar `domain` nem `presentation`.
void setupDependencies({bool simulationMode = false}) {
  // --- Feature: Wi-Fi ---

  // Datasource: registrado pela interface (WifiSignalDatasource) como
  // LazySingleton — só é instanciado na primeira vez que alguém pedir,
  // e a mesma instância é reutilizada durante o ciclo de vida do app.
  // Quando criarmos o SimulatedWifiSignalDatasource, basta alternar aqui
  // usando `simulationMode`.
  sl.registerLazySingleton<WifiSignalDatasource>(
    () => NativeWifiSignalDatasource(),
  );

  // Repository: registrado pelo contrato de domínio (WifiRepository).
  // `sl()` resolve automaticamente o WifiSignalDatasource registrado acima.
  sl.registerLazySingleton<WifiRepository>(
    () => WifiRepositoryImpl(sl<WifiSignalDatasource>()),
  );

  // Cubit: SEMPRE registrado como Factory (nunca Singleton).
  // Motivo: o BlocProvider fecha o Cubit (`close()`) quando a tela sai da
  // árvore. Se fosse Singleton, abrir a tela de novo tentaria reutilizar um
  // Cubit já fechado, causando erro em runtime.
  sl.registerFactory<WifiEventCubit>(
    () => WifiEventCubit(sl<WifiRepository>()),
  );
}
