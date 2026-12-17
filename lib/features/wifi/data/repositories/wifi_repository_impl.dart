import 'package:iot_signals/features/wifi/data/datasources/wifi_signal_datasource.dart';
import 'package:iot_signals/features/wifi/domain/entities/wifi_signal.dart';
import 'package:iot_signals/features/wifi/domain/repositories/wifi_repository.dart';

class WifiRepositoryImpl implements WifiRepository {
  WifiRepositoryImpl(this._datasource);

  final WifiSignalDatasource _datasource;

  @override
  Stream<WifiSignal?> signalStream() {
    return _datasource.signalStream().map(_mapToWifiSignal);
  }

  /// Converte o Map cru vindo do EventChannel (ou do datasource simulado)
  /// na entidade de domínio [WifiSignal], ou `null` se o Wi-Fi estiver
  /// desconectado (`connected == false`).
  WifiSignal? _mapToWifiSignal(Map<String, dynamic> map) {
    if (map['connected'] == false) return null;

    final frequency = (map['frequency'] as num?)?.toInt() ?? 0;

    return WifiSignal(
      ssid: map['ssid'] as String?,
      bssid: map['bssid'] as String?,
      level: (map['level'] as num?)?.toInt() ?? 0,
      frequency: frequency,
      channel: _frequencyToChannel(frequency),
      securityType: _parseSecurityType(map['securityType'] as String?),
      // Novos campos enriquecidos vindos do WifiInfo / LinkProperties / Capabilities:
      linkSpeedMbps: (map['linkSpeedMbps'] as num?)?.toInt(),
      wifiStandard: map['wifiStandard'] as String?,
      localIp: map['localIp'] as String?,
      hasInternet: map['hasInternet'] as bool? ?? false,
      timestamp: DateTime.fromMillisecondsSinceEpoch(
        (map['timestamp'] as num).toInt(),
      ),
    );
  }

  SecurityType _parseSecurityType(String? raw) {
    return switch (raw?.toLowerCase()) {
      'open' => SecurityType.open,
      'wpa' => SecurityType.wpa,
      'wpa2' => SecurityType.wpa2,
      'wpa3' => SecurityType.wpa3,
      _ => SecurityType.unknown,
    };
  }

  int _frequencyToChannel(int frequency) {
    if (frequency == 2484) return 14;
    if (frequency >= 2412 && frequency < 2484) {
      return (frequency - 2407) ~/ 5;
    }
    if (frequency >= 5170 && frequency <= 5825) {
      return (frequency - 5000) ~/ 5;
    }
    return 0;
  }
}
