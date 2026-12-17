import 'package:iot_signals/features/ble/domain/entities/ble_device.dart';
import 'package:iot_signals/features/ble/domain/entities/rf_packet.dart';
import 'package:iot_signals/features/wifi/domain/entities/wifi_signal.dart';

/// Snapshot consolidado de dados (Wi-Fi + BLE + RF 433 MHz) usado para gerar o laudo em PDF.
///
/// Concentra também os cálculos estatísticos (mín/média/máx de RSSI) e o
/// parecer técnico automático em Dart puro, facilitando os testes unitários.
class SignalReportData {
  const SignalReportData({
    required this.generatedAt,
    required this.currentWifi,
    required this.wifiHistory,
    required this.bleDevices,
    this.rfPackets = const [],
  });

  final DateTime generatedAt;
  final WifiSignal? currentWifi;
  final List<WifiSignal> wifiHistory;
  final List<BleDevice> bleDevices;
  final List<RfPacket> rfPackets;

  /// Menor RSSI (pior sinal) registrado no histórico atual.
  int? get minRssi {
    if (wifiHistory.isEmpty) return currentWifi?.level;
    return wifiHistory.map((s) => s.level).reduce((a, b) => a < b ? a : b);
  }

  /// Maior RSSI (melhor sinal) registrado no histórico atual.
  int? get maxRssi {
    if (wifiHistory.isEmpty) return currentWifi?.level;
    return wifiHistory.map((s) => s.level).reduce((a, b) => a > b ? a : b);
  }

  /// Média de RSSI das amostras coletadas.
  double? get avgRssi {
    if (wifiHistory.isEmpty) return currentWifi?.level.toDouble();
    final sum = wifiHistory.fold<int>(0, (acc, s) => acc + s.level);
    return sum / wifiHistory.length;
  }

  /// Parecer técnico automático baseado na faixa de RSSI Wi-Fi.
  String get wifiDiagnosis {
    final wifi = currentWifi;
    if (wifi == null) {
      return 'Sem conexao Wi-Fi ativa no momento da emissao do laudo.';
    }
    if (wifi.level >= -55) {
      return 'Sinal Wi-Fi excelente (${wifi.level} dBm). Ambiente adequado para comunicacao IoT estavel.';
    }
    if (wifi.level >= -67) {
      return 'Sinal Wi-Fi bom (${wifi.level} dBm). Estavel para a maioria dos dispositivos IoT.';
    }
    if (wifi.level >= -79) {
      return 'Sinal Wi-Fi regular (${wifi.level} dBm). Pode haver oscilacao ou perda de pacotes em sensores distantes.';
    }
    return 'Sinal Wi-Fi fraco (${wifi.level} dBm). Recomenda-se aproximar o roteador ou instalar um repetidor.';
  }
}
