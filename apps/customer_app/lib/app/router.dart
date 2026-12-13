import 'package:coworking_core/coworking_core.dart';
import 'package:flutter/material.dart';

import '../features/booking/presentation/screens/booking_screen.dart';
import '../features/home/presentation/screens/home_screen.dart';
import '../features/rooms/presentation/screens/room_plan_screen.dart';
import '../features/venues/presentation/screens/venue_details_screen.dart';
import '../features/venues/presentation/screens/venues_screen.dart';
import 'route_args.dart';

/// Named route constants for the Customer app.
abstract final class AppRoutes {
  static const String home = '/';
  static const String venues = '/venues';
  static const String venueDetails = '/venue';
  static const String roomPlan = '/rooms';
  static const String booking = '/booking';
}

/// Centralized route generator for the Customer app.
abstract final class AppRouter {
  static final GlobalKey<NavigatorState> navigatorKey =
      GlobalKey<NavigatorState>();

  static Route<dynamic> onGenerateRoute(RouteSettings settings) {
    switch (settings.name) {
      case AppRoutes.home:
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => const HomeScreen(),
        );
      case AppRoutes.venues:
        final args = settings.arguments as VenuesArgs? ?? const VenuesArgs();
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => VenuesScreen(args: args),
        );
      case AppRoutes.venueDetails:
        final venue = settings.arguments as Venue;
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => VenueDetailsScreen(venue: venue),
        );
      case AppRoutes.roomPlan:
        final venue = settings.arguments as Venue;
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => RoomPlanScreen(venue: venue),
        );
      case AppRoutes.booking:
        final args = settings.arguments as BookingArgs;
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => BookingScreen(args: args),
        );
      default:
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => const HomeScreen(),
        );
    }
  }
}
