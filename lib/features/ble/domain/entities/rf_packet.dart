import 'package:equatable/equatable.dart';

/// Entidade de domínio que representa um pacote RF 433 MHz recebido do ESP32
/// via notificação BLE (GATT Notify).
class RfPacket extends Equatable {
  /// Código decimal decodificado pelo `rc-switch` (ex.: 5592321).
  final int code;

  /// Comprimento do quadro em bits (ex.: 24 bits).
  final int bits;

  /// Protocolo identificado pelo `rc-switch` (ex.: 1).
  final int protocol;

  /// Origem do evento enviada pelo firmware (`"rf433"`, `"boot_test"`, `"sim_rf433"`).
  final String source;

  /// Momento em que o pacote chegou ao app.
  final DateTime receivedAt;

  const RfPacket({
    required this.code,
    required this.bits,
    required this.protocol,
    required this.source,
    required this.receivedAt,
  });

  /// Representação hexadecimal formatada (ex.: `0x555501`).
  String get hexCode => '0x${code.toRadixString(16).toUpperCase()}';

  @override
  List<Object?> get props => [code, bits, protocol, source, receivedAt];
}
