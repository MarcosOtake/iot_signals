import 'package:flutter_test/flutter_test.dart';
import 'package:iot_signals/features/ble/data/datasources/ble_datasource.dart';
import 'package:iot_signals/features/ble/data/repositories/ble_repository_impl.dart';
import 'package:iot_signals/features/ble/domain/entities/ble_device.dart';
import 'package:mocktail/mocktail.dart';

class MockBleDatasource extends Mock implements BleDatasource {}

BleDevice _makeDevice(String id, int rssi) {
  return BleDevice(
    id: id,
    name: 'Device $id',
    rssi: rssi,
    isConnectable: true,
    lastSeen: DateTime(2026, 12, 15, 19, 0),
  );
}

void main() {
  late MockBleDatasource datasource;
  late BleRepositoryImpl repository;

  setUp(() {
    datasource = MockBleDatasource();
    repository = BleRepositoryImpl(datasource);
  });

  group('BleRepositoryImpl', () {
    test('ordena dispositivos do sinal mais forte para o mais fraco (RSSI desc)',
        () async {
      when(() => datasource.scanResultsStream()).thenAnswer(
        (_) => Stream.value([
          _makeDevice('weak', -88),
          _makeDevice('strong', -45),
          _makeDevice('medium', -65),
        ]),
      );

      final result = await repository.scanResultsStream().first;

      expect(result.map((d) => d.id).toList(), ['strong', 'medium', 'weak']);
    });

    test('delega startScan e stopScan para o datasource', () async {
      const timeout = Duration(seconds: 5);
      when(() => datasource.startScan(timeout: timeout))
          .thenAnswer((_) async {});
      when(() => datasource.stopScan()).thenAnswer((_) async {});

      await repository.startScan(timeout: timeout);
      await repository.stopScan();

      verify(() => datasource.startScan(timeout: timeout)).called(1);
      verify(() => datasource.stopScan()).called(1);
    });
  });
}
