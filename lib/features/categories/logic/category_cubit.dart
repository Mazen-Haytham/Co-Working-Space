import 'package:flutter_bloc/flutter_bloc.dart';
import '../data/models/category.dart';
import '../data/repositories/category_repository.dart';
import 'category_state.dart';

/// Cubit responsible for managing category CRUD operations and state.
///
/// Communicates with [CategoryRepository] to execute operations and emits
/// [CategoryState] instances that the UI reacts to.
class CategoryCubit extends Cubit<CategoryState> {
  final CategoryRepository _categoryRepository;

  CategoryCubit(this._categoryRepository) : super(const CategoryState());

  // ---------------------------------------------------------------------------
  // READ OPERATIONS
  // ---------------------------------------------------------------------------

  /// Fetches all categories from Firestore.
  Future<void> fetchCategories() async {
    emit(state.copyWith(isLoading: true, errorMessage: null));
    try {
      final categories = await _categoryRepository.fetchAll();
      emit(state.copyWith(isLoading: false, categories: categories));
    } catch (e) {
      emit(state.copyWith(
        isLoading: false,
        errorMessage: 'Failed to load categories. Please try again.',
      ));
    }
  }

  /// Fetches a single category by its document ID.
  Future<void> fetchCategoryById(String id) async {
    emit(state.copyWith(isLoading: true, errorMessage: null));
    try {
      final category = await _categoryRepository.fetchById(id);
      emit(state.copyWith(isLoading: false, selectedCategory: category));
    } catch (e) {
      emit(state.copyWith(
        isLoading: false,
        errorMessage: 'Failed to load category details.',
      ));
    }
  }

  /// Searches categories by [query] (returns all when [query] is empty).
  Future<void> searchCategories(String query) async {
    emit(state.copyWith(isLoading: true, errorMessage: null));
    try {
      final categories = await _categoryRepository.searchByName(query);
      emit(state.copyWith(isLoading: false, categories: categories));
    } catch (e) {
      emit(state.copyWith(
        isLoading: false,
        errorMessage: 'Failed to search categories. Please try again.',
      ));
    }
  }

  // ---------------------------------------------------------------------------
  // CREATE OPERATION
  // ---------------------------------------------------------------------------

  /// Creates a new category and adds it to the local state list.
  Future<void> createCategory(String name) async {
    emit(state.copyWith(isLoading: true, errorMessage: null));
    try {
      final newId = await _categoryRepository.create(name);
      final newCategory = Category(id: newId, name: name);
      final updatedList = List<Category>.from(state.categories)..add(newCategory);

      emit(state.copyWith(isLoading: false, categories: updatedList));
    } catch (e) {
      emit(state.copyWith(
        isLoading: false,
        errorMessage: 'Failed to create category: $e',
      ));
    }
  }

  // ---------------------------------------------------------------------------
  // UPDATE OPERATION
  // ---------------------------------------------------------------------------

  /// Updates an existing category's name and updates it in the local state list.
  Future<void> updateCategory(String id, String name) async {
    emit(state.copyWith(isLoading: true, errorMessage: null));
    try {
      await _categoryRepository.update(id, name);

      final updatedList = state.categories.map((cat) {
        return cat.id == id ? Category(id: id, name: name) : cat;
      }).toList();

      Category? updatedSelected = state.selectedCategory;
      if (updatedSelected?.id == id) {
        updatedSelected = Category(id: id, name: name);
      }

      emit(state.copyWith(
        isLoading: false,
        categories: updatedList,
        selectedCategory: updatedSelected,
      ));
    } catch (e) {
      emit(state.copyWith(
        isLoading: false,
        errorMessage: 'Failed to update category: $e',
      ));
    }
  }

  // ---------------------------------------------------------------------------
  // DELETE OPERATION
  // ---------------------------------------------------------------------------

  /// Deletes a category by its ID and removes it from the local state list.
  Future<void> deleteCategory(String id) async {
    emit(state.copyWith(isLoading: true, errorMessage: null));
    try {
      await _categoryRepository.delete(id);

      final updatedList =
          state.categories.where((cat) => cat.id != id).toList();

      Category? updatedSelected = state.selectedCategory;
      if (updatedSelected?.id == id) {
        updatedSelected = null;
      }

      emit(state.copyWith(
        isLoading: false,
        categories: updatedList,
        selectedCategory: updatedSelected,
      ));
    } catch (e) {
      emit(state.copyWith(
        isLoading: false,
        errorMessage: 'Failed to delete category: $e',
      ));
    }
  }
}
