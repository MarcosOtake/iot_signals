import 'dart:async';
import 'dart:math';

import 'package:iot_signals/features/ble/data/datasources/ble_datasource.dart';
import 'package:iot_signals/features/ble/domain/entities/ble_device.dart';
import 'package:iot_signals/features/ble/domain/entities/rf_packet.dart';

/// Datasource fake de BLE para rodar e demonstrar o app em emuladores
/// (`flutter run --dart-define=SIMULATION=true`), simulando sensores IoT
/// próximos (incluindo o ESP32-IoT-RF433) e pacotes RF 433 MHz ao conectar.
class SimulatedBleDatasource implements BleDatasource {
  SimulatedBleDatasource({
    this.tickInterval = const Duration(seconds: 1),
    Random? random,
  }) : _random = random ?? Random();

  final Duration tickInterval;
  final Random _random;

  final _controller = StreamController<List<BleDevice>>.broadcast();
  StreamController<RfPacket>? _rfController;
  Timer? _tickTimer;
  Timer? _timeoutTimer;
  Timer? _rfTimer;

  // Catálogo base de dispositivos simulados com RSSI inicial distinto.
  final List<_SimulatedSeed> _seeds = [
    _SimulatedSeed('24:6F:28:AA:11:01', 'ESP32-IoT-RF433', -49, true),
    _SimulatedSeed('24:6F:28:BB:22:02', 'ESP32-Relay-01', -64, true),
    _SimulatedSeed('D0:39:72:CC:33:03', 'Beacon-Entrada', -74, false),
    _SimulatedSeed('A4:C1:38:DD:44:04', 'Sensor-Umidade-BLE', -83, true),
  ];

  @override
  Stream<List<BleDevice>> scanResultsStream() => _controller.stream;

  @override
  Future<void> startScan({
    Duration timeout = const Duration(seconds: 10),
  }) async {
    await stopScan();

    var discoveredCount = 1;
    _emitDevices(discoveredCount);

    _tickTimer = Timer.periodic(tickInterval, (_) {
      if (discoveredCount < _seeds.length) {
        discoveredCount++;
      }
      _emitDevices(discoveredCount);
    });

    _timeoutTimer = Timer(timeout, () {
      stopScan();
    });
  }

  @override
  Future<void> stopScan() async {
    _tickTimer?.cancel();
    _tickTimer = null;
    _timeoutTimer?.cancel();
    _timeoutTimer = null;
  }

  @override
  Future<Stream<RfPacket>> connectToRf(String deviceId) async {
    await disconnect(deviceId);

    // Simula latência realista de conexão GATT (~400 ms).
    await Future<void>.delayed(const Duration(milliseconds: 400));

    final controller = StreamController<RfPacket>();
    _rfController = controller;
    var counter = 1;

    // Emite um pacote RF 433 MHz simulado a cada 2 segundos.
    _rfTimer = Timer.periodic(const Duration(seconds: 2), (_) {
      if (!controller.isClosed) {
        controller.add(
          RfPacket(
            code: 5592320 + counter++,
            bits: 24,
            protocol: 1,
            source: 'sim_rf433',
            receivedAt: DateTime.now(),
          ),
        );
      }
    });

    return controller.stream;
  }

  @override
  Future<void> disconnect(String deviceId) async {
    _rfTimer?.cancel();
    _rfTimer = null;
    await _rfController?.close();
    _rfController = null;
  }

  void _emitDevices(int count) {
    final now = DateTime.now();
    final devices = <BleDevice>[];

    for (var i = 0; i < count; i++) {
      final seed = _seeds[i];
      final delta = _random.nextInt(7) - 3;
      seed.currentRssi = (seed.currentRssi + delta).clamp(-98, -35);

      devices.add(
        BleDevice(
          id: seed.id,
          name: seed.name,
          rssi: seed.currentRssi,
          isConnectable: seed.isConnectable,
          lastSeen: now,
        ),
      );
    }

    if (!_controller.isClosed) {
      _controller.add(devices);
    }
  }
}

class _SimulatedSeed {
  _SimulatedSeed(this.id, this.name, this.currentRssi, this.isConnectable);

  final String id;
  final String name;
  int currentRssi;
  final bool isConnectable;
}
