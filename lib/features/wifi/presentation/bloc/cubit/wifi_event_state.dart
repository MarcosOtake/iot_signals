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

/// Estado explícito para Wi-Fi desligado ou sem conexão ativa.
/// Mantém o monitoramento escutando para retomar automaticamente quando voltar.
final class WifiEventDisconnected extends WifiEventState {
  const WifiEventDisconnected();
}

final class WifiEventLoaded extends WifiEventState {
  const WifiEventLoaded({
    required this.signal,
    required this.history,
  });

  final WifiSignal signal;
  final List<WifiSignal> history;

  @override
  List<Object?> get props => [signal, history];
}

final class WifiEventError extends WifiEventState {
  const WifiEventError(this.message);

  final String message;

  @override
  List<Object?> get props => [message];
}
