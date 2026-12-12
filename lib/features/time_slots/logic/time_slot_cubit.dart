import 'package:flutter_bloc/flutter_bloc.dart';

import '../data/models/time_slot.dart';
import '../data/repositories/time_slot_repository.dart';
import 'time_slot_state.dart';

/// Cubit responsible for managing time slot CRUD operations and state.
///
/// Communicates with [TimeSlotRepository] to interact with Firestore and emits
/// [TimeSlotState] instances that the UI reacts to.
class TimeSlotCubit extends Cubit<TimeSlotState> {
  final TimeSlotRepository _timeSlotRepository;

  TimeSlotCubit(this._timeSlotRepository) : super(const TimeSlotState());

  // ---------------------------------------------------------------------------
  // READ OPERATIONS
  // ---------------------------------------------------------------------------

  /// Fetches all available time slots from Firestore.
  Future<void> fetchTimeSlots() async {
    emit(state.copyWith(isLoading: true, errorMessage: null));
    try {
      final timeSlots = await _timeSlotRepository.fetchAll();
      emit(state.copyWith(isLoading: false, timeSlots: timeSlots));
    } catch (e) {
      emit(
        state.copyWith(
          isLoading: false,
          errorMessage: 'Failed to load time slots. Please try again.',
        ),
      );
    }
  }

  /// Loads existing time slots, seeding the defaults only when the collection
  /// is empty.
  Future<void> ensureDefaultTimeSlots() async {
    emit(state.copyWith(isLoading: true, clearError: true));
    try {
      var timeSlots = await _timeSlotRepository.fetchAll();
      if (timeSlots.isEmpty) {
        await _timeSlotRepository.seedDefaultTimeSlots();
        timeSlots = await _timeSlotRepository.fetchAll();
      }
      emit(
        state.copyWith(
          isLoading: false,
          timeSlots: timeSlots,
          clearError: true,
        ),
      );
    } catch (e) {
      emit(
        state.copyWith(
          isLoading: false,
          errorMessage: 'Failed to load default time slots. Please try again.',
        ),
      );
    }
  }

  /// Fetches a single time slot by its document ID.
  Future<void> fetchTimeSlotById(String id) async {
    emit(state.copyWith(isLoading: true, errorMessage: null));
    try {
      final timeSlot = await _timeSlotRepository.fetchById(id);
      emit(state.copyWith(isLoading: false, selectedTimeSlot: timeSlot));
    } catch (e) {
      emit(
        state.copyWith(
          isLoading: false,
          errorMessage: 'Failed to load time slot details.',
        ),
      );
    }
  }

  // ---------------------------------------------------------------------------
  // CREATE, UPDATE, DELETE OPERATIONS
  // ---------------------------------------------------------------------------

  /// Creates a new time slot in Firestore and adds it to the local state list.
  Future<void> createTimeSlot(TimeSlot timeSlot) async {
    emit(state.copyWith(isLoading: true, errorMessage: null));
    try {
      final newId = await _timeSlotRepository.create(timeSlot);
      final createdSlot = TimeSlot(
        id: newId,
        startTime: timeSlot.startTime,
        endTime: timeSlot.endTime,
        label: timeSlot.label,
      );

      final updatedList = List<TimeSlot>.from(state.timeSlots)
        ..add(createdSlot);
      emit(state.copyWith(isLoading: false, timeSlots: updatedList));
    } catch (e) {
      emit(
        state.copyWith(
          isLoading: false,
          errorMessage: 'Failed to create time slot: $e',
        ),
      );
    }
  }

  /// Updates an existing time slot in Firestore and reflects the change locally.
  Future<void> updateTimeSlot(TimeSlot timeSlot) async {
    emit(state.copyWith(isLoading: true, errorMessage: null));
    try {
      await _timeSlotRepository.update(timeSlot);

      final updatedList = state.timeSlots.map((slot) {
        return slot.id == timeSlot.id ? timeSlot : slot;
      }).toList();

      final updatedSelected = state.selectedTimeSlot?.id == timeSlot.id
          ? timeSlot
          : state.selectedTimeSlot;

      emit(
        state.copyWith(
          isLoading: false,
          timeSlots: updatedList,
          selectedTimeSlot: updatedSelected,
        ),
      );
    } catch (e) {
      emit(
        state.copyWith(
          isLoading: false,
          errorMessage: 'Failed to update time slot: $e',
        ),
      );
    }
  }

  /// Deletes a time slot by its ID and removes it from the local state list.
  Future<void> deleteTimeSlot(String id) async {
    emit(state.copyWith(isLoading: true, errorMessage: null));
    try {
      await _timeSlotRepository.delete(id);

      final updatedList = state.timeSlots
          .where((slot) => slot.id != id)
          .toList();
      emit(state.copyWith(isLoading: false, timeSlots: updatedList));
    } catch (e) {
      emit(
        state.copyWith(
          isLoading: false,
          errorMessage: 'Failed to delete time slot: $e',
        ),
      );
    }
  }
}
