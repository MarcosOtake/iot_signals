import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:iot_signals/features/ble/domain/entities/ble_device.dart';
import 'package:permission_handler/permission_handler.dart';

/// Contrato de acesso ao hardware BLE (real ou simulado).
abstract interface class BleDatasource {
  Stream<List<BleDevice>> scanResultsStream();

  Future<void> startScan({Duration timeout = const Duration(seconds: 10)});

  Future<void> stopScan();
}

/// Implementação nativa usando `flutter_blue_plus` + `permission_handler`.
class NativeBleDatasource implements BleDatasource {
  @override
  Stream<List<BleDevice>> scanResultsStream() {
    return FlutterBluePlus.scanResults.map(
      (results) => results.map(_mapScanResult).toList(),
    );
  }

  @override
  Future<void> startScan({
    Duration timeout = const Duration(seconds: 10),
  }) async {
    // 1. Verifica suporte a Bluetooth no dispositivo.
    final isSupported = await FlutterBluePlus.isSupported;
    if (!isSupported) {
      throw Exception('Bluetooth não suportado neste dispositivo.');
    }

    // 2. Solicita permissões BLE em runtime (obrigatórias no Android 12+/13).
    final permissions = await [
      Permission.bluetoothScan,
      Permission.bluetoothConnect,
    ].request();

    final scanGranted = permissions[Permission.bluetoothScan]?.isGranted ?? false;
    final connectGranted =
        permissions[Permission.bluetoothConnect]?.isGranted ?? false;

    if (!scanGranted || !connectGranted) {
      throw Exception(
        'Permissões de Bluetooth (Scan/Connect) negadas pelo usuário.',
      );
    }

    // 3. Verifica se o adaptador Bluetooth está ligado.
    final adapterState = await FlutterBluePlus.adapterState.first;
    if (adapterState != BluetoothAdapterState.on) {
      throw Exception('Ligue o Bluetooth do aparelho para iniciar o scan.');
    }

    // 4. Inicia o scan com timeout para economizar bateria.
    await FlutterBluePlus.startScan(timeout: timeout);
  }

  @override
  Future<void> stopScan() async {
    await FlutterBluePlus.stopScan();
  }

  BleDevice _mapScanResult(ScanResult result) {
    final advName = result.advertisementData.advName.trim();
    final platformName = result.device.platformName.trim();
    final resolvedName = advName.isNotEmpty
        ? advName
        : (platformName.isNotEmpty ? platformName : 'Dispositivo sem nome');

    return BleDevice(
      id: result.device.remoteId.str,
      name: resolvedName,
      rssi: result.rssi,
      isConnectable: result.advertisementData.connectable,
      lastSeen: result.timeStamp,
    );
  }
}
