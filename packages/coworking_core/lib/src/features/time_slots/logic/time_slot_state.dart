import 'package:equatable/equatable.dart';

import '../data/models/time_slot.dart';

/// State representation for the TimeSlots feature.
///
/// Extends [Equatable] so Flutter Bloc can compare states by value.
class TimeSlotState extends Equatable {
  /// The list of available time slots loaded from Firestore.
  final List<TimeSlot> timeSlots;

  /// The currently selected time slot, if any.
  final TimeSlot? selectedTimeSlot;

  /// Indicates whether an asynchronous operation is in progress.
  final bool isLoading;

  /// Error message if an operation failed, or null if there is no error.
  final String? errorMessage;

  const TimeSlotState({
    this.timeSlots = const [],
    this.selectedTimeSlot,
    this.isLoading = false,
    this.errorMessage,
  });

  /// Preserves existing state data during loading or errors.
  TimeSlotState copyWith({
    List<TimeSlot>? timeSlots,
    TimeSlot? selectedTimeSlot,
    bool? isLoading,
    String? errorMessage,
    bool clearError = false,
  }) {
    return TimeSlotState(
      timeSlots: timeSlots ?? this.timeSlots,
      selectedTimeSlot: selectedTimeSlot ?? this.selectedTimeSlot,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  List<Object?> get props => [
    timeSlots,
    selectedTimeSlot,
    isLoading,
    errorMessage,
  ];
}
