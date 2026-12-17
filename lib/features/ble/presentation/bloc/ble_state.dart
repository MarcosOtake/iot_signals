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

/// Handshake GATT em andamento com o dispositivo escolhido (ex.: ESP32-IoT-RF433).
final class BleConnecting extends BleState {
  const BleConnecting(this.device);

  final BleDevice device;

  @override
  List<Object?> get props => [device];
}

/// Conectado (ou recém-desconectado por queda de energia) ao ESP32,
/// preservando os pacotes RF 433 MHz capturados para visualização e Laudo PDF.
final class BleConnected extends BleState {
  const BleConnected({
    required this.device,
    required this.packets,
    this.isConnected = true,
  });

  final BleDevice device;

  /// Pacotes RF capturados (mais recente no índice 0).
  final List<RfPacket> packets;

  /// `false` quando o ESP32 perdeu energia ou saiu de alcance (GATT desconectado).
  final bool isConnected;

  @override
  List<Object?> get props => [device, packets, isConnected];
}

/// Erro durante verificação de permissão, Bluetooth desligado, scan ou conexão GATT.
final class BleError extends BleState {
  const BleError(this.message);

  final String message;

  @override
  List<Object?> get props => [message];
}
