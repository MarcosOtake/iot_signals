import 'package:iot_signals/features/ble/domain/entities/ble_device.dart';
import 'package:iot_signals/features/ble/domain/entities/rf_packet.dart';

/// Contrato de domínio para descoberta de dispositivos BLE e leitura de
/// pacotes RF 433 MHz retransmitidos pelo ESP32 via GATT Notify.
abstract interface class BleRepository {
  /// Fluxo contínuo com a lista atualizada de dispositivos encontrados no scan.
  Stream<List<BleDevice>> scanResultsStream();

  /// Inicia o scan BLE por até [timeout] segundos.
  Future<void> startScan({Duration timeout = const Duration(seconds: 10)});

  /// Interrompe o scan BLE em andamento.
  Future<void> stopScan();

  /// Conecta ao dispositivo [deviceId], descobre o serviço RF 433 MHz,
  /// habilita notificações GATT e devolve o stream de pacotes recebidos.
  Future<Stream<RfPacket>> connectToRf(String deviceId);

  /// Desconecta do dispositivo BLE ativo.
  Future<void> disconnect(String deviceId);
}
