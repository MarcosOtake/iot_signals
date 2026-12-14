import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:iot_signals/features/wifi/data/datasources/wifi_signal_datasource.dart';
import 'package:iot_signals/features/wifi/data/repositories/wifi_repository_impl.dart';
import 'package:iot_signals/features/wifi/presentation/bloc/cubit/wifi_event_cubit.dart';
import 'package:iot_signals/features/wifi/presentation/pages/wifi_page.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Flutter Demo',
      theme: ThemeData(colorScheme: .fromSeed(seedColor: Colors.deepPurple)),
      home: BlocProvider(
        create: (_) {
          final dataSource = NativeWifiSignalDatasource();
          final repository = WifiRepositoryImpl(dataSource);
          return WifiEventCubit(repository)..startMonitoring();
        },
        child: const WifiPage(),
      ),
    );
  }
}

class Teste extends StatelessWidget {
  const Teste({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Teste'), centerTitle: true),
      body: Center(
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [Text('Passou da main')]),
      ),
    );
  }
}
