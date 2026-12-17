import 'package:equatable/equatable.dart';

/// Entidade de domínio que representa um dispositivo Bluetooth Low Energy (BLE)
/// encontrado durante o scan.
/// Camada pura (sem dependência de `flutter_blue_plus` ou Flutter).
class BleDevice extends Equatable {
  /// Identificador único do dispositivo (no Android costuma ser o MAC address).
  final String id;

  /// Nome anunciado pelo dispositivo (ex.: "ESP32-Temp-01") ou fallback.
  final String name;

  /// Intensidade do sinal recebido (RSSI) em dBm.
  final int rssi;

  /// Indica se o dispositivo aceita conexão GATT (útil quando o ESP32 chegar).
  final bool isConnectable;

  /// Momento da última detecção no scan.
  final DateTime lastSeen;

  const BleDevice({
    required this.id,
    required this.name,
    required this.rssi,
    required this.isConnectable,
    required this.lastSeen,
  });

  @override
  List<Object?> get props => [id, name, rssi, isConnectable, lastSeen];
}
