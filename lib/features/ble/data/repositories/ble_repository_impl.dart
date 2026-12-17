import 'package:iot_signals/features/ble/data/datasources/ble_datasource.dart';
import 'package:iot_signals/features/ble/domain/entities/ble_device.dart';
import 'package:iot_signals/features/ble/domain/repositories/ble_repository.dart';

/// Implementação do [BleRepository] que consome o [BleDatasource] (nativo ou
/// simulado) e entrega os dispositivos sempre ordenados do sinal mais forte
/// (RSSI mais próximo de 0) para o mais fraco.
class BleRepositoryImpl implements BleRepository {
  BleRepositoryImpl(this._datasource);

  final BleDatasource _datasource;

  @override
  Stream<List<BleDevice>> scanResultsStream() {
    return _datasource.scanResultsStream().map((devices) {
      final sorted = List<BleDevice>.from(devices)
        ..sort((a, b) => b.rssi.compareTo(a.rssi));
      return List<BleDevice>.unmodifiable(sorted);
    });
  }

  @override
  Future<void> startScan({
    Duration timeout = const Duration(seconds: 10),
  }) {
    return _datasource.startScan(timeout: timeout);
  }

  @override
  Future<void> stopScan() {
    return _datasource.stopScan();
  }
}
