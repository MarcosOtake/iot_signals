import 'package:iot_signals/features/wifi/domain/entities/wifi_signal.dart';

abstract class WifiRepository {
  Stream<WifiSignal> signalStream();
}
