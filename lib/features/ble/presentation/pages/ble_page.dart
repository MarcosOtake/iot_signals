import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:iot_signals/features/ble/domain/entities/ble_device.dart';
import 'package:iot_signals/features/ble/domain/entities/rf_packet.dart';
import 'package:iot_signals/features/ble/presentation/bloc/ble_cubit.dart';
import 'package:material_ui/material_ui.dart';

class BlePage extends StatelessWidget {
  const BlePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Scanner BLE / RF 433 MHz')),
      body: BlocBuilder<BleCubit, BleState>(
        builder: (context, state) {
          if (state is BleConnecting) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const CircularProgressIndicator(),
                  const SizedBox(height: 16),
                  Text('Conectando a ${state.device.name}...'),
                ],
              ),
            );
          }

          if (state is BleConnected) {
            return _ConnectedRfView(
              device: state.device,
              packets: state.packets,
              isConnected: state.isConnected,
            );
          }

          final isScanning = state is BleScanning;

          return Column(
            children: [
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
                        icon: Icon(
                          isScanning ? Icons.stop : Icons.bluetooth_searching,
                        ),
                        label: Text(
                          isScanning ? 'Parar scan' : 'Escanear dispositivos',
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (isScanning) const LinearProgressIndicator(),
              Expanded(
                child: switch (state) {
                  BleInitial() => const Center(
                      child: Padding(
                        padding: EdgeInsets.all(24),
                        child: Text(
                          'Toque em "Escanear dispositivos" para buscar sinais BLE próximos (incluindo seu ESP32-IoT-RF433).',
                          textAlign: TextAlign.center,
                        ),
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
                  BleScanning(:final devices) ||
                  BleScanComplete(:final devices) =>
                    devices.isEmpty
                        ? Center(
                            child: Text(
                              isScanning
                                  ? 'Procurando dispositivos BLE...'
                                  : 'Nenhum dispositivo BLE encontrado.',
                            ),
                          )
                        : ListView.separated(
                            padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
                            itemCount: devices.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: 8),
                            itemBuilder: (_, index) =>
                                _BleDeviceTile(device: devices[index]),
                          ),
                  BleConnecting() || BleConnected() => const SizedBox.shrink(),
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
        title: Text(
          device.name,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Text(
          '${device.id} • ${device.rssi} dBm',
          style: const TextStyle(fontSize: 12),
        ),
        trailing: device.isConnectable
            ? FilledButton.tonal(
                onPressed: () =>
                    context.read<BleCubit>().connectToDevice(device),
                child: const Text('Conectar'),
              )
            : Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.grey.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Text(
                  'Beacon',
                  style: TextStyle(fontSize: 12, color: Colors.grey),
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

/// Tela exibida enquanto conectado (ou após queda de energia) ao ESP32
/// recebendo eventos RF 433 MHz ao vivo.
class _ConnectedRfView extends StatelessWidget {
  const _ConnectedRfView({
    required this.device,
    required this.packets,
    required this.isConnected,
  });

  final BleDevice device;
  final List<RfPacket> packets;
  final bool isConnected;

  @override
  Widget build(BuildContext context) {
    final statusColor = isConnected ? Colors.green : Colors.red;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        backgroundColor: statusColor.withValues(alpha: 0.15),
                        child: Icon(
                          isConnected
                              ? Icons.bluetooth_connected
                              : Icons.bluetooth_disabled,
                          color: statusColor,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              device.name,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                            Text(
                              isConnected
                                  ? 'Conectado • ${packets.length} pacote(s) RF'
                                  : 'Conexão perdida (ESP32 desligado ou fora de alcance)',
                              style: TextStyle(
                                fontSize: 12,
                                color: statusColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      if (!isConnected) ...[
                        FilledButton.tonalIcon(
                          onPressed: () =>
                              context.read<BleCubit>().connectToDevice(device),
                          icon: const Icon(Icons.refresh, size: 18),
                          label: const Text('Reconectar'),
                        ),
                        const SizedBox(width: 8),
                      ],
                      OutlinedButton(
                        onPressed: () =>
                            context.read<BleCubit>().disconnectDevice(),
                        child: Text(isConnected ? 'Desconectar' : 'Voltar'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
        Expanded(
          child: packets.isEmpty
              ? const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.sensors, size: 56, color: Colors.deepPurple),
                        SizedBox(height: 12),
                        Text(
                          'Aguardando pacotes RF 433 MHz...',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        SizedBox(height: 8),
                        Text(
                          'Aperte o botão BOOT na placa ESP32 para enviar um pacote de teste ou acione um controle 433 MHz.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Colors.grey),
                        ),
                      ],
                    ),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 88),
                  itemCount: packets.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (_, index) => _RfPacketTile(packet: packets[index]),
                ),
        ),
      ],
    );
  }
}

class _RfPacketTile extends StatelessWidget {
  const _RfPacketTile({required this.packet});

  final RfPacket packet;

  @override
  Widget build(BuildContext context) {
    final isRealRf = packet.source == 'rf433';
    final badgeColor = isRealRf ? Colors.deepPurple : Colors.blueGrey;
    final h = packet.receivedAt.hour.toString().padLeft(2, '0');
    final m = packet.receivedAt.minute.toString().padLeft(2, '0');
    final s = packet.receivedAt.second.toString().padLeft(2, '0');

    return Card(
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: badgeColor.withValues(alpha: 0.15),
          child: Icon(Icons.radio, color: badgeColor),
        ),
        title: Text(
          '${packet.code}  (${packet.hexCode})',
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Text(
          '${packet.bits} bits • Protocolo ${packet.protocol} • $h:$m:$s',
          style: const TextStyle(fontSize: 12),
        ),
        trailing: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: badgeColor.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            isRealRf ? 'RF 433' : packet.source,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: badgeColor,
            ),
          ),
        ),
      ),
    );
  }
}
