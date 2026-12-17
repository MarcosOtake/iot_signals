import 'package:iot_signals/features/wifi/domain/entities/wifi_signal.dart';

abstract class WifiRepository {
  /// Emite a leitura atual do Wi-Fi ou `null` quando o Wi-Fi está desligado
  /// ou desconectado (mantendo o stream ativo para reconexão automática).
  Stream<WifiSignal?> signalStream();
}
