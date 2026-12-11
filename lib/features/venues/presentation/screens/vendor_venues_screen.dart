import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../app/router.dart';
import '../../../../shared/widgets/empty_state.dart';
import '../../../../shared/widgets/error_state.dart';
import '../../../rooms/logic/room_cubit.dart';
import '../../../rooms/logic/room_state.dart';
import '../../logic/venue_cubit.dart';
import '../../logic/venue_state.dart';
import '../widgets/venue_card.dart';

class VendorVenuesScreen extends StatefulWidget {
  final String categoryId;
  final String categoryName;

  const VendorVenuesScreen({
    super.key,
    required this.categoryId,
    required this.categoryName,
  });

  @override
  State<VendorVenuesScreen> createState() => _VendorVenuesScreenState();
}

class _VendorVenuesScreenState extends State<VendorVenuesScreen> {
  @override
  void initState() {
    super.initState();
    context.read<VenueCubit>().fetchVenuesByCategory(widget.categoryId);
    context.read<RoomCubit>().fetchAllRooms();
  }

  String _roomCountLabel(RoomState state, String venueId) {
    if (state.errorMessage != null) return 'Room count unavailable';
    if (state.isLoading && state.rooms.isEmpty) return 'Loading room count...';

    final count = state.rooms.where((room) => room.venueId == venueId).length;
    return count == 1 ? '1 room' : '$count rooms';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.categoryName)),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          Navigator.of(context).pushNamed<void>(
            AppRoutes.addVenue,
            arguments: widget.categoryId,
          );
        },
        backgroundColor: AppColors.spruce,
        foregroundColor: AppColors.white,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        icon: const Icon(Icons.add),
        label: const Text('Add venue'),
      ),
      body: BlocBuilder<VenueCubit, VenueState>(
        builder: (context, state) {
          final venues = state.venues
              .where((venue) => venue.categoryId == widget.categoryId)
              .toList();

          if (state.isLoading && venues.isEmpty) {
            return const Center(
              child: CircularProgressIndicator(color: AppColors.spruce),
            );
          }

          if (state.errorMessage != null && venues.isEmpty) {
            return ErrorState(
              message: state.errorMessage!,
              onRetry: () => context.read<VenueCubit>().fetchVenuesByCategory(
                widget.categoryId,
              ),
            );
          }

          if (venues.isEmpty) {
            return const EmptyState(
              title: 'No venues yet',
              message: 'Add a venue to this category to get started.',
            );
          }

          return BlocBuilder<RoomCubit, RoomState>(
            builder: (context, roomState) {
              return ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
                itemCount: venues.length,
                separatorBuilder: (_, _) => const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  final venue = venues[index];
                  return VenueCard(
                    venue: venue,
                    roomCountLabel: _roomCountLabel(roomState, venue.id),
                    onTap: () {
                      Navigator.of(context).pushNamed<void>(
                        AppRoutes.venueBookings,
                        arguments: venue,
                      );
                    },
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}
