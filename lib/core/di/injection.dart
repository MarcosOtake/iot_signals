import 'package:get_it/get_it.dart';
import 'package:iot_signals/features/ble/data/datasources/ble_datasource.dart';
import 'package:iot_signals/features/ble/data/datasources/simulated_ble_datasource.dart';
import 'package:iot_signals/features/ble/data/repositories/ble_repository_impl.dart';
import 'package:iot_signals/features/ble/domain/repositories/ble_repository.dart';
import 'package:iot_signals/features/ble/presentation/bloc/ble_cubit.dart';
import 'package:iot_signals/features/report/data/services/pdf_report_generator.dart';
import 'package:iot_signals/features/wifi/data/datasources/simulated_wifi_signal_datasource.dart';
import 'package:iot_signals/features/wifi/data/datasources/wifi_signal_datasource.dart';
import 'package:iot_signals/features/wifi/data/repositories/wifi_repository_impl.dart';
import 'package:iot_signals/features/wifi/domain/repositories/wifi_repository.dart';
import 'package:iot_signals/features/wifi/presentation/bloc/cubit/wifi_event_cubit.dart';

/// Instância global do Service Locator (get_it).
/// Convenção de mercado: `sl` = Service Locator.
final GetIt sl = GetIt.instance;

/// Registra todas as dependências do app antes do `runApp`.
///
/// Quando [simulationMode] é `true` (`--dart-define=SIMULATION=true`),
/// apenas os datasources são trocados pelas implementações simuladas —
/// `domain`, repositórios, Cubits e telas permanecem intactos.
void setupDependencies({bool simulationMode = false}) {
  // --- Feature: Wi-Fi ---
  sl.registerLazySingleton<WifiSignalDatasource>(
    () => simulationMode
        ? SimulatedWifiSignalDatasource()
        : NativeWifiSignalDatasource(),
  );

  sl.registerLazySingleton<WifiRepository>(
    () => WifiRepositoryImpl(sl<WifiSignalDatasource>()),
  );

  // Cubit sempre como Factory (nunca Singleton) pois é fechado junto com a tela.
  sl.registerFactory<WifiEventCubit>(
    () => WifiEventCubit(sl<WifiRepository>()),
  );

  // --- Feature: BLE ---
  sl.registerLazySingleton<BleDatasource>(
    () => simulationMode ? SimulatedBleDatasource() : NativeBleDatasource(),
  );

  sl.registerLazySingleton<BleRepository>(
    () => BleRepositoryImpl(sl<BleDatasource>()),
  );

  sl.registerFactory<BleCubit>(
    () => BleCubit(sl<BleRepository>()),
  );

  // --- Feature: Report (Laudo PDF) ---
  sl.registerLazySingleton<PdfReportGenerator>(
    () => PdfReportGenerator(),
  );
}
