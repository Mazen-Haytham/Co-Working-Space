import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../shared/widgets/empty_state.dart';
import '../../../../shared/widgets/error_state.dart';
import '../../data/models/category.dart';
import '../../logic/category_cubit.dart';
import '../../logic/category_state.dart';
import '../../../venues/presentation/screens/vendor_venues_screen.dart';
import '../widgets/add_category_sheet.dart';
import '../widgets/category_tile.dart';

class VendorCategoriesScreen extends StatefulWidget {
  const VendorCategoriesScreen({super.key});

  @override
  State<VendorCategoriesScreen> createState() => _VendorCategoriesScreenState();
}

class _VendorCategoriesScreenState extends State<VendorCategoriesScreen> {
  final _searchController = TextEditingController();
  Timer? _searchDebounce;

  String? _pendingFeedback;

  @override
  void initState() {
    super.initState();
    context.read<CategoryCubit>().fetchCategories();
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _openAddSheet() async {
    final name = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const AddCategorySheet(),
    );

    if (!mounted || name == null) return;

    _pendingFeedback = 'Added "$name".';
    context.read<CategoryCubit>().createCategory(name);
  }

  Future<void> _openEditSheet(Category category) async {
    final updatedName = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => AddCategorySheet(initialName: category.name),
    );

    if (!mounted || updatedName == null || updatedName == category.name) {
      return;
    }

    _pendingFeedback = 'Renamed to "$updatedName".';
    context.read<CategoryCubit>().updateCategory(category.id, updatedName);
  }

  void _deleteCategory(Category category) {
    _pendingFeedback = 'Removed "${category.name}".';
    context.read<CategoryCubit>().deleteCategory(category.id);
  }

  // Debounce search requests
  void _onSearchChanged(String query) {
    setState(() {});

    _searchDebounce?.cancel();

    _searchDebounce = Timer(const Duration(milliseconds: 400), () {
      if (!mounted) return;

      context.read<CategoryCubit>().searchCategories(query);
    });
  }

  // Clear search immediately
  void _clearSearch() {
    _searchDebounce?.cancel();
    _searchController.clear();

    setState(() {});

    context.read<CategoryCubit>().searchCategories('');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Workspace Categories')),

      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openAddSheet,
        backgroundColor: AppColors.spruce,
        foregroundColor: AppColors.white,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        icon: const Icon(Icons.add),
        label: const Text('Add category'),
      ),

      body: BlocListener<CategoryCubit, CategoryState>(
        listenWhen: (prev, curr) => prev.isLoading && !curr.isLoading,

        listener: (context, state) {
          if (state.errorMessage != null) {
            _pendingFeedback = null;

            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.errorMessage!),
                backgroundColor: AppColors.brick,
              ),
            );
          } else if (_pendingFeedback != null) {
            final message = _pendingFeedback!;
            _pendingFeedback = null;

            ScaffoldMessenger.of(context)
                .showSnackBar(SnackBar(content: Text(message)));
          }
        },

        child: Column(
          children: [
            // Search field
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: TextField(
                controller: _searchController,
                onChanged: _onSearchChanged,
                decoration: InputDecoration(
                  hintText: 'Search categories...',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _searchController.text.isNotEmpty
                      ? IconButton(
                          onPressed: _clearSearch,
                          icon: const Icon(Icons.close),
                          tooltip: 'Clear search',
                        )
                      : null,
                ),
              ),
            ),

            // Categories list
            Expanded(
              child: BlocBuilder<CategoryCubit, CategoryState>(
                builder: (context, state) {
                  // Loading
                  if (state.isLoading && state.categories.isEmpty) {
                    return const Center(
                      child: CircularProgressIndicator(color: AppColors.spruce),
                    );
                  }

                  // Error
                  if (state.errorMessage != null && state.categories.isEmpty) {
                    return ErrorState(
                      message: state.errorMessage!,
                      onRetry: () =>
                          context.read<CategoryCubit>().fetchCategories(),
                    );
                  }

                  // Empty state
                  if (state.categories.isEmpty) {
                    final hasQuery = _searchController.text.trim().isNotEmpty;

                    return EmptyState(
                      title: hasQuery
                          ? 'No matching categories'
                          : 'No categories yet',
                      message: hasQuery
                          ? 'Try another search term or clear the filter.'
                          : 'Add your first workspace category to start organizing venues.',
                      actionLabel: hasQuery ? 'Clear search' : 'Add category',
                      onAction: hasQuery ? _clearSearch : _openAddSheet,
                    );
                  }

                  // Display categories
                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 88),
                    itemCount: state.categories.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final category = state.categories[index];
                      // Category tile
                      return CategoryTile(
                        category: category,
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => VendorVenuesScreen(
                                categoryId: category.id,
                                categoryName: category.name,
                              ),
                            ),
                          );
                        },
                        onEdit: () => _openEditSheet(category),
                        onDelete: () => _deleteCategory(category),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
