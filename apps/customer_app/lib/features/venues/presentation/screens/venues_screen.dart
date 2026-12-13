import 'package:coworking_core/coworking_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/route_args.dart';
import '../../../../app/router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/widgets/app_search_field.dart';
import '../../../../shared/widgets/state_views.dart';
import '../widgets/venue_card.dart';

/// Displays venues filtered by category or searched by name.
///
/// Uses a screen-scoped [VenueCubit] so category results and search results
/// never overwrite each other across navigation.
class VenuesScreen extends StatelessWidget {
  final VenuesArgs args;

  const VenuesScreen({super.key, required this.args});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<VenueCubit>(
      create: (_) {
        final cubit = VenueCubit(VenueRepository());
        if (args.categoryId != null) {
          cubit.fetchVenuesByCategory(args.categoryId!);
        } else {
          cubit.searchVenues(args.searchQuery ?? '');
        }
        return cubit;
      },
      child: _VenuesView(args: args),
    );
  }
}

class _VenuesView extends StatefulWidget {
  final VenuesArgs args;

  const _VenuesView({required this.args});

  @override
  State<_VenuesView> createState() => _VenuesViewState();
}

class _VenuesViewState extends State<_VenuesView> {
  late final TextEditingController _searchController;
  late String _currentQuery;

  bool get _isCategoryMode => widget.args.categoryId != null;

  @override
  void initState() {
    super.initState();
    _currentQuery = widget.args.searchQuery ?? '';
    _searchController = TextEditingController(text: _currentQuery);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _reload() {
    final cubit = context.read<VenueCubit>();
    if (_isCategoryMode) {
      return cubit.fetchVenuesByCategory(widget.args.categoryId!);
    }
    return cubit.searchVenues(_currentQuery);
  }

  void _onSearchSubmitted(String query) {
    _currentQuery = query.trim();
    context.read<VenueCubit>().searchVenues(_currentQuery);
  }

  @override
  Widget build(BuildContext context) {
    final title = _isCategoryMode
        ? (widget.args.categoryName ?? 'Venues')
        : 'Venues';

    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: SafeArea(
        child: Column(
          children: [
            if (!_isCategoryMode)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                child: AppSearchField(
                  controller: _searchController,
                  hintText: 'Search venues by name',
                  onSubmitted: _onSearchSubmitted,
                  onClear: () => _onSearchSubmitted(''),
                ),
              ),
            Expanded(
              child: BlocBuilder<VenueCubit, VenueState>(
                builder: (context, state) {
                  if (state.isLoading && state.venues.isEmpty) {
                    return const AppLoadingView(message: 'Loading venues...');
                  }

                  if (state.errorMessage != null &&
                      state.venues.isEmpty &&
                      !state.isLoading) {
                    return AppErrorView(
                      message: state.errorMessage!,
                      onRetry: _reload,
                    );
                  }

                  if (state.venues.isEmpty) {
                    return AppEmptyView(
                      icon: Icons.apartment_outlined,
                      title: 'No venues found',
                      subtitle: _isCategoryMode
                          ? 'There are no venues in this category yet.'
                          : 'Try a different venue name.',
                      actionLabel: 'Refresh',
                      onAction: _reload,
                    );
                  }

                  return RefreshIndicator(
                    color: AppColors.primary,
                    onRefresh: _reload,
                    child: ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                      physics: const AlwaysScrollableScrollPhysics(),
                      itemCount: state.venues.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 12),
                      itemBuilder: (context, index) {
                        final venue = state.venues[index];
                        return VenueCard(
                          venue: venue,
                          onTap: () => Navigator.pushNamed(
                            context,
                            AppRoutes.venueDetails,
                            arguments: venue,
                          ),
                        );
                      },
                    ),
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
