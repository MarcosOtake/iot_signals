import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:iot_signals/features/wifi/presentation/bloc/cubit/wifi_event_cubit.dart';
import 'package:material_ui/material_ui.dart';

class WifiPage extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Wifi')),
      body: BlocBuilder<WifiEventCubit, WifiEventState>(
        builder: (_, state) {
          return switch (state) {
            WifiEventInitial _ => Center(child: Text('Initial')),
            WifiEventLoading() => const Center(child: CircularProgressIndicator()),
            WifiEventError(message: final message) => Center(child: Text('Failure: $message')),
            WifiEventLoaded(signal: final signal) => Center(child: Text('Success: $signal')),
          };
        },
      ),
    );
  }
}
