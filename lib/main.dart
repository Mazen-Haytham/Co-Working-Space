import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'core/services/cloudinary_service.dart';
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
      title: 'Co-Working Space',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
        useMaterial3: true,
      ),
      home: const _TempFirestoreCheckScreen(),
    );
  }
}

/// Temporary screen to verify MultiBlocProvider, VenueCubit, and Firestore.
class _TempFirestoreCheckScreen extends StatelessWidget {
  const _TempFirestoreCheckScreen();

  @override
  Widget build(BuildContext context) {
    // context.watch subscribes this widget to VenueCubit state changes
    // so it automatically rebuilds when loading/success/error emits.
    final venueState = context.watch<VenueCubit>().state;

    return Scaffold(
      appBar: AppBar(title: const Text('Firestore Check')),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (venueState.isLoading)
              const CircularProgressIndicator()
            else if (venueState.errorMessage != null)
              Text(
                venueState.errorMessage!,
                style: const TextStyle(color: Colors.red),
              )
            else
              Text('Venues loaded: ${venueState.venues.length}'),
            const SizedBox(height: 16),
            ElevatedButton(
              // context.read triggers the fetch without subscribing the button
              // itself to rebuilds.
              onPressed: () => context.read<VenueCubit>().fetchVenues(),
              child: const Text('Fetch Venues'),
            ),
          ],
        ),
      ),
    );
  }
}
