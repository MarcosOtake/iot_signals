import 'package:iot_signals/features/ble/domain/entities/ble_device.dart';

/// Contrato de domínio para descoberta de dispositivos BLE.
///
/// Mantém o `BleCubit` desacoplado do `flutter_blue_plus`, permitindo trocar
/// entre hardware real e modo simulação (emulador) sem alterar a UI.
abstract interface class BleRepository {
  /// Fluxo contínuo com a lista atualizada de dispositivos encontrados no scan.
  Stream<List<BleDevice>> scanResultsStream();

  /// Inicia o scan BLE por até [timeout] segundos.
  Future<void> startScan({Duration timeout = const Duration(seconds: 10)});

  /// Interrompe o scan BLE em andamento.
  Future<void> stopScan();
}
