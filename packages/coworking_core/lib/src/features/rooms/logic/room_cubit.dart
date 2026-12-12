import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../data/models/room.dart';
import '../data/models/room_availability.dart';
import '../data/repositories/room_availability_repository.dart';
import '../data/repositories/room_repository.dart';
import 'room_state.dart';

/// Cubit responsible for managing room state and CRUD operations.
///
/// Communicates with [RoomRepository] and [RoomAvailabilityRepository] to
/// interact with Firestore and emits [RoomState] instances for UI widgets.
class RoomCubit extends Cubit<RoomState> {
  final RoomRepository _roomRepository;
  final RoomAvailabilityRepository _availabilityRepository;
  StreamSubscription<List<RoomAvailability>>? _availabilitySubscription;

  RoomCubit(
    this._roomRepository, {
    RoomAvailabilityRepository? availabilityRepository,
  })  : _availabilityRepository =
            availabilityRepository ?? RoomAvailabilityRepository(),
        super(const RoomState());

  // ---------------------------------------------------------------------------
  // READ OPERATIONS
  // ---------------------------------------------------------------------------

  /// Fetches all rooms belonging to a specific venue.
  Future<void> fetchRoomsByVenue(String venueId) async {
    emit(state.copyWith(isLoading: true, errorMessage: null));
    try {
      final rooms = await _roomRepository.fetchRoomsByVenue(venueId);
      emit(state.copyWith(isLoading: false, rooms: rooms));
    } catch (e) {
      emit(state.copyWith(
        isLoading: false,
        errorMessage: 'Failed to load rooms for this venue.',
      ));
    }
  }

  /// Fetches a single room by its document ID.
  Future<void> fetchRoomById(String id) async {
    emit(state.copyWith(isLoading: true, errorMessage: null));
    try {
      final room = await _roomRepository.fetchById(id);
      emit(state.copyWith(isLoading: false, selectedRoom: room));
    } catch (e) {
      emit(state.copyWith(
        isLoading: false,
        errorMessage: 'Failed to load room details.',
      ));
    }
  }

  /// Fetches all rooms across all venues.
  Future<void> fetchAllRooms() async {
    emit(state.copyWith(isLoading: true, errorMessage: null));
    try {
      final rooms = await _roomRepository.fetchAll();
      emit(state.copyWith(isLoading: false, rooms: rooms));
    } catch (e) {
      emit(state.copyWith(
        isLoading: false,
        errorMessage: 'Failed to load rooms.',
      ));
    }
  }

  // ---------------------------------------------------------------------------
  // CREATE, UPDATE, DELETE OPERATIONS
  // ---------------------------------------------------------------------------

  /// Creates a new room in Firestore and adds it to the local state list.
  Future<void> createRoom(Room room) async {
    emit(state.copyWith(isLoading: true, errorMessage: null));
    try {
      final newId = await _roomRepository.create(room);
      final createdRoom = Room(
        id: newId,
        venueId: room.venueId,
        name: room.name,
        type: room.type,
        seatsNumber: room.seatsNumber,
      );

      final updatedList = List<Room>.from(state.rooms)..add(createdRoom);
      emit(state.copyWith(isLoading: false, rooms: updatedList));
    } catch (e) {
      emit(state.copyWith(
        isLoading: false,
        errorMessage: 'Failed to create room: $e',
      ));
    }
  }

  /// Updates an existing room in Firestore and reflects the change locally.
  Future<void> updateRoom(Room room) async {
    emit(state.copyWith(isLoading: true, errorMessage: null));
    try {
      await _roomRepository.update(room);

      final updatedList = state.rooms.map((r) {
        return r.id == room.id ? room : r;
      }).toList();

      final updatedSelected =
          state.selectedRoom?.id == room.id ? room : state.selectedRoom;

      emit(state.copyWith(
        isLoading: false,
        rooms: updatedList,
        selectedRoom: updatedSelected,
      ));
    } catch (e) {
      emit(state.copyWith(
        isLoading: false,
        errorMessage: 'Failed to update room: $e',
      ));
    }
  }

  /// Deletes a room by its document ID and removes it from the local state list.
  Future<void> deleteRoom(String id) async {
    emit(state.copyWith(isLoading: true, errorMessage: null));
    try {
      await _roomRepository.delete(id);

      final updatedList = state.rooms.where((r) => r.id != id).toList();
      emit(state.copyWith(isLoading: false, rooms: updatedList));
    } catch (e) {
      emit(state.copyWith(
        isLoading: false,
        errorMessage: 'Failed to delete room: $e',
      ));
    }
  }

  // ---------------------------------------------------------------------------
  // ROOM AVAILABILITY (FOR VENDOR SCHEDULE)
  // ---------------------------------------------------------------------------

  /// Fetches availability records for [roomId] on [date] as a one-time read.
  Future<void> fetchRoomAvailability({
    required String roomId,
    required DateTime date,
  }) async {
    emit(state.copyWith(isLoading: true, errorMessage: null));
    try {
      final availabilities =
          await _availabilityRepository.fetchAvailabilityForRoomDate(
        roomId: roomId,
        date: date,
      );
      emit(state.copyWith(isLoading: false, availabilities: availabilities));
    } catch (e) {
      emit(state.copyWith(
        isLoading: false,
        errorMessage: 'Failed to load room availability.',
      ));
    }
  }

  /// Subscribes to real-time availability records for [roomId] on [date].
  void watchRoomAvailability({
    required String roomId,
    required DateTime date,
  }) {
    emit(state.copyWith(isLoading: true, errorMessage: null));
    _availabilitySubscription?.cancel();

    _availabilitySubscription = _availabilityRepository
        .watchAvailabilityForRoomDate(roomId: roomId, date: date)
        .listen(
      (availabilities) {
        emit(state.copyWith(isLoading: false, availabilities: availabilities));
      },
      onError: (error) {
        emit(state.copyWith(
          isLoading: false,
          errorMessage: 'Failed to stream room availability: $error',
        ));
      },
    );
  }

  @override
  Future<void> close() {
    _availabilitySubscription?.cancel();
    return super.close();
  }
}
