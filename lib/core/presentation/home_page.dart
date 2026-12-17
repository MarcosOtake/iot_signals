import 'package:iot_signals/features/ble/presentation/pages/ble_page.dart';
import 'package:iot_signals/features/wifi/presentation/pages/wifi_page.dart';
import 'package:material_ui/material_ui.dart';

/// Tela principal com navegação por abas entre Wi-Fi e BLE.
///
/// Usa [IndexedStack] para manter ambas as abas montadas na árvore — assim
/// trocar para a aba BLE não descarta o histórico do gráfico de RSSI Wi-Fi.
class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _selectedIndex = 0;

  static const _pages = <Widget>[
    WifiPage(),
    BlePage(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _selectedIndex,
        children: _pages,
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) =>
            setState(() => _selectedIndex = index),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.wifi),
            label: 'Wi-Fi',
          ),
          NavigationDestination(
            icon: Icon(Icons.bluetooth),
            label: 'BLE',
          ),
        ],
      ),
    );
  }
}
