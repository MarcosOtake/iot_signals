import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:iot_signals/features/wifi/domain/entities/wifi_signal.dart';
import 'package:iot_signals/features/wifi/domain/repositories/wifi_repository.dart';

part 'wifi_event_state.dart';

class WifiEventCubit extends Cubit<WifiEventState> {
  WifiEventCubit(this._repository) : super(const WifiEventInitial());

  final WifiRepository _repository;
  StreamSubscription<WifiSignal>? _subscription;

  Future<void> startMonitoring() async {
    emit(const WifiEventLoading());
    await _subscription?.cancel();

    _subscription = _repository.signalStream().listen(
      (signal) => emit(WifiEventLoaded(signal)),
      onError: (Object error) => emit(WifiEventError(error.toString())),
    );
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
