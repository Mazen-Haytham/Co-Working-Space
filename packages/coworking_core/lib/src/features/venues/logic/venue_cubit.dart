import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';

import '../data/models/venue.dart';
import '../data/repositories/venue_repository.dart';
import 'venue_state.dart';

/// Cubit responsible for managing the state of venues in the application.
///
/// It communicates with [VenueRepository] to fetch data from Firestore
/// and emits [VenueState] instances that the UI reacts to.
class VenueCubit extends Cubit<VenueState> {
  final VenueRepository _venueRepository;

  /// Active subscription for real-time venue document changes.
  StreamSubscription<List<DocumentChange<Map<String, dynamic>>>>?
  _venuesSubscription;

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
      emit(
        state.copyWith(
          isLoading: false,
          errorMessage: 'Failed to load venues. Please try again.',
        ),
      );
    }
  }

  /// Subscribes to real-time venue changes from Firestore using [docChanges].
  ///
  /// - The initial snapshot receives all existing documents as [DocumentChangeType.added]
  ///   and populates the complete initial list.
  /// - Subsequent snapshots process only the changed documents:
  ///   * [DocumentChangeType.added]: appends new venue.
  ///   * [DocumentChangeType.modified]: replaces the modified venue matching by ID.
  ///   * [DocumentChangeType.removed]: removes the venue matching by ID.
  /// - Unchanged venue objects are preserved in memory without re-parsing.
  void watchVenues() {
    emit(state.copyWith(isLoading: true, errorMessage: null));
    _venuesSubscription?.cancel();

    bool isInitialSnapshot = true;

    _venuesSubscription = _venueRepository.venuesStream().listen(
      (docChanges) {
        // On the initial snapshot, start with a fresh list to reflect current Firestore state.
        // On subsequent snapshots, apply changes to a copy of the existing state list.
        final List<Venue> updatedVenues = isInitialSnapshot
            ? []
            : List<Venue>.from(state.venues);
        isInitialSnapshot = false;

        for (final change in docChanges) {
          final venue = Venue.fromDoc(change.doc);

          switch (change.type) {
            case DocumentChangeType.added:
              final index = updatedVenues.indexWhere((v) => v.id == venue.id);
              if (index == -1) {
                updatedVenues.add(venue);
              } else {
                updatedVenues[index] = venue;
              }
              break;

            case DocumentChangeType.modified:
              final index = updatedVenues.indexWhere((v) => v.id == venue.id);
              if (index != -1) {
                updatedVenues[index] = venue;
              } else {
                updatedVenues.add(venue);
              }
              break;

            case DocumentChangeType.removed:
              updatedVenues.removeWhere((v) => v.id == venue.id);
              break;
          }
        }

        emit(state.copyWith(isLoading: false, venues: updatedVenues));
      },
      onError: (error) {
        emit(
          state.copyWith(
            isLoading: false,
            errorMessage: 'Failed to stream venues: $error',
          ),
        );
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
      emit(
        state.copyWith(
          isLoading: false,
          errorMessage: 'Failed to load venue details.',
        ),
      );
    }
  }

  /// Fetches venues filtered by category ID.
  Future<void> fetchVenuesByCategory(String categoryId) async {
    emit(state.copyWith(isLoading: true, errorMessage: null));
    try {
      final venues = await _venueRepository.fetchByCategory(categoryId);
      emit(state.copyWith(isLoading: false, venues: venues));
    } catch (e) {
      emit(
        state.copyWith(
          isLoading: false,
          errorMessage: 'Failed to load venues for category.',
        ),
      );
    }
  }

  /// Searches venues whose name contains [query] (case-insensitive).
  Future<void> searchVenues(String query) async {
    emit(state.copyWith(isLoading: true, errorMessage: null));
    try {
      final venues = await _venueRepository.searchByName(query);
      emit(state.copyWith(isLoading: false, venues: venues));
    } catch (e) {
      emit(
        state.copyWith(
          isLoading: false,
          errorMessage: 'Failed to search venues. Please try again.',
        ),
      );
    }
  }

  // ---------------------------------------------------------------------------
  // IMAGE SELECTION
  // ---------------------------------------------------------------------------

  /// Stores the selected [image] in state so the UI can preview it before submission.
  void selectImage(XFile? image) {
    emit(state.copyWith(selectedImage: image, clearError: true));
  }

  /// Clears the temporarily selected image from state.
  void clearSelectedImage() {
    emit(state.copyWith(clearSelectedImage: true));
  }

  // ---------------------------------------------------------------------------
  // CREATE, UPDATE, DELETE OPERATIONS
  // ---------------------------------------------------------------------------

  /// Uploads the selected image to Cloudinary, creates a new venue in
  /// Firestore, adds it to the local state list, and resets [selectedImage].
  Future<Venue?> createVenue(Venue venue) async {
    final selectedImage = state.selectedImage;
    if (selectedImage == null) {
      emit(
        state.copyWith(
          errorMessage: 'Please select a venue image before submitting.',
        ),
      );
      return null;
    }

    emit(state.copyWith(isLoading: true, clearError: true));
    try {
      final createdVenue = await _venueRepository.create(
        venue,
        image: selectedImage,
      );

      final updatedList = List<Venue>.from(state.venues);
      if (updatedList.indexWhere((v) => v.id == createdVenue.id) == -1) {
        updatedList.add(createdVenue);
      }

      emit(
        state.copyWith(
          isLoading: false,
          venues: updatedList,
          clearSelectedImage: true,
        ),
      );
      return createdVenue;
    } catch (e) {
      emit(
        state.copyWith(
          isLoading: false,
          errorMessage: 'Failed to create venue: $e',
        ),
      );
      return null;
    }
  }

  /// Updates an existing venue in Firestore (uploading a new image to Cloudinary
  /// if one is selected) and reflects the change locally.
  Future<void> updateVenue(Venue venue) async {
    emit(state.copyWith(isLoading: true, clearError: true));
    try {
      final updatedVenue = await _venueRepository.update(
        venue,
        newImage: state.selectedImage,
      );

      final updatedList = state.venues.map((v) {
        return v.id == updatedVenue.id ? updatedVenue : v;
      }).toList();

      final updatedSelected = state.selectedVenue?.id == updatedVenue.id
          ? updatedVenue
          : state.selectedVenue;

      emit(
        state.copyWith(
          isLoading: false,
          venues: updatedList,
          selectedVenue: updatedSelected,
          clearSelectedImage: true,
        ),
      );
    } catch (e) {
      emit(
        state.copyWith(
          isLoading: false,
          errorMessage: 'Failed to update venue: $e',
        ),
      );
    }
  }

  /// Deletes a venue by its document ID and removes it from the local state list.
  Future<void> deleteVenue(String id) async {
    emit(state.copyWith(isLoading: true, errorMessage: null));
    try {
      await _venueRepository.delete(id);

      final updatedList = state.venues.where((v) => v.id != id).toList();

      emit(state.copyWith(isLoading: false, venues: updatedList));
    } catch (e) {
      emit(
        state.copyWith(
          isLoading: false,
          errorMessage: 'Failed to delete venue: $e',
        ),
      );
    }
  }

  @override
  Future<void> close() {
    // Cancel the Firestore stream subscription when Cubit is disposed to prevent memory leaks
    _venuesSubscription?.cancel();
    return super.close();
  }
}
