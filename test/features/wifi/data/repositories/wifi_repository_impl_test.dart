import 'package:flutter_test/flutter_test.dart';
import 'package:iot_signals/features/wifi/data/datasources/wifi_signal_datasource.dart';
import 'package:iot_signals/features/wifi/data/repositories/wifi_repository_impl.dart';
import 'package:iot_signals/features/wifi/domain/entities/wifi_signal.dart';
import 'package:mocktail/mocktail.dart';

/// Mock do datasource usando `mocktail` (dispensa geração de código).
/// Permite simular exatamente os Maps que o EventChannel Android enviaria.
class MockWifiSignalDatasource extends Mock implements WifiSignalDatasource {}

void main() {
  late MockWifiSignalDatasource datasource;
  late WifiRepositoryImpl repository;

  setUp(() {
    datasource = MockWifiSignalDatasource();
    repository = WifiRepositoryImpl(datasource);
  });

  group('WifiRepositoryImpl', () {
    test('converte Map completo do canal nativo em WifiSignal', () async {
      final timestampMs = DateTime(2026, 12, 14, 15, 0).millisecondsSinceEpoch;

      when(() => datasource.signalStream()).thenAnswer(
        (_) => Stream.value({
          'ssid': 'IoT-Lab-5G',
          'bssid': 'AA:BB:CC:DD:EE:FF',
          'level': -48,
          'frequency': 5745,
          'securityType': 'wpa2',
          'linkSpeedMbps': 866,
          'wifiStandard': 'Wi-Fi 6',
          'localIp': '192.168.0.15',
          'hasInternet': true,
          'timestamp': timestampMs,
        }),
      );

      final signal = await repository.signalStream().first;

      expect(
        signal,
        WifiSignal(
          ssid: 'IoT-Lab-5G',
          bssid: 'AA:BB:CC:DD:EE:FF',
          level: -48,
          frequency: 5745,
          channel: 149, // (5745 - 5000) ~/ 5
          securityType: SecurityType.wpa2,
          linkSpeedMbps: 866,
          wifiStandard: 'Wi-Fi 6',
          localIp: '192.168.0.15',
          hasInternet: true,
          timestamp: DateTime.fromMillisecondsSinceEpoch(timestampMs),
        ),
      );
    });

    test('calcula corretamente o canal para 2.4 GHz, canal 14, 5 GHz e inválido',
        () async {
      final now = DateTime.now().millisecondsSinceEpoch;

      when(() => datasource.signalStream()).thenAnswer(
        (_) => Stream.fromIterable([
          {'level': -50, 'frequency': 2412, 'timestamp': now}, // Canal 1 (2.4 GHz)
          {'level': -50, 'frequency': 2437, 'timestamp': now}, // Canal 6 (2.4 GHz)
          {'level': -50, 'frequency': 2484, 'timestamp': now}, // Canal 14 (Japão)
          {'level': -50, 'frequency': 5180, 'timestamp': now}, // Canal 36 (5 GHz)
          {'level': -50, 'frequency': 9999, 'timestamp': now}, // Inválido -> 0
        ]),
      );

      final signals = await repository.signalStream().toList();

      expect(signals.map((s) => s?.channel).toList(), [1, 6, 14, 36, 0]);
    });

    test('mapeia todos os tipos de segurança com fallback para unknown',
        () async {
      final now = DateTime.now().millisecondsSinceEpoch;

      when(() => datasource.signalStream()).thenAnswer(
        (_) => Stream.fromIterable([
          {'level': -50, 'frequency': 2412, 'securityType': 'open', 'timestamp': now},
          {'level': -50, 'frequency': 2412, 'securityType': 'WPA', 'timestamp': now},
          {'level': -50, 'frequency': 2412, 'securityType': 'wpa2', 'timestamp': now},
          {'level': -50, 'frequency': 2412, 'securityType': 'WPA3', 'timestamp': now},
          {'level': -50, 'frequency': 2412, 'securityType': 'desconhecido', 'timestamp': now},
          {'level': -50, 'frequency': 2412, 'securityType': null, 'timestamp': now},
        ]),
      );

      final signals = await repository.signalStream().toList();

      expect(
        signals.map((s) => s?.securityType).toList(),
        [
          SecurityType.open,
          SecurityType.wpa,
          SecurityType.wpa2,
          SecurityType.wpa3,
          SecurityType.unknown,
          SecurityType.unknown,
        ],
      );
    });

    test('trata campos opcionais nulos sem lançar exceção', () async {
      final now = DateTime.now().millisecondsSinceEpoch;

      when(() => datasource.signalStream()).thenAnswer(
        (_) => Stream.value({
          'ssid': null,
          'bssid': null,
          'level': -72,
          'frequency': 2437,
          'timestamp': now,
        }),
      );

      final signal = await repository.signalStream().first;

      expect(signal, isNotNull);
      expect(signal!.ssid, isNull);
      expect(signal.bssid, isNull);
      expect(signal.linkSpeedMbps, isNull);
      expect(signal.wifiStandard, isNull);
      expect(signal.localIp, isNull);
      expect(signal.hasInternet, isFalse);
      expect(signal.securityType, SecurityType.unknown);
    });

    test('emite null quando o evento nativo indica connected == false',
        () async {
      final now = DateTime.now().millisecondsSinceEpoch;

      when(() => datasource.signalStream()).thenAnswer(
        (_) => Stream.value({
          'connected': false,
          'timestamp': now,
        }),
      );

      final signal = await repository.signalStream().first;

      expect(signal, isNull);
    });
  });
}
