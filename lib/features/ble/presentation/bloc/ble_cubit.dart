import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:iot_signals/features/ble/domain/entities/ble_device.dart';
import 'package:iot_signals/features/ble/domain/repositories/ble_repository.dart';

part 'ble_state.dart';

/// Gerencia o ciclo de vida do scan BLE (iniciar, escutar dispositivos,
/// parar e cancelar subscriptions/timers ao fechar).
class BleCubit extends Cubit<BleState> {
  BleCubit(this._repository) : super(const BleInitial());

  static const defaultScanTimeout = Duration(seconds: 10);

  final BleRepository _repository;
  StreamSubscription<List<BleDevice>>? _subscription;
  Timer? _autoStopTimer;

  Future<void> startScan({Duration timeout = defaultScanTimeout}) async {
    await _subscription?.cancel();
    _autoStopTimer?.cancel();

    emit(const BleScanning([]));

    // Assina o stream de resultados antes de iniciar o scan para não perder
    // os primeiros dispositivos detectados.
    _subscription = _repository.scanResultsStream().listen(
      (devices) => emit(BleScanning(devices)),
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
      await _subscription?.cancel();
      _subscription = null;
      emit(BleError(error.toString().replaceFirst('Exception: ', '')));
    }
  }

  Future<void> stopScan() async {
    _autoStopTimer?.cancel();
    _autoStopTimer = null;

    final devices = switch (state) {
      BleScanning(:final devices) => devices,
      BleScanComplete(:final devices) => devices,
      _ => const <BleDevice>[],
    };

    await _repository.stopScan();
    await _subscription?.cancel();
    _subscription = null;

    if (!isClosed) {
      emit(BleScanComplete(devices));
    }
  }

  @override
  Future<void> close() async {
    _autoStopTimer?.cancel();
    await _subscription?.cancel();
    await _repository.stopScan();
    return super.close();
  }
}
