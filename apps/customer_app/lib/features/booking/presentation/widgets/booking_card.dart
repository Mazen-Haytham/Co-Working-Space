import 'package:coworking_core/coworking_core.dart';
import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import 'date_pill.dart';

/// Displays a single customer booking with venue, room, schedule, status, and
/// an optional cancel action for confirmed bookings.
class BookingCard extends StatelessWidget {
  final Booking booking;
  final String venueName;
  final String roomName;
  final String timeSlotLabel;
  final bool isBusy;
  final VoidCallback? onCancel;

  const BookingCard({
    super.key,
    required this.booking,
    required this.venueName,
    required this.roomName,
    required this.timeSlotLabel,
    this.isBusy = false,
    this.onCancel,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final isConfirmed = booking.status == 'confirmed';
    final dateText = booking.bookingDate != null
        ? DatePill.formatDisplayDate(booking.bookingDate!)
        : 'Unknown date';
    final guestWord = booking.seatsBooked == 1 ? 'guest' : 'guests';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  venueName,
                  style: textTheme.titleMedium,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              _StatusChip(isConfirmed: isConfirmed, status: booking.status),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            roomName,
            style: textTheme.bodyMedium?.copyWith(color: AppColors.muted),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 12),
          _InfoRow(icon: Icons.calendar_today_outlined, text: dateText),
          const SizedBox(height: 6),
          _InfoRow(icon: Icons.schedule_rounded, text: timeSlotLabel),
          const SizedBox(height: 6),
          _InfoRow(
            icon: Icons.people_outline_rounded,
            text: '${booking.seatsBooked} $guestWord',
          ),
          if (isConfirmed && onCancel != null) ...[
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: isBusy ? null : onCancel,
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.error,
                  side: const BorderSide(color: AppColors.border),
                ),
                child: const Text('Cancel booking'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  final bool isConfirmed;
  final String status;

  const _StatusChip({required this.isConfirmed, required this.status});

  @override
  Widget build(BuildContext context) {
    final color = isConfirmed ? AppColors.success : AppColors.muted;
    final bg = isConfirmed
        ? AppColors.success.withValues(alpha: 0.1)
        : AppColors.slotUnavailable;
    final label = status.isEmpty
        ? 'Confirmed'
        : '${status[0].toUpperCase()}${status.substring(1)}';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelMedium
            ?.copyWith(color: color, fontWeight: FontWeight.w600),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String text;

  const _InfoRow({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 16, color: AppColors.muted),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: Theme.of(context).textTheme.bodyMedium,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}
