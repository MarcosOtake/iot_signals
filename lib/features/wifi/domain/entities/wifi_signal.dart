import 'package:equatable/equatable.dart';

/// Entidade de domínio que representa uma amostra instantânea da conexão Wi-Fi.
/// Camada pura (sem dependência de Flutter ou EventChannel).
class WifiSignal extends Equatable {
  /// Nome da rede (exige permissão de localização em runtime no Android 13).
  final String? ssid;

  /// Endereço MAC do roteador/AP (também exige permissão de localização).
  final String? bssid;

  /// Intensidade do sinal (RSSI) em dBm (ex.: -48 é excelente, -85 é fraco).
  final int level;

  /// Frequência da rede em MHz (ex.: 2412 para 2.4 GHz, 5745 para 5 GHz).
  final int frequency;

  /// Canal Wi-Fi derivado da frequência (ex.: canal 6 em 2.4 GHz, 149 em 5 GHz).
  final int channel;

  /// Protocolo de segurança ativo (WPA2, WPA3, aberta, etc.).
  final SecurityType securityType;

  /// Velocidade atual do link em Mbps (ex.: 433 Mbps, 866 Mbps).
  final int? linkSpeedMbps;

  /// Padrão Wi-Fi detectado no Android 11+ (ex.: "Wi-Fi 5", "Wi-Fi 6").
  final String? wifiStandard;

  /// Endereço IPv4 local atribuído ao dispositivo na rede (ex.: "192.168.0.15").
  final String? localIp;

  /// Indica se o Android validou acesso real à internet nesta rede.
  final bool hasInternet;

  /// Momento exato em que a leitura foi capturada.
  final DateTime timestamp;

  const WifiSignal({
    this.ssid,
    this.bssid,
    required this.level,
    required this.frequency,
    required this.channel,
    required this.securityType,
    this.linkSpeedMbps,
    this.wifiStandard,
    this.localIp,
    this.hasInternet = false,
    required this.timestamp,
  });

  @override
  List<Object?> get props => [
        ssid,
        bssid,
        level,
        frequency,
        channel,
        securityType,
        linkSpeedMbps,
        wifiStandard,
        localIp,
        hasInternet,
        timestamp,
      ];
}

enum SecurityType { open, wpa, wpa2, wpa3, unknown }
