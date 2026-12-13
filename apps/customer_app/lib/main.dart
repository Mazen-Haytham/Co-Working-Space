import 'package:coworking_core/coworking_core.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'app/router.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/data/repositories/auth_repository.dart';
import 'features/auth/logic/auth_cubit.dart';
import 'features/auth/presentation/screens/auth_gate.dart';
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  final roomRepository = RoomRepository();
  final roomAvailabilityRepository = RoomAvailabilityRepository();
  final customerRepository = CustomerRepository();

  runApp(
    MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => CategoryCubit(CategoryRepository())),
        BlocProvider(create: (_) => VenueCubit(VenueRepository())),
        BlocProvider(create: (_) => RoomCubit(roomRepository)),
        BlocProvider(create: (_) => TimeSlotCubit(TimeSlotRepository())),
        BlocProvider(
          create: (_) => BookingCubit(
            BookingRepository(
              roomRepository: roomRepository,
              roomAvailabilityRepository: roomAvailabilityRepository,
            ),
          ),
        ),
        BlocProvider(create: (_) => CustomerCubit(customerRepository)),
        BlocProvider(
          create: (_) => AuthCubit(AuthRepository(), customerRepository),
        ),
      ],
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Co-Working Space',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      navigatorKey: AppRouter.navigatorKey,
      onGenerateRoute: AppRouter.onGenerateRoute,
      home: const AuthGate(),
    );
  }
}
