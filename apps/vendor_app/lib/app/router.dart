import 'package:coworking_core/coworking_core.dart';
import 'package:flutter/material.dart';

import '../features/bookings/presentation/screens/venue_bookings_screen.dart';
import '../features/categories/presentation/screens/vendor_categories_screen.dart';
import '../features/venues/presentation/screens/add_venue_screen.dart';
import '../features/venues/presentation/screens/vendor_venues_screen.dart';
import 'route_args.dart';

/// Named route constants for the Vendor app.
abstract final class AppRoutes {
  static const String categories = '/';
  static const String venues = '/venues';
  static const String addVenue = '/venues/add';
  static const String venueBookings = '/venues/bookings';
}

/// Centralized route generator and navigator key for incoming routes
/// (such as push notifications or deep links).
abstract final class AppRouter {
  static final GlobalKey<NavigatorState> navigatorKey =
      GlobalKey<NavigatorState>();

  static const String initialRoute = AppRoutes.categories;

  static Route<dynamic> onGenerateRoute(RouteSettings settings) {
    switch (settings.name) {
      case AppRoutes.categories:
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => const VendorCategoriesScreen(),
        );
      case AppRoutes.venues:
        final args = settings.arguments as CategoryVenuesArgs;
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => VendorVenuesScreen(
            categoryId: args.categoryId,
            categoryName: args.categoryName,
          ),
        );
      case AppRoutes.addVenue:
        final categoryId = settings.arguments as String;
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => AddVenueScreen(categoryId: categoryId),
        );
      case AppRoutes.venueBookings:
        final venue = settings.arguments as Venue;
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => VenueBookingsScreen(venue: venue),
        );
      default:
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => const VendorCategoriesScreen(),
        );
    }
  }
}
