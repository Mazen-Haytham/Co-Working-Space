import 'package:coworking_core/coworking_core.dart';

/// Typed route arguments passed through `AppRouter.onGenerateRoute`.
class VenuesArgs {
  final String? categoryId;
  final String? categoryName;
  final String? searchQuery;

  const VenuesArgs({this.categoryId, this.categoryName, this.searchQuery});
}

/// Typed route arguments for the booking form screen.
class BookingArgs {
  final Venue venue;
  final Room room;

  const BookingArgs({required this.venue, required this.room});
}
