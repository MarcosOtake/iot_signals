import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iot_signals/features/wifi/domain/entities/wifi_signal.dart';
import 'package:iot_signals/features/wifi/domain/repositories/wifi_repository.dart';
import 'package:iot_signals/features/wifi/presentation/bloc/cubit/wifi_event_cubit.dart';
import 'package:mocktail/mocktail.dart';

/// Mock do contrato de domínio [WifiRepository].
/// Como o Cubit depende só da abstração, testamos tudo sem Android/EventChannel.
class MockWifiRepository extends Mock implements WifiRepository {}

WifiSignal _makeSignal(int level, {int second = 0}) {
  return WifiSignal(
    ssid: 'IoT-Lab',
    level: level,
    frequency: 5745,
    channel: 149,
    securityType: SecurityType.wpa2,
    timestamp: DateTime(2026, 12, 14, 15, 0, second),
  );
}

void main() {
  late MockWifiRepository repository;

  setUp(() {
    repository = MockWifiRepository();
  });

  group('WifiEventCubit', () {
    test('estado inicial é WifiEventInitial', () {
      final cubit = WifiEventCubit(repository);
      expect(cubit.state, const WifiEventInitial());
      addTearDown(cubit.close);
    });

    blocTest<WifiEventCubit, WifiEventState>(
      'emite Loading e acumula histórico a cada nova leitura do stream',
      setUp: () {
        when(() => repository.signalStream()).thenAnswer(
          (_) => Stream.fromIterable([
            _makeSignal(-50, second: 1),
            _makeSignal(-55, second: 2),
          ]),
        );
      },
      build: () => WifiEventCubit(repository),
      act: (cubit) => cubit.startMonitoring(),
      expect: () => [
        const WifiEventLoading(),
        WifiEventLoaded(
          signal: _makeSignal(-50, second: 1),
          history: [_makeSignal(-50, second: 1)],
        ),
        WifiEventLoaded(
          signal: _makeSignal(-55, second: 2),
          history: [
            _makeSignal(-50, second: 1),
            _makeSignal(-55, second: 2),
          ],
        ),
      ],
    );

    blocTest<WifiEventCubit, WifiEventState>(
      'mantém janela deslizante limitada a maxHistoryLength (30 leituras)',
      setUp: () {
        final samples = List.generate(
          35,
          (i) => _makeSignal(-40 - i, second: i),
        );
        when(() => repository.signalStream()).thenAnswer(
          (_) => Stream.fromIterable(samples),
        );
      },
      build: () => WifiEventCubit(repository),
      act: (cubit) => cubit.startMonitoring(),
      verify: (cubit) {
        final state = cubit.state;
        expect(state, isA<WifiEventLoaded>());
        final loaded = state as WifiEventLoaded;
        // Garante que o histórico nunca ultrapassa 30 amostras...
        expect(loaded.history.length, WifiEventCubit.maxHistoryLength);
        // ...descartando as 5 mais antigas (índices 0..4) e mantendo 5..34.
        expect(loaded.history.first, _makeSignal(-45, second: 5));
        expect(loaded.history.last, _makeSignal(-74, second: 34));
        expect(loaded.signal, loaded.history.last);
      },
    );

    blocTest<WifiEventCubit, WifiEventState>(
      'emite WifiEventDisconnected quando o Wi-Fi cai e retoma automaticamente ao reconectar',
      setUp: () {
        when(() => repository.signalStream()).thenAnswer(
          (_) => Stream.fromIterable([
            _makeSignal(-50, second: 1),
            null, // Wi-Fi desligado
            null, // Polling repetido: Equatable evita emissão duplicada
            _makeSignal(-52, second: 4), // Wi-Fi reconectado
          ]),
        );
      },
      build: () => WifiEventCubit(repository),
      act: (cubit) => cubit.startMonitoring(),
      expect: () => [
        const WifiEventLoading(),
        WifiEventLoaded(
          signal: _makeSignal(-50, second: 1),
          history: [_makeSignal(-50, second: 1)],
        ),
        const WifiEventDisconnected(),
        WifiEventLoaded(
          signal: _makeSignal(-52, second: 4),
          history: [_makeSignal(-52, second: 4)],
        ),
      ],
    );

    blocTest<WifiEventCubit, WifiEventState>(
      'emite WifiEventError quando o stream do repositório falha',
      setUp: () {
        when(() => repository.signalStream()).thenAnswer(
          (_) => Stream<WifiSignal?>.error(Exception('Sem permissão Wi-Fi')),
        );
      },
      build: () => WifiEventCubit(repository),
      act: (cubit) => cubit.startMonitoring(),
      expect: () => [
        const WifiEventLoading(),
        const WifiEventError('Exception: Sem permissão Wi-Fi'),
      ],
    );

    test('cancela a StreamSubscription quando o Cubit é fechado (close)',
        () async {
      var canceled = false;
      final controller = StreamController<WifiSignal?>(
        onCancel: () => canceled = true,
      );

      when(() => repository.signalStream()).thenAnswer((_) => controller.stream);

      final cubit = WifiEventCubit(repository);
      await cubit.startMonitoring();
      expect(canceled, isFalse);

      // Fechar o Cubit deve cancelar a subscription (o que dispara onCancel no Kotlin).
      await cubit.close();
      expect(canceled, isTrue);

      await controller.close();
    });
  });
}
