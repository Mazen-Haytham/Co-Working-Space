import 'dart:math' as math;

import 'package:coworking_core/coworking_core.dart';
import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';

/// Visual representation of a room's table and chairs for the room plan.
///
/// Chairs are split between the left (`ceil(n / 2)`) and right (`floor(n / 2)`)
/// sides of the table, and table height scales with seat count.
class RoomTable extends StatelessWidget {
  final Room room;
  final bool isSelected;
  final VoidCallback onTap;

  const RoomTable({
    super.key,
    required this.room,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final seats = math.max(0, room.seatsNumber);
    final leftSeats = (seats + 1) ~/ 2;
    final rightSeats = seats ~/ 2;
    final maxSideSeats = math.max(1, leftSeats);

    final chairColor = isSelected ? AppColors.periwinkle : AppColors.table;
    final seatWord = seats == 1 ? 'seat' : 'seats';
    final textTheme = Theme.of(context).textTheme;

    return Semantics(
      button: true,
      selected: isSelected,
      label: '${room.name}, $seats $seatWord',
      hint: 'Double tap to select',
      child: LayoutBuilder(
        builder: (context, constraints) {
          // 8px chair + 4px gap on each side = 24px reserved around the table.
          final tableWidth = math.max(48.0, constraints.maxWidth - 24.0);
          final tableHeight = math.max(
            tableWidth,
            44.0 + (maxSideSeats - 1) * 28.0,
          );

          return InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                ExcludeSemantics(
                  child: _ChairColumn(
                    count: leftSeats,
                    height: tableHeight,
                    color: chairColor,
                  ),
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    height: tableHeight,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(10),
                      color: isSelected ? AppColors.periwinkle : null,
                      gradient: isSelected
                          ? null
                          : const LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [AppColors.tableTop, AppColors.table],
                            ),
                    ),
                    child: Text(
                      room.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: textTheme.bodySmall?.copyWith(
                        color: AppColors.ink,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                ExcludeSemantics(
                  child: _ChairColumn(
                    count: rightSeats,
                    height: tableHeight,
                    color: chairColor,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _ChairColumn extends StatelessWidget {
  final int count;
  final double height;
  final Color color;

  const _ChairColumn({
    required this.count,
    required this.height,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    if (count == 0) {
      return SizedBox(width: 8, height: height);
    }

    return SizedBox(
      width: 8,
      height: height,
      child: Column(
        mainAxisAlignment: count == 1
            ? MainAxisAlignment.center
            : MainAxisAlignment.spaceEvenly,
        children: List.generate(
          count,
          (_) => AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            width: 8,
            height: 18,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
        ),
      ),
    );
  }
}
