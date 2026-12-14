import 'package:flutter/services.dart';

abstract interface class WifiSignalDatasource {
  Stream<Map<String, dynamic>> signalStream();
}

class NativeWifiSignalDatasource implements WifiSignalDatasource {
  static const _channel = EventChannel('wifi/signal_strength');

  @override
  Stream<Map<String, dynamic>> signalStream() {
    return _channel.receiveBroadcastStream().map<Map<String, dynamic>>(
      (event) => Map<String, dynamic>.from(event as Map),
    );
  }
}
