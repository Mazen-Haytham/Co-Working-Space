import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter/material.dart';

import 'app/router.dart';
import 'core/services/cloudinary_service.dart';
import 'core/services/push_notification_service.dart';
import 'core/theme/app_theme.dart';
import 'features/bookings/data/repositories/booking_repository.dart';
import 'features/bookings/logic/booking_cubit.dart';
import 'features/categories/data/repositories/category_repository.dart';
import 'features/categories/logic/category_cubit.dart';
import 'features/customers/data/repositories/customer_repository.dart';
import 'features/customers/logic/customer_cubit.dart';
import 'features/rooms/data/repositories/room_availability_repository.dart';
import 'features/rooms/data/repositories/room_repository.dart';
import 'features/rooms/logic/room_cubit.dart';
import 'features/time_slots/data/repositories/time_slot_repository.dart';
import 'features/time_slots/logic/time_slot_cubit.dart';
import 'features/venues/data/repositories/venue_repository.dart';
import 'features/venues/logic/venue_cubit.dart';
import 'firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
  try {
    await PushNotificationService().initialize();
  } catch (e) {
    debugPrint('Push notification setup skipped: $e');
  }

  // Shared repositories injected into the Cubits (and BookingRepository).
  final roomRepository = RoomRepository();
  final roomAvailabilityRepository = RoomAvailabilityRepository();

  runApp(
    // MultiBlocProvider registers all feature Cubits at the root of the app
    // and automatically closes them when the widget tree is disposed.
    MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (_) => VenueCubit(
            VenueRepository(cloudinaryService: CloudinaryService()),
          ),
        ),
        BlocProvider(
          create: (_) => CategoryCubit(CategoryRepository()),
        ),
        BlocProvider(
          create: (_) => RoomCubit(roomRepository),
        ),
        BlocProvider(
          create: (_) => TimeSlotCubit(TimeSlotRepository()),
        ),
        BlocProvider(
          create: (_) => BookingCubit(
            BookingRepository(
              roomRepository: roomRepository,
              roomAvailabilityRepository: roomAvailabilityRepository,
            ),
          ),
        ),
        BlocProvider(
          create: (_) => CustomerCubit(CustomerRepository()),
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
      navigatorKey: AppRouter.navigatorKey,
      title: 'Co-Working Space',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      initialRoute: AppRouter.initialRoute,
      onGenerateRoute: AppRouter.onGenerateRoute,
    );
  }
}
