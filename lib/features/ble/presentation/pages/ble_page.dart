import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:iot_signals/features/ble/domain/entities/ble_device.dart';
import 'package:iot_signals/features/ble/presentation/bloc/ble_cubit.dart';
import 'package:material_ui/material_ui.dart';

class BlePage extends StatelessWidget {
  const BlePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Scanner BLE')),
      body: BlocBuilder<BleCubit, BleState>(
        builder: (context, state) {
          final isScanning = state is BleScanning;

          return Column(
            children: [
              // Barra superior de ação (Scan / Parar) + status
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () {
                          final cubit = context.read<BleCubit>();
                          if (isScanning) {
                            cubit.stopScan();
                          } else {
                            cubit.startScan();
                          }
                        },
                        icon: Icon(isScanning ? Icons.stop : Icons.bluetooth_searching),
                        label: Text(isScanning ? 'Parar scan' : 'Escanear dispositivos'),
                      ),
                    ),
                  ],
                ),
              ),
              if (isScanning) const LinearProgressIndicator(),
              Expanded(
                child: switch (state) {
                  BleInitial() => const Center(
                    child: Text(
                      'Toque em "Escanear dispositivos" para buscar sinais BLE próximos.',
                      textAlign: TextAlign.center,
                    ),
                  ),
                  BleError(:final message) => Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        message,
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Colors.red),
                      ),
                    ),
                  ),
                  BleScanning(:final devices) || BleScanComplete(:final devices) =>
                    devices.isEmpty
                        ? Center(
                            child: Text(
                              isScanning ? 'Procurando dispositivos BLE...' : 'Nenhum dispositivo BLE encontrado.',
                            ),
                          )
                        : ListView.separated(
                            padding: const EdgeInsets.all(16),
                            itemCount: devices.length,
                            separatorBuilder: (_, index) => const SizedBox(height: 8),
                            itemBuilder: (_, index) => _BleDeviceTile(device: devices[index]),
                          ),
                },
              ),
            ],
          );
        },
      ),
    );
  }
}

class _BleDeviceTile extends StatelessWidget {
  const _BleDeviceTile({required this.device});

  final BleDevice device;

  @override
  Widget build(BuildContext context) {
    final signalColor = _colorForRssi(device.rssi);

    return Card(
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: signalColor.withValues(alpha: 0.15),
          child: Icon(Icons.bluetooth, color: signalColor),
        ),
        title: Text(device.name, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text(
          '${device.id} • ${device.isConnectable ? "Conectável" : "Beacon"}',
          style: const TextStyle(fontSize: 12),
        ),
        trailing: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: signalColor.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            '${device.rssi} dBm',
            style: TextStyle(color: signalColor, fontWeight: FontWeight.bold),
          ),
        ),
      ),
    );
  }

  Color _colorForRssi(int rssi) {
    if (rssi >= -60) return Colors.green;
    if (rssi >= -78) return Colors.orange;
    return Colors.red;
  }
}
