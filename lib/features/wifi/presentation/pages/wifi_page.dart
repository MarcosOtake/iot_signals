import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:iot_signals/features/wifi/domain/entities/wifi_signal.dart';
import 'package:iot_signals/features/wifi/presentation/bloc/cubit/wifi_event_cubit.dart';
import 'package:iot_signals/features/wifi/presentation/widgets/rssi_chart.dart';
import 'package:material_ui/material_ui.dart';

class WifiPage extends StatelessWidget {
  const WifiPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Monitor Wi-Fi')),
      body: BlocBuilder<WifiEventCubit, WifiEventState>(
        builder: (context, state) {
          return switch (state) {
            WifiEventInitial() => const Center(child: Text('Inicializando...')),
            WifiEventLoading() => const Center(child: CircularProgressIndicator()),
            WifiEventError(:final message) => Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    'Erro ao ler sinal: $message',
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            WifiEventLoaded(:final signal, :final history) => _WifiDashboard(
                signal: signal,
                history: history,
              ),
          };
        },
      ),
    );
  }
}

class _WifiDashboard extends StatelessWidget {
  const _WifiDashboard({
    required this.signal,
    required this.history,
  });

  final WifiSignal signal;
  final List<WifiSignal> history;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final (qualityLabel, qualityColor) = _signalQuality(signal.level);
    final bandLabel = signal.frequency >= 5000 ? '5 GHz' : '2.4 GHz';

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        signal.ssid ?? 'Rede Wi-Fi conectada',
                        style: theme.textTheme.titleMedium,
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: qualityColor.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          qualityLabel,
                          style: TextStyle(
                            color: qualityColor,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    '${signal.level} dBm',
                    style: theme.textTheme.displaySmall?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: qualityColor,
                    ),
                  ),
                  const SizedBox(height: 16),
                  // Exibe as métricas básicas + os novos campos enriquecidos
                  // (velocidade do link, padrão Wi-Fi, IP local e internet).
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _MetricChip(label: 'Banda', value: bandLabel),
                      if (signal.wifiStandard != null)
                        _MetricChip(
                          label: 'Padrão',
                          value: signal.wifiStandard!,
                        ),
                      if (signal.linkSpeedMbps != null)
                        _MetricChip(
                          label: 'Link',
                          value: '${signal.linkSpeedMbps} Mbps',
                        ),
                      _MetricChip(
                        label: 'Freq',
                        value: '${signal.frequency} MHz',
                      ),
                      _MetricChip(
                        label: 'Canal',
                        value: '${signal.channel}',
                      ),
                      _MetricChip(
                        label: 'Segurança',
                        value: signal.securityType.name.toUpperCase(),
                      ),
                      if (signal.localIp != null)
                        _MetricChip(
                          label: 'IP',
                          value: signal.localIp!,
                        ),
                      _MetricChip(
                        label: 'Internet',
                        value: signal.hasInternet ? 'Online' : 'Sem acesso',
                        valueColor:
                            signal.hasInternet ? Colors.green : Colors.red,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'RSSI em tempo real (dBm)',
                        style: theme.textTheme.titleMedium,
                      ),
                      Text(
                        '${history.length}/${WifiEventCubit.maxHistoryLength}s',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: Colors.grey,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    height: 240,
                    child: RssiChart(
                      history: history,
                      maxPoints: WifiEventCubit.maxHistoryLength,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  (String, Color) _signalQuality(int rssi) {
    if (rssi >= -55) return ('Excelente', Colors.green);
    if (rssi >= -67) return ('Bom', Colors.lightGreen);
    if (rssi >= -79) return ('Regular', Colors.orange);
    return ('Fraco', Colors.red);
  }
}

class _MetricChip extends StatelessWidget {
  const _MetricChip({
    required this.label,
    required this.value,
    this.valueColor,
  });

  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        '$label: $value',
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w500,
          color: valueColor,
        ),
      ),
    );
  }
}
