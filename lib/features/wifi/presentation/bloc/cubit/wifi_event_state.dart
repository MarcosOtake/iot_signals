part of 'wifi_event_cubit.dart';

sealed class WifiEventState extends Equatable {
  const WifiEventState();

  @override
  List<Object?> get props => [];
}

final class WifiEventInitial extends WifiEventState {
  const WifiEventInitial();
}

final class WifiEventLoading extends WifiEventState {
  const WifiEventLoading();
}

final class WifiEventLoaded extends WifiEventState {
  const WifiEventLoaded(this.signal);

  final WifiSignal signal;

  @override
  List<Object?> get props => [signal];
}

final class WifiEventError extends WifiEventState {
  const WifiEventError(this.message);

  final String message;

  @override
  List<Object?> get props => [message];
}
