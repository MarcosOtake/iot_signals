import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:iot_signals/features/wifi/domain/entities/wifi_signal.dart';
import 'package:iot_signals/features/wifi/domain/repositories/wifi_repository.dart';

part 'wifi_event_state.dart';

class WifiEventCubit extends Cubit<WifiEventState> {
  WifiEventCubit(this._repository) : super(const WifiEventInitial());

  static const int maxHistoryLength = 30;

  final WifiRepository _repository;
  StreamSubscription<WifiSignal?>? _subscription;

  Future<void> startMonitoring() async {
    emit(const WifiEventLoading());
    await _subscription?.cancel();

    _subscription = _repository.signalStream().listen(
      _onSignalReceived,
      onError: (Object error) => emit(WifiEventError(error.toString())),
    );
  }

  void _onSignalReceived(WifiSignal? signal) {
    // Quando o repositório emite `null`, o Wi-Fi foi desligado ou desconectado.
    // Emitimos WifiEventDisconnected (o Equatable evita rebuilds repetidos a cada 1s).
    if (signal == null) {
      emit(const WifiEventDisconnected());
      return;
    }

    final currentState = state;
    final previousHistory = currentState is WifiEventLoaded ? currentState.history : const <WifiSignal>[];

    final updated = [...previousHistory, signal];
    final trimmed = updated.length > maxHistoryLength ? updated.sublist(updated.length - maxHistoryLength) : updated;

    emit(WifiEventLoaded(signal: signal, history: List<WifiSignal>.unmodifiable(trimmed)));
  }

  Future<void> stopMonitoring() async {
    await _subscription?.cancel();
    _subscription = null;
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }
}
