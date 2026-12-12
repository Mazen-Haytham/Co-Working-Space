import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../shared/widgets/error_state.dart';
import '../../../time_slots/logic/time_slot_cubit.dart';
import '../../../time_slots/logic/time_slot_state.dart';

class TimeSlotsPreview extends StatefulWidget {
  const TimeSlotsPreview({super.key});

  @override
  State<TimeSlotsPreview> createState() => _TimeSlotsPreviewState();
}

class _TimeSlotsPreviewState extends State<TimeSlotsPreview> {
  @override
  void initState() {
    super.initState();
    final cubit = context.read<TimeSlotCubit>();
    if (cubit.state.timeSlots.isEmpty && !cubit.state.isLoading) {
      cubit.ensureDefaultTimeSlots();
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<TimeSlotCubit, TimeSlotState>(
      builder: (context, state) {
        if (state.isLoading && state.timeSlots.isEmpty) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: CircularProgressIndicator(color: AppColors.spruce),
            ),
          );
        }

        if (state.errorMessage != null && state.timeSlots.isEmpty) {
          return ErrorState(
            message: state.errorMessage!,
            onRetry: () =>
                context.read<TimeSlotCubit>().ensureDefaultTimeSlots(),
          );
        }

        if (state.timeSlots.isEmpty) {
          return const Text('No time slots available.');
        }

        return Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final slot in state.timeSlots)
              Chip(
                label: Text(slot.label),
                backgroundColor: AppColors.white,
                side: const BorderSide(color: AppColors.stone),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
          ],
        );
      },
    );
  }
}
