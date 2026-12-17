import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iot_signals/features/ble/domain/entities/ble_device.dart';
import 'package:iot_signals/features/ble/domain/entities/rf_packet.dart';
import 'package:iot_signals/features/ble/domain/repositories/ble_repository.dart';
import 'package:iot_signals/features/ble/presentation/bloc/ble_cubit.dart';
import 'package:mocktail/mocktail.dart';

class MockBleRepository extends Mock implements BleRepository {}

BleDevice _makeDevice(String id, int rssi) {
  return BleDevice(
    id: id,
    name: 'ESP32-$id',
    rssi: rssi,
    isConnectable: true,
    lastSeen: DateTime(2026, 12, 15, 19, 0),
  );
}

void main() {
  late MockBleRepository repository;

  // No mocktail, usar `any(...)` em tipos não primitivos (como Duration)
  // exige registrar um valor de fallback antes dos testes.
  setUpAll(() {
    registerFallbackValue(Duration.zero);
  });

  setUp(() {
    repository = MockBleRepository();
    when(() => repository.stopScan()).thenAnswer((_) async {});
    when(() => repository.disconnect(any())).thenAnswer((_) async {});
  });

  group('BleCubit', () {
    test('estado inicial é BleInitial', () {
      final cubit = BleCubit(repository);
      expect(cubit.state, const BleInitial());
      addTearDown(cubit.close);
    });

    blocTest<BleCubit, BleState>(
      'emite BleScanning com lista vazia e depois atualiza com dispositivos encontrados',
      setUp: () {
        final device = _makeDevice('01', -52);
        when(() => repository.scanResultsStream()).thenAnswer(
          (_) => Stream.value([device]),
        );
        when(() => repository.startScan(timeout: any(named: 'timeout')))
            .thenAnswer((_) async {});
      },
      build: () => BleCubit(repository),
      act: (cubit) => cubit.startScan(),
      expect: () => [
        const BleScanning([]),
        BleScanning([_makeDevice('01', -52)]),
      ],
    );

    blocTest<BleCubit, BleState>(
      'emite BleScanComplete preservando os dispositivos ao chamar stopScan',
      setUp: () {
        final device = _makeDevice('01', -52);
        when(() => repository.scanResultsStream()).thenAnswer(
          (_) => Stream.value([device]),
        );
        when(() => repository.startScan(timeout: any(named: 'timeout')))
            .thenAnswer((_) async {});
      },
      build: () => BleCubit(repository),
      act: (cubit) async {
        await cubit.startScan();
        await cubit.stopScan();
      },
      expect: () => [
        const BleScanning([]),
        BleScanning([_makeDevice('01', -52)]),
        BleScanComplete([_makeDevice('01', -52)]),
      ],
    );

    blocTest<BleCubit, BleState>(
      'emite BleError quando startScan falha (ex.: Bluetooth desligado ou permissão negada)',
      setUp: () {
        when(() => repository.scanResultsStream())
            .thenAnswer((_) => const Stream.empty());
        when(() => repository.startScan(timeout: any(named: 'timeout')))
            .thenThrow(Exception('Ligue o Bluetooth do aparelho'));
      },
      build: () => BleCubit(repository),
      act: (cubit) => cubit.startScan(),
      expect: () => [
        const BleScanning([]),
        const BleError('Ligue o Bluetooth do aparelho'),
      ],
    );

    test('cancela subscription e chama stopScan ao fechar o Cubit (close)',
        () async {
      var canceled = false;
      final controller = StreamController<List<BleDevice>>(
        onCancel: () => canceled = true,
      );

      when(() => repository.scanResultsStream())
          .thenAnswer((_) => controller.stream);
      when(() => repository.startScan(timeout: any(named: 'timeout')))
          .thenAnswer((_) async {});

      final cubit = BleCubit(repository);
      await cubit.startScan();
      expect(canceled, isFalse);

      await cubit.close();
      expect(canceled, isTrue);
      verify(() => repository.stopScan()).called(1);

      await controller.close();
    });

    test(
      'conecta ao ESP32, acumula pacotes RF e sinaliza queda preservando histórico',
      () async {
        final rfController = StreamController<RfPacket>();
        final device = _makeDevice('24:6F:28:AA:11:01', -48);
        final packet = RfPacket(
          code: 5592321,
          bits: 24,
          protocol: 1,
          source: 'boot_test',
          receivedAt: DateTime(2026, 12, 17, 16, 0),
        );

        when(() => repository.connectToRf(device.id))
            .thenAnswer((_) async => rfController.stream);

        final cubit = BleCubit(repository);
        final emitted = <BleState>[];
        final sub = cubit.stream.listen(emitted.add);

        await cubit.connectToDevice(device);
        rfController.add(packet);
        await Future<void>.delayed(Duration.zero);

        // Simula queda de energia do ESP32 (stream encerrado por connectionState).
        await rfController.close();
        await Future<void>.delayed(Duration.zero);

        expect(emitted, [
          BleConnecting(device),
          BleConnected(device: device, packets: const [], isConnected: true),
          BleConnected(device: device, packets: [packet], isConnected: true),
          BleConnected(device: device, packets: [packet], isConnected: false),
        ]);

        await sub.cancel();
        await cubit.close();
      },
    );
  });
}
