import 'package:equatable/equatable.dart';
import '../data/models/booking.dart';

/// State representation for the Bookings feature.
///
/// Extends [Equatable] so Flutter Bloc can compare states by value.
class BookingState extends Equatable {
  /// The list of bookings loaded for the current customer or room.
  final List<Booking> bookings;

  /// Indicates whether a booking operation (fetch, create, cancel) is running.
  final bool isLoading;

  /// Error message if an operation failed, or null if there is no error.
  final String? errorMessage;

  const BookingState({
    this.bookings = const [],
    this.isLoading = false,
    this.errorMessage,
  });

  /// Preserves existing bookings during loading or errors to prevent UI flickering.
  BookingState copyWith({
    List<Booking>? bookings,
    bool? isLoading,
    String? errorMessage,
  }) {
    return BookingState(
      bookings: bookings ?? this.bookings,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage,
    );
  }

  @override
  List<Object?> get props => [bookings, isLoading, errorMessage];
}
