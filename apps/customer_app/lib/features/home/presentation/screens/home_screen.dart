import 'package:coworking_core/coworking_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/route_args.dart';
import '../../../../app/router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/widgets/app_search_field.dart';
import '../../../../shared/widgets/state_views.dart';
import '../../../auth/logic/auth_cubit.dart';
import '../../../auth/logic/auth_state.dart';
import '../../../booking/presentation/widgets/my_bookings_view.dart';
import '../widgets/category_tile.dart';

/// Customer home screen with venue search and workspace categories.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _searchController = TextEditingController();
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<CategoryCubit>().fetchCategories();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _submitSearch(String query) {
    final trimmed = query.trim();
    Navigator.pushNamed(
      context,
      AppRoutes.venues,
      arguments: VenuesArgs(searchQuery: trimmed),
    );
  }

  void _openCategory(Category category) {
    Navigator.pushNamed(
      context,
      AppRoutes.venues,
      arguments: VenuesArgs(
        categoryId: category.id,
        categoryName: category.name,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(_currentIndex == 0 ? 'Co-Working Space' : 'My Bookings'),
        actions: [
          BlocBuilder<AuthCubit, AuthState>(
            buildWhen: (prev, curr) => prev.isLoading != curr.isLoading,
            builder: (context, authState) {
              return IconButton(
                tooltip: 'Sign out',
                onPressed: authState.isLoading
                    ? null
                    : () => context.read<AuthCubit>().signOut(),
                icon: const Icon(Icons.logout_rounded, color: AppColors.muted),
              );
            },
          ),
        ],
      ),
      body: SafeArea(
        child: _currentIndex == 0
            ? _buildExploreBody(textTheme)
            : const MyBookingsView(),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (index) => setState(() => _currentIndex = index),
        backgroundColor: AppColors.surface,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.explore_outlined),
            selectedIcon: Icon(Icons.explore),
            label: 'Explore',
          ),
          NavigationDestination(
            icon: Icon(Icons.receipt_long_outlined),
            selectedIcon: Icon(Icons.receipt_long),
            label: 'My Bookings',
          ),
        ],
      ),
    );
  }

  Widget _buildExploreBody(TextTheme textTheme) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Find your workspace', style: textTheme.headlineMedium),
          const SizedBox(height: 12),
          AppSearchField(
            controller: _searchController,
            hintText: 'Search venues by name',
            onSubmitted: _submitSearch,
          ),
          const SizedBox(height: 20),
          Text('Categories', style: textTheme.bodySmall),
          const SizedBox(height: 10),
          Expanded(
            child: BlocBuilder<CategoryCubit, CategoryState>(
              builder: (context, state) {
                if (state.isLoading && state.categories.isEmpty) {
                  return const AppLoadingView(message: 'Loading categories...');
                }

                if (state.errorMessage != null && state.categories.isEmpty) {
                  return AppErrorView(
                    message: state.errorMessage!,
                    onRetry: () =>
                        context.read<CategoryCubit>().fetchCategories(),
                  );
                }

                if (state.categories.isEmpty) {
                  return AppEmptyView(
                    icon: Icons.workspaces_outlined,
                    title: 'No categories yet',
                    subtitle: 'Check back soon for available workspaces.',
                    actionLabel: 'Refresh',
                    onAction: () =>
                        context.read<CategoryCubit>().fetchCategories(),
                  );
                }

                return RefreshIndicator(
                  color: AppColors.primary,
                  onRefresh: () =>
                      context.read<CategoryCubit>().fetchCategories(),
                  child: GridView.builder(
                    physics: const AlwaysScrollableScrollPhysics(),
                    itemCount: state.categories.length,
                    gridDelegate:
                        const SliverGridDelegateWithMaxCrossAxisExtent(
                          maxCrossAxisExtent: 220,
                          mainAxisExtent: 124,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                        ),
                    itemBuilder: (context, index) {
                      final category = state.categories[index];
                      return CategoryTile(
                        category: category,
                        onTap: () => _openCategory(category),
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
