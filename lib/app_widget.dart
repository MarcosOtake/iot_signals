import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:iot_signals/core/di/injection.dart';
import 'package:iot_signals/features/wifi/presentation/bloc/cubit/wifi_event_cubit.dart';
import 'package:iot_signals/features/wifi/presentation/pages/wifi_page.dart';
import 'package:material_ui/material_ui.dart';

class AppWidget extends StatelessWidget {
  const AppWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'IoT Signals',
      theme: ThemeData(colorScheme: .fromSeed(seedColor: Colors.deepPurple)),
      home: BlocProvider(
        // Solicita uma nova instância do Cubit ao service locator (`sl`)
        // sem que o `main.dart` precise conhecer `data/` (datasource/impl).
        create: (_) => sl<WifiEventCubit>()..startMonitoring(),
        child: const WifiPage(),
      ),
    );
  }
}
