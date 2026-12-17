import 'dart:typed_data';

import 'package:iot_signals/features/ble/domain/entities/ble_device.dart';
import 'package:iot_signals/features/ble/domain/entities/rf_packet.dart';
import 'package:iot_signals/features/report/domain/entities/signal_report_data.dart';
import 'package:iot_signals/features/wifi/domain/entities/wifi_signal.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

/// Serviço responsável por montar o laudo técnico em PDF (em memória).
///
/// Usa apenas `package:pdf` (Dart puro), sem depender de widgets do Flutter
/// nem de permissões de armazenamento — o que torna o gerador 100% testável.
class PdfReportGenerator {
  Future<Uint8List> generate(SignalReportData data) async {
    final doc = pw.Document(
      title: 'Laudo Tecnico de Sinais IoT',
      author: 'IoT Signals',
    );

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(28),
        footer: (context) => pw.Container(
          alignment: pw.Alignment.centerRight,
          margin: const pw.EdgeInsets.only(top: 12),
          child: pw.Text(
            'IoT Signals - Pagina ${context.pageNumber} de ${context.pagesCount}',
            style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey600),
          ),
        ),
        build: (_) => [
          _buildHeader(data.generatedAt),
          pw.SizedBox(height: 16),
          _buildDiagnosisBox(data),
          pw.SizedBox(height: 18),
          _buildWifiSection(data),
          pw.SizedBox(height: 18),
          _buildBleSection(data.bleDevices),
          if (data.rfPackets.isNotEmpty) ...[
            pw.SizedBox(height: 18),
            _buildRfSection(data.rfPackets),
          ],
        ],
      ),
    );

    return doc.save();
  }

  pw.Widget _buildHeader(DateTime generatedAt) {
    return pw.Container(
      padding: const pw.EdgeInsets.only(bottom: 10),
      decoration: const pw.BoxDecoration(
        border: pw.Border(
          bottom: pw.BorderSide(color: PdfColors.deepPurple, width: 2),
        ),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        crossAxisAlignment: pw.CrossAxisAlignment.end,
        children: [
          pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(
                'Laudo Tecnico de Sinais IoT',
                style: pw.TextStyle(
                  fontSize: 20,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColors.deepPurple,
                ),
              ),
              pw.SizedBox(height: 2),
              pw.Text(
                'Diagnostico de conectividade Wi-Fi e Bluetooth Low Energy (BLE)',
                style: const pw.TextStyle(
                  fontSize: 10,
                  color: PdfColors.grey700,
                ),
              ),
            ],
          ),
          pw.Text(
            'Emitido em:\n${_formatDateTime(generatedAt)}',
            textAlign: pw.TextAlign.right,
            style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700),
          ),
        ],
      ),
    );
  }

  pw.Widget _buildDiagnosisBox(SignalReportData data) {
    final accent = _colorForRssi(data.currentWifi?.level);

    return pw.Container(
      padding: const pw.EdgeInsets.all(12),
      decoration: pw.BoxDecoration(
        color: PdfColors.grey100,
        border: pw.Border(
          left: pw.BorderSide(color: accent, width: 4),
        ),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            'Parecer Automatico',
            style: pw.TextStyle(
              fontSize: 11,
              fontWeight: pw.FontWeight.bold,
              color: accent,
            ),
          ),
          pw.SizedBox(height: 4),
          pw.Text(
            data.wifiDiagnosis,
            style: const pw.TextStyle(fontSize: 10),
          ),
        ],
      ),
    );
  }

  pw.Widget _buildWifiSection(SignalReportData data) {
    final wifi = data.currentWifi;

    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          '1. Monitoramento Wi-Fi',
          style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold),
        ),
        pw.SizedBox(height: 8),
        if (wifi == null)
          pw.Text(
            'Wi-Fi desconectado ou sem amostras coletadas.',
            style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700),
          )
        else ...[
          pw.TableHelper.fromTextArray(
            headerStyle: pw.TextStyle(
              fontWeight: pw.FontWeight.bold,
              fontSize: 10,
            ),
            cellStyle: const pw.TextStyle(fontSize: 10),
            headerDecoration: const pw.BoxDecoration(color: PdfColors.grey200),
            headers: const ['Parametro', 'Valor'],
            data: [
              ['Rede (SSID)', wifi.ssid ?? 'Indisponivel (sem permissao de localizacao)'],
              ['RSSI Atual', '${wifi.level} dBm'],
              [
                'RSSI Min / Media / Max',
                '${data.minRssi} / ${data.avgRssi?.toStringAsFixed(1)} / ${data.maxRssi} dBm (${data.wifiHistory.length} amostras)',
              ],
              ['Banda / Frequencia', '${wifi.frequency >= 5000 ? "5 GHz" : "2.4 GHz"} (${wifi.frequency} MHz)'],
              ['Canal', '${wifi.channel}'],
              ['Padrao Wi-Fi', wifi.wifiStandard ?? 'Nao informado'],
              [
                'Velocidade do Link',
                wifi.linkSpeedMbps != null ? '${wifi.linkSpeedMbps} Mbps' : 'Nao informada',
              ],
              ['Seguranca', wifi.securityType.name.toUpperCase()],
              ['IP Local', wifi.localIp ?? 'Nao informado'],
              ['Acesso a Internet', wifi.hasInternet ? 'Online (validado)' : 'Sem acesso'],
            ],
          ),
          if (data.wifiHistory.isNotEmpty) ...[
            pw.SizedBox(height: 12),
            pw.Text(
              'Ultimas amostras de RSSI',
              style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold),
            ),
            pw.SizedBox(height: 6),
            _buildHistoryTable(data.wifiHistory),
          ],
        ],
      ],
    );
  }

  pw.Widget _buildHistoryTable(List<WifiSignal> history) {
    // Exibe no maximo as 10 leituras mais recentes para manter o laudo conciso.
    final recent = history.length > 10
        ? history.sublist(history.length - 10)
        : history;

    return pw.TableHelper.fromTextArray(
      headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 9),
      cellStyle: const pw.TextStyle(fontSize: 9),
      headerDecoration: const pw.BoxDecoration(color: PdfColors.grey200),
      headers: const ['Horario', 'RSSI (dBm)', 'Link (Mbps)', 'Internet'],
      data: recent
          .map(
            (s) => [
              _formatTime(s.timestamp),
              '${s.level} dBm',
              s.linkSpeedMbps != null ? '${s.linkSpeedMbps}' : '-',
              s.hasInternet ? 'Online' : 'Offline',
            ],
          )
          .toList(),
    );
  }

  pw.Widget _buildBleSection(List<BleDevice> devices) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          '2. Dispositivos BLE Proximos (${devices.length})',
          style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold),
        ),
        pw.SizedBox(height: 8),
        if (devices.isEmpty)
          pw.Text(
            'Nenhum dispositivo BLE registrado. Execute um scan na aba BLE antes de emitir o laudo.',
            style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700),
          )
        else
          pw.TableHelper.fromTextArray(
            headerStyle: pw.TextStyle(
              fontWeight: pw.FontWeight.bold,
              fontSize: 9,
            ),
            cellStyle: const pw.TextStyle(fontSize: 9),
            headerDecoration: const pw.BoxDecoration(color: PdfColors.grey200),
            headers: const ['Nome', 'ID / MAC', 'RSSI (dBm)', 'Tipo'],
            data: devices
                .map(
                  (d) => [
                    d.name,
                    d.id,
                    '${d.rssi} dBm',
                    d.isConnectable ? 'Conectavel' : 'Beacon',
                  ],
                )
                .toList(),
          ),
      ],
    );
  }

  pw.Widget _buildRfSection(List<RfPacket> packets) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          '3. Pacotes RF 433 MHz Capturados (${packets.length})',
          style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold),
        ),
        pw.SizedBox(height: 8),
        pw.TableHelper.fromTextArray(
          headerStyle: pw.TextStyle(
            fontWeight: pw.FontWeight.bold,
            fontSize: 9,
          ),
          cellStyle: const pw.TextStyle(fontSize: 9),
          headerDecoration: const pw.BoxDecoration(color: PdfColors.grey200),
          headers: const ['Horario', 'Codigo (Dec)', 'Hex', 'Bits', 'Proto', 'Origem'],
          data: packets
              .take(20)
              .map(
                (p) => [
                  _formatTime(p.receivedAt),
                  '${p.code}',
                  p.hexCode,
                  '${p.bits}',
                  '${p.protocol}',
                  p.source,
                ],
              )
              .toList(),
        ),
      ],
    );
  }

  PdfColor _colorForRssi(int? rssi) {
    if (rssi == null) return PdfColors.grey600;
    if (rssi >= -55) return PdfColors.green700;
    if (rssi >= -67) return PdfColors.lightGreen700;
    if (rssi >= -79) return PdfColors.orange700;
    return PdfColors.red700;
  }

  String _formatDateTime(DateTime dt) {
    final d = dt.day.toString().padLeft(2, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final y = dt.year.toString();
    return '$d/$m/$y ${_formatTime(dt)}';
  }

  String _formatTime(DateTime dt) {
    final h = dt.hour.toString().padLeft(2, '0');
    final min = dt.minute.toString().padLeft(2, '0');
    final s = dt.second.toString().padLeft(2, '0');
    return '$h:$min:$s';
  }
}
