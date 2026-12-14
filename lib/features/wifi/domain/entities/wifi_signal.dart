import 'package:equatable/equatable.dart';

class WifiSignal extends Equatable {
  final String? ssid;
  final String? bssid;
  final int level;
  final int frequency;
  final int channel;
  final SecurityType securityType;
  final DateTime? timestamp;

  const WifiSignal({
    this.ssid,
    this.bssid,
    required this.level,
    required this.frequency,
    required this.channel,
    required this.securityType,
    required this.timestamp,
  });

  @override
  List<Object?> get props => [ssid, bssid, level, frequency, channel, securityType, timestamp];
}

enum SecurityType { open, wpa, wpa2, wpa3, unknown }
