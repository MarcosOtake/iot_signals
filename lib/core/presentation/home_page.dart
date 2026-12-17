import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:iot_signals/core/di/injection.dart';
import 'package:iot_signals/features/ble/domain/entities/ble_device.dart';
import 'package:iot_signals/features/ble/domain/entities/rf_packet.dart';
import 'package:iot_signals/features/ble/presentation/bloc/ble_cubit.dart';
import 'package:iot_signals/features/ble/presentation/pages/ble_page.dart';
import 'package:iot_signals/features/report/data/services/pdf_report_generator.dart';
import 'package:iot_signals/features/report/domain/entities/signal_report_data.dart';
import 'package:iot_signals/features/wifi/domain/entities/wifi_signal.dart';
import 'package:iot_signals/features/wifi/presentation/bloc/cubit/wifi_event_cubit.dart';
import 'package:iot_signals/features/wifi/presentation/pages/wifi_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:printing/printing.dart';

/// Tela principal com navegação por abas entre Wi-Fi e BLE + exportação de
/// laudo técnico em PDF consolidando o estado atual das duas features.
///
/// Usa [IndexedStack] para manter ambas as abas montadas na árvore — assim
/// trocar para a aba BLE não descarta o histórico do gráfico de RSSI Wi-Fi.
class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _selectedIndex = 0;
  bool _isGeneratingPdf = false;

  static const _pages = <Widget>[
    WifiPage(),
    BlePage(),
  ];

  /// Coleta o snapshot atual dos Cubits de Wi-Fi e BLE, gera o PDF em memória
  /// via [PdfReportGenerator] e abre o menu nativo de compartilhamento.
  Future<void> _exportReport() async {
    if (_isGeneratingPdf) return;
    setState(() => _isGeneratingPdf = true);

    try {
      final wifiState = context.read<WifiEventCubit>().state;
      final bleState = context.read<BleCubit>().state;

      final WifiSignal? currentWifi = switch (wifiState) {
        WifiEventLoaded(:final signal) => signal,
        _ => null,
      };
      final List<WifiSignal> wifiHistory = switch (wifiState) {
        WifiEventLoaded(:final history) => history,
        _ => const [],
      };
      final List<BleDevice> bleDevices = switch (bleState) {
        BleScanning(:final devices) ||
        BleScanComplete(:final devices) =>
          devices,
        BleConnected(:final device) => [device],
        _ => const [],
      };
      final List<RfPacket> rfPackets = switch (bleState) {
        BleConnected(:final packets) => packets,
        _ => const [],
      };

      final now = DateTime.now();
      final reportData = SignalReportData(
        generatedAt: now,
        currentWifi: currentWifi,
        wifiHistory: wifiHistory,
        bleDevices: bleDevices,
        rfPackets: rfPackets,
      );

      final bytes = await sl<PdfReportGenerator>().generate(reportData);
      final fileName =
          'laudo_iot_${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}_${now.hour.toString().padLeft(2, '0')}${now.minute.toString().padLeft(2, '0')}.pdf';

      // Usa `Printing.sharePdf` para compartilhar/salvar sem precisar de
      // permissões extras de armazenamento no Android 13.
      await Printing.sharePdf(bytes: bytes, filename: fileName);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erro ao gerar laudo PDF: $error')),
      );
    } finally {
      if (mounted) {
        setState(() => _isGeneratingPdf = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _selectedIndex,
        children: _pages,
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _isGeneratingPdf ? null : _exportReport,
        icon: _isGeneratingPdf
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const Icon(Icons.picture_as_pdf),
        label: Text(_isGeneratingPdf ? 'Gerando...' : 'Laudo PDF'),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) =>
            setState(() => _selectedIndex = index),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.wifi),
            label: 'Wi-Fi',
          ),
          NavigationDestination(
            icon: Icon(Icons.bluetooth),
            label: 'BLE',
          ),
        ],
      ),
    );
  }
}
