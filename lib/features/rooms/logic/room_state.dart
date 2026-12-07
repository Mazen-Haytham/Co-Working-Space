import 'package:equatable/equatable.dart';
import '../data/models/room.dart';
import '../data/models/room_availability.dart';

/// State representation for the Rooms feature.
///
/// Extends [Equatable] for value-based comparisons in Flutter Bloc.
class RoomState extends Equatable {
  /// The list of rooms loaded from Firestore.
  final List<Room> rooms;

  /// The currently selected room (e.g. for booking or details screen).
  final Room? selectedRoom;

  /// Availability records for the selected room and date.
  final List<RoomAvailability> availabilities;

  /// Indicates whether an asynchronous operation is currently running.
  final bool isLoading;

  /// Human-readable error message or null if no error.
  final String? errorMessage;

  const RoomState({
    this.rooms = const [],
    this.selectedRoom,
    this.availabilities = const [],
    this.isLoading = false,
    this.errorMessage,
  });

  /// Preserves loaded data during refreshes to prevent UI flickering.
  RoomState copyWith({
    List<Room>? rooms,
    Room? selectedRoom,
    List<RoomAvailability>? availabilities,
    bool? isLoading,
    String? errorMessage,
  }) {
    return RoomState(
      rooms: rooms ?? this.rooms,
      selectedRoom: selectedRoom ?? this.selectedRoom,
      availabilities: availabilities ?? this.availabilities,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage,
    );
  }

  @override
  List<Object?> get props => [
        rooms,
        selectedRoom,
        availabilities,
        isLoading,
        errorMessage,
      ];
}
