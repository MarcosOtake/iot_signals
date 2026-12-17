import 'dart:math';

import 'package:iot_signals/features/wifi/data/datasources/wifi_signal_datasource.dart';

/// Datasource fake para rodar e demonstrar o app em emuladores ou sem hardware
/// Wi-Fi real, ativado via `--dart-define=SIMULATION=true`.
///
/// Implementa a mesma interface [WifiSignalDatasource] do canal nativo,
/// mantendo o mesmo formato de `Map<String, dynamic>` enviado pelo Kotlin.
class SimulatedWifiSignalDatasource implements WifiSignalDatasource {
  SimulatedWifiSignalDatasource({
    this.interval = const Duration(seconds: 1),
    Random? random,
  }) : _random = random ?? Random();

  /// Intervalo entre amostras emitidas no stream (padrão: 1 segundo).
  final Duration interval;
  final Random _random;

  @override
  Stream<Map<String, dynamic>> signalStream() async* {
    // Começa em um sinal bom (-58 dBm) e aplica um "passeio aleatório" suave
    // a cada tick para o gráfico oscilar de forma parecida com um ambiente real.
    var currentRssi = -58;

    while (true) {
      // Variação entre -4 e +4 dBm por amostra, travada na faixa típica de Wi-Fi.
      final delta = _random.nextInt(9) - 4;
      currentRssi = (currentRssi + delta).clamp(-90, -35);

      // Velocidade simulada acompanha a qualidade do sinal atual.
      final linkSpeedMbps = switch (currentRssi) {
        >= -55 => 866,
        >= -67 => 433,
        >= -79 => 150,
        _ => 54,
      };

      // `yield` emite a primeira leitura imediatamente (sem esperar 1s de loading)
      // e interrompe automaticamente o loop quando o consumidor cancelar o stream.
      yield <String, dynamic>{
        'connected': true,
        'ssid': 'IoT-Lab-5G (Simulado)',
        'bssid': 'AA:BB:CC:DD:EE:FF',
        'level': currentRssi,
        'frequency': 5745,
        'securityType': 'wpa3',
        'linkSpeedMbps': linkSpeedMbps,
        'wifiStandard': 'Wi-Fi 6',
        'localIp': '192.168.1.42',
        'hasInternet': true,
        'timestamp': DateTime.now().millisecondsSinceEpoch,
      };

      await Future<void>.delayed(interval);
    }
  }
}
