import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:iot_signals/features/ble/domain/entities/ble_device.dart';
import 'package:iot_signals/features/report/data/services/pdf_report_generator.dart';
import 'package:iot_signals/features/report/domain/entities/signal_report_data.dart';
import 'package:iot_signals/features/wifi/domain/entities/wifi_signal.dart';

WifiSignal _makeSignal(int level, {int second = 0}) {
  return WifiSignal(
    ssid: 'IoT-Lab-5G',
    level: level,
    frequency: 5745,
    channel: 149,
    securityType: SecurityType.wpa2,
    linkSpeedMbps: 866,
    wifiStandard: 'Wi-Fi 6',
    localIp: '192.168.0.15',
    hasInternet: true,
    timestamp: DateTime(2026, 12, 17, 13, 0, second),
  );
}

void main() {
  group('SignalReportData', () {
    test('calcula corretamente min, max, media de RSSI e diagnostico', () {
      final history = [
        _makeSignal(-45, second: 1),
        _makeSignal(-55, second: 2),
        _makeSignal(-65, second: 3),
      ];

      final data = SignalReportData(
        generatedAt: DateTime(2026, 12, 17, 13, 0, 3),
        currentWifi: history.last,
        wifiHistory: history,
        bleDevices: const [],
      );

      expect(data.minRssi, -65);
      expect(data.maxRssi, -45);
      expect(data.avgRssi, closeTo(-55.0, 0.01));
      expect(data.wifiDiagnosis, contains('bom'));
    });

    test('retorna diagnostico adequado quando Wi-Fi esta desconectado', () {
      final data = SignalReportData(
        generatedAt: DateTime(2026, 12, 17, 13, 0),
        currentWifi: null,
        wifiHistory: const [],
        bleDevices: const [],
      );

      expect(data.minRssi, isNull);
      expect(data.maxRssi, isNull);
      expect(data.avgRssi, isNull);
      expect(data.wifiDiagnosis, contains('Sem conexao Wi-Fi'));
    });
  });

  group('PdfReportGenerator', () {
    final generator = PdfReportGenerator();

    test('gera bytes de PDF valido com dados completos de Wi-Fi e BLE',
        () async {
      final history = [
        _makeSignal(-48, second: 1),
        _makeSignal(-52, second: 2),
      ];
      final bleDevices = [
        BleDevice(
          id: '24:6F:28:AA:11:01',
          name: 'ESP32-Temp-Lab',
          rssi: -52,
          isConnectable: true,
          lastSeen: DateTime(2026, 12, 17, 13, 0, 2),
        ),
      ];

      final bytes = await generator.generate(
        SignalReportData(
          generatedAt: DateTime(2026, 12, 17, 13, 0, 2),
          currentWifi: history.last,
          wifiHistory: history,
          bleDevices: bleDevices,
        ),
      );

      expect(bytes, isNotEmpty);
      // Todo documento PDF valido inicia com a assinatura ASCII "%PDF-".
      expect(ascii.decode(bytes.sublist(0, 5)), '%PDF-');
    });

    test('gera PDF valido mesmo sem Wi-Fi conectado e sem dispositivos BLE',
        () async {
      final bytes = await generator.generate(
        SignalReportData(
          generatedAt: DateTime(2026, 12, 17, 13, 0),
          currentWifi: null,
          wifiHistory: const [],
          bleDevices: const [],
        ),
      );

      expect(bytes, isNotEmpty);
      expect(ascii.decode(bytes.sublist(0, 5)), '%PDF-');
    });
  });
}
