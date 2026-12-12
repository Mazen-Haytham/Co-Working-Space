import 'package:equatable/equatable.dart';
import 'package:image_picker/image_picker.dart';
import '../data/models/venue.dart';

/// State representation for the Venues feature.
///
/// Extends [Equatable] so Flutter Bloc can compare states by value.
/// This ensures widgets only rebuild when relevant fields actually change.
class VenueState extends Equatable {
  /// The list of venues loaded from Firestore.
  final List<Venue> venues;

  /// The currently selected single venue, if any.
  final Venue? selectedVenue;

  /// Temporarily holds the image selected by the vendor before submission.
  final XFile? selectedImage;

  /// Indicates whether an asynchronous operation is in progress.
  final bool isLoading;

  /// Error message if an operation failed, or null if there is no error.
  final String? errorMessage;

  const VenueState({
    this.venues = const [],
    this.selectedVenue,
    this.selectedImage,
    this.isLoading = false,
    this.errorMessage,
  });

  /// Creates a copy of this state with specified fields replaced.
  ///
  /// This pattern preserves existing data (like [venues]) during loading,
  /// preventing UI flickering or blank screens during background refreshes.
  VenueState copyWith({
    List<Venue>? venues,
    Venue? selectedVenue,
    XFile? selectedImage,
    bool clearSelectedImage = false,
    bool? isLoading,
    String? errorMessage,
    bool clearError = false,
  }) {
    return VenueState(
      venues: venues ?? this.venues,
      selectedVenue: selectedVenue ?? this.selectedVenue,
      selectedImage:
          clearSelectedImage ? null : (selectedImage ?? this.selectedImage),
      isLoading: isLoading ?? this.isLoading,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  List<Object?> get props => [
        venues,
        selectedVenue,
        selectedImage,
        isLoading,
        errorMessage,
      ];
}
