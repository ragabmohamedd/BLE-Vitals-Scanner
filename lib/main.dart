import 'package:ble_scanner/cubits/device_cubit/device_cubit.dart';
import 'package:ble_scanner/cubits/scan_cubit/scan_cubit.dart';
import 'package:ble_scanner/data/repositories/ble_repository.dart';
import 'package:ble_scanner/models/ble_device_model.dart';
import 'package:ble_scanner/screens/device/device_screen.dart';
import 'package:ble_scanner/screens/scan/scan_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const BleApp());
}

final _router = GoRouter(
  routes: [
    GoRoute(
      path: '/',
      builder: (context, state) => const ScanScreen(),
    ),
    GoRoute(
      path: '/device',
      builder: (context, state) {
        final device = state.extra as BleDeviceModel;
        return DeviceScreen(device: device);
      },
    ),
  ],
);

class BleApp extends StatelessWidget {
  const BleApp({super.key});

  @override
  Widget build(BuildContext context) {
    return RepositoryProvider(
      create: (_) => BleRepository(),
      child: MultiBlocProvider(
        providers: [
          BlocProvider(
            create: (context) => ScanCubit(context.read<BleRepository>()),
          ),
          BlocProvider(
            create: (context) => DeviceCubit(context.read<BleRepository>()),
          ),
        ],
        child: MaterialApp.router(
          title: 'BLE Vitals Scanner',
          debugShowCheckedModeBanner: false,
          routerConfig: _router,
          theme: ThemeData(
            useMaterial3: true,
            colorScheme: ColorScheme.fromSeed(
              seedColor: const Color(0xFF2196F3),
              brightness: Brightness.dark,
            ),
          ),
        ),
      ),
    );
  }
}
