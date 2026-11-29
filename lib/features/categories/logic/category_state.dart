import 'package:equatable/equatable.dart';
import '../data/models/category.dart';

/// State representation for the Categories feature.
///
/// Extends [Equatable] so Flutter Bloc can compare states by value.
class CategoryState extends Equatable {
  /// The list of categories loaded from Firestore.
  final List<Category> categories;

  /// The currently selected single category, if any.
  final Category? selectedCategory;

  /// Indicates whether an operation is in progress.
  final bool isLoading;

  /// Error message if an operation failed, or null if there is no error.
  final String? errorMessage;

  const CategoryState({
    this.categories = const [],
    this.selectedCategory,
    this.isLoading = false,
    this.errorMessage,
  });

  /// Preserves existing state fields during loading or errors to prevent UI flickering.
  CategoryState copyWith({
    List<Category>? categories,
    Category? selectedCategory,
    bool? isLoading,
    String? errorMessage,
  }) {
    return CategoryState(
      categories: categories ?? this.categories,
      selectedCategory: selectedCategory ?? this.selectedCategory,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage ?? errorMessage,
    );
  }

  @override
  List<Object?> get props =>
      [categories, selectedCategory, isLoading, errorMessage];
}
