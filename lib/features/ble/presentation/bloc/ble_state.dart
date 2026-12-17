part of 'ble_cubit.dart';

sealed class BleState extends Equatable {
  const BleState();

  @override
  List<Object?> get props => [];
}

/// Estado inicial antes do primeiro scan.
final class BleInitial extends BleState {
  const BleInitial();
}

/// Scan em andamento; exibe os dispositivos já encontrados em tempo real.
final class BleScanning extends BleState {
  const BleScanning(this.devices);

  final List<BleDevice> devices;

  @override
  List<Object?> get props => [devices];
}

/// Scan finalizado ou interrompido pelo usuário, mantendo os resultados na tela.
final class BleScanComplete extends BleState {
  const BleScanComplete(this.devices);

  final List<BleDevice> devices;

  @override
  List<Object?> get props => [devices];
}

/// Erro durante verificação de permissão, Bluetooth desligado ou scan.
final class BleError extends BleState {
  const BleError(this.message);

  final String message;

  @override
  List<Object?> get props => [message];
}
