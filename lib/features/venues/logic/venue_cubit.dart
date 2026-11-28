import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../data/models/venue.dart';
import '../data/repositories/venue_repository.dart';
import 'venue_state.dart';

/// Cubit responsible for managing the state of venues in the application.
///
/// It communicates with [VenueRepository] to fetch data from Firestore
/// and emits [VenueState] instances that the UI reacts to.
class VenueCubit extends Cubit<VenueState> {
  final VenueRepository _venueRepository;

  /// Active subscription for real-time venue updates.
  StreamSubscription<List<Venue>>? _venuesSubscription;

  VenueCubit(this._venueRepository) : super(const VenueState());

  /// One-time fetch of all venues.
  ///
  /// Emits a loading state while keeping current venues visible in UI,
  /// then emits updated venues or an error message.
  Future<void> fetchVenues() async {
    emit(state.copyWith(isLoading: true, errorMessage: null));
    try {
      final venues = await _venueRepository.fetchAll();
      emit(state.copyWith(isLoading: false, venues: venues));
    } catch (e) {
      emit(state.copyWith(
        isLoading: false,
        errorMessage: 'Failed to load venues. Please try again.',
      ));
    }
  }

  /// Subscribes to real-time venue changes from Firestore.
  ///
  /// Emits new states automatically whenever documents in 'venues' change.
  void watchVenues() {
    emit(state.copyWith(isLoading: true, errorMessage: null));
    _venuesSubscription?.cancel();
    _venuesSubscription = _venueRepository.venuesStream().listen(
      (venues) {
        emit(state.copyWith(isLoading: false, venues: venues));
      },
      onError: (error) {
        emit(state.copyWith(
          isLoading: false,
          errorMessage: 'Failed to stream venues: $error',
        ));
      },
    );
  }

  /// Fetches a single venue by its document ID.
  Future<void> fetchVenueById(String id) async {
    emit(state.copyWith(isLoading: true, errorMessage: null));
    try {
      final venue = await _venueRepository.fetchById(id);
      emit(state.copyWith(isLoading: false, selectedVenue: venue));
    } catch (e) {
      emit(state.copyWith(
        isLoading: false,
        errorMessage: 'Failed to load venue details.',
      ));
    }
  }

  /// Fetches venues filtered by category ID.
  Future<void> fetchVenuesByCategory(String categoryId) async {
    emit(state.copyWith(isLoading: true, errorMessage: null));
    try {
      final venues = await _venueRepository.fetchByCategory(categoryId);
      emit(state.copyWith(isLoading: false, venues: venues));
    } catch (e) {
      emit(state.copyWith(
        isLoading: false,
        errorMessage: 'Failed to load venues for category.',
      ));
    }
  }

  @override
  Future<void> close() {
    // Cancel the Firestore stream subscription when Cubit is disposed to prevent memory leaks
    _venuesSubscription?.cancel();
    return super.close();
  }
}
