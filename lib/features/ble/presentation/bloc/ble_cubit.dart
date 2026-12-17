import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:iot_signals/features/ble/domain/entities/ble_device.dart';
import 'package:iot_signals/features/ble/domain/entities/rf_packet.dart';
import 'package:iot_signals/features/ble/domain/repositories/ble_repository.dart';

part 'ble_state.dart';

/// Gerencia o ciclo de vida do scan BLE e da conexão GATT com o ESP32
/// para recepção de pacotes RF 433 MHz em tempo real.
class BleCubit extends Cubit<BleState> {
  BleCubit(this._repository) : super(const BleInitial());

  static const defaultScanTimeout = Duration(seconds: 10);
  static const int maxPackets = 50;

  final BleRepository _repository;
  StreamSubscription<List<BleDevice>>? _scanSubscription;
  StreamSubscription<RfPacket>? _rfSubscription;
  Timer? _autoStopTimer;
  List<BleDevice> _lastScannedDevices = const [];
  BleDevice? _connectedDevice;

  Future<void> startScan({Duration timeout = defaultScanTimeout}) async {
    await _scanSubscription?.cancel();
    _autoStopTimer?.cancel();

    emit(const BleScanning([]));

    // Assina o stream de resultados antes de iniciar o scan para não perder
    // os primeiros dispositivos detectados.
    _scanSubscription = _repository.scanResultsStream().listen(
      (devices) {
        _lastScannedDevices = devices;
        emit(BleScanning(devices));
      },
      onError: (Object error) => emit(BleError(error.toString())),
    );

    try {
      await _repository.startScan(timeout: timeout);

      // Ao final do timeout, transita o estado para BleScanComplete mantendo
      // a última lista de dispositivos na tela.
      _autoStopTimer = Timer(timeout, () {
        if (!isClosed && state is BleScanning) {
          final currentDevices = (state as BleScanning).devices;
          emit(BleScanComplete(currentDevices));
        }
      });
    } catch (error) {
      await _scanSubscription?.cancel();
      _scanSubscription = null;
      emit(BleError(error.toString().replaceFirst('Exception: ', '')));
    }
  }

  Future<void> stopScan() async {
    _autoStopTimer?.cancel();
    _autoStopTimer = null;

    final devices = switch (state) {
      BleScanning(:final devices) => devices,
      BleScanComplete(:final devices) => devices,
      _ => _lastScannedDevices,
    };

    await _repository.stopScan();
    await _scanSubscription?.cancel();
    _scanSubscription = null;

    if (!isClosed) {
      emit(BleScanComplete(devices));
    }
  }

  /// Para qualquer scan ativo, conecta ao [device] via GATT e escuta os
  /// pacotes RF 433 MHz enviados por Notify pelo ESP32.
  Future<void> connectToDevice(BleDevice device) async {
    _autoStopTimer?.cancel();
    _autoStopTimer = null;
    await _scanSubscription?.cancel();
    _scanSubscription = null;
    await _repository.stopScan();
    await _rfSubscription?.cancel();
    _rfSubscription = null;

    emit(BleConnecting(device));

    try {
      final rfStream = await _repository.connectToRf(device.id);
      _connectedDevice = device;

      emit(BleConnected(device: device, packets: const []));

      _rfSubscription = rfStream.listen(
        (packet) {
          final current = state;
          if (current is! BleConnected) return;
          // Insere o pacote mais recente no topo da lista (limitado a maxPackets).
          final updated = [packet, ...current.packets];
          final trimmed = updated.length > maxPackets
              ? updated.sublist(0, maxPackets)
              : updated;
          emit(
            BleConnected(
              device: device,
              packets: List<RfPacket>.unmodifiable(trimmed),
              isConnected: true,
            ),
          );
        },
        onError: (Object error) => emit(BleError(error.toString())),
        // Quando o stream fecha inesperadamente (ex.: ESP32 desligado da tomada),
        // sinalizamos `isConnected: false` sem apagar os pacotes já capturados.
        onDone: () {
          final current = state;
          if (!isClosed && current is BleConnected && current.isConnected) {
            _connectedDevice = null;
            emit(
              BleConnected(
                device: current.device,
                packets: current.packets,
                isConnected: false,
              ),
            );
          }
        },
      );
    } catch (error) {
      _connectedDevice = null;
      emit(BleError(error.toString().replaceFirst('Exception: ', '')));
    }
  }

  /// Encerra a conexão GATT ativa e retorna para a última lista escaneada.
  Future<void> disconnectDevice() async {
    await _rfSubscription?.cancel();
    _rfSubscription = null;

    final device = _connectedDevice;
    _connectedDevice = null;
    if (device != null) {
      await _repository.disconnect(device.id);
    }

    if (!isClosed) {
      emit(
        _lastScannedDevices.isEmpty
            ? const BleInitial()
            : BleScanComplete(_lastScannedDevices),
      );
    }
  }

  @override
  Future<void> close() async {
    _autoStopTimer?.cancel();
    await _scanSubscription?.cancel();
    await _rfSubscription?.cancel();
    await _repository.stopScan();
    if (_connectedDevice != null) {
      await _repository.disconnect(_connectedDevice!.id);
    }
    return super.close();
  }
}
