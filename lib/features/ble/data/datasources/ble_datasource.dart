import 'dart:async';
import 'dart:convert';

import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:iot_signals/features/ble/domain/entities/ble_device.dart';
import 'package:iot_signals/features/ble/domain/entities/rf_packet.dart';
import 'package:permission_handler/permission_handler.dart';

/// Contrato de acesso ao hardware BLE (real ou simulado).
abstract interface class BleDatasource {
  Stream<List<BleDevice>> scanResultsStream();

  Future<void> startScan({Duration timeout = const Duration(seconds: 10)});

  Future<void> stopScan();

  Future<Stream<RfPacket>> connectToRf(String deviceId);

  Future<void> disconnect(String deviceId);
}

/// Implementação nativa usando `flutter_blue_plus` + `permission_handler`.
class NativeBleDatasource implements BleDatasource {
  /// UUIDs idênticos aos definidos em `firmware/esp32_rf433/src/main.cpp`.
  static const String rfServiceUuid = '4fafc201-1fb5-459e-8fcc-c5c9c331914b';
  static const String rfCharUuid = 'beb5483e-36e1-4688-b7f5-ea07361b26a8';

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

  @override
  Future<Stream<RfPacket>> connectToRf(String deviceId) async {
    final device = BluetoothDevice.fromId(deviceId);

    // No flutter_blue_plus 2.x, o parâmetro `license` é obrigatório no connect().
    // Capturamos erros nativos/timeout para não vazar exceções técnicas cruas na UI.
    try {
      await device.connect(
        license: License.nonprofit,
        timeout: const Duration(seconds: 10),
      );
    } on TimeoutException {
      throw Exception(
        'Tempo esgotado ao conectar. Verifique se o dispositivo está ligado e próximo.',
      );
    } on FlutterBluePlusException {
      throw Exception(
        'Não foi possível conectar ao dispositivo. Verifique se ele está ligado e próximo.',
      );
    }

    final services = await device.discoverServices();
    final targetServiceUuid = Guid(rfServiceUuid);
    final targetCharUuid = Guid(rfCharUuid);

    BluetoothCharacteristic? rfChar;
    for (final service in services) {
      if (service.uuid == targetServiceUuid) {
        for (final characteristic in service.characteristics) {
          if (characteristic.uuid == targetCharUuid) {
            rfChar = characteristic;
            break;
          }
        }
      }
    }

    if (rfChar == null) {
      await device.disconnect();
      throw Exception(
        'Serviço RF 433 MHz não encontrado neste dispositivo. Conecte-se ao ESP32-IoT-RF433.',
      );
    }

    // Habilita GATT Notify (escreve no descritor 0x2902 do ESP32).
    await rfChar.setNotifyValue(true);

    // Encapsula as notificações GATT em um StreamController que também escuta
    // `device.connectionState`: se o ESP32 perder energia ou sair de alcance,
    // o Android emite `disconnected` e fechamos o stream para avisar a UI.
    final controller = StreamController<RfPacket>();
    late final StreamSubscription<List<int>> valueSub;
    late final StreamSubscription<BluetoothConnectionState> connSub;

    valueSub = rfChar.onValueReceived.listen(
      (bytes) {
        final packet = _parseRfPayload(bytes);
        if (packet != null && !controller.isClosed) {
          controller.add(packet);
        }
      },
      onError: (Object error, StackTrace stackTrace) {
        if (!controller.isClosed) {
          controller.addError(error, stackTrace);
        }
      },
    );

    connSub = device.connectionState.listen((connState) {
      if (connState == BluetoothConnectionState.disconnected &&
          !controller.isClosed) {
        controller.close();
      }
    });

    controller.onCancel = () async {
      await valueSub.cancel();
      await connSub.cancel();
    };

    return controller.stream;
  }

  @override
  Future<void> disconnect(String deviceId) async {
    final device = BluetoothDevice.fromId(deviceId);
    await device.disconnect();
  }

  /// Faz o parse do JSON compacto enviado pelo ESP32:
  /// `{"code":5592321,"bits":24,"proto":1,"src":"rf433"}`
  RfPacket? _parseRfPayload(List<int> bytes) {
    if (bytes.isEmpty) return null;
    try {
      final raw = utf8.decode(bytes);
      final json = jsonDecode(raw);
      if (json is! Map<String, dynamic> || json['code'] == null) {
        return null;
      }
      return RfPacket(
        code: (json['code'] as num).toInt(),
        bits: (json['bits'] as num?)?.toInt() ?? 24,
        protocol: (json['proto'] as num?)?.toInt() ?? 1,
        source: json['src'] as String? ?? 'rf433',
        receivedAt: DateTime.now(),
      );
    } catch (_) {
      return null;
    }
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
