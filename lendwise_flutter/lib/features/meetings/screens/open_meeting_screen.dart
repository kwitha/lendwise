import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:iconsax/iconsax.dart';
import 'package:intl/intl.dart';
import 'package:toastification/toastification.dart';
import '../../../core/constants/app_colors.dart';
import '../../../shared/widgets/app_button.dart';
import '../providers/meetings_provider.dart';

class OpenMeetingScreen extends ConsumerStatefulWidget {
  final int groupId;

  const OpenMeetingScreen({super.key, required this.groupId});

  @override
  ConsumerState<OpenMeetingScreen> createState() =>
      _OpenMeetingScreenState();
}

class _OpenMeetingScreenState
    extends ConsumerState<OpenMeetingScreen> {
  DateTime _selectedDate = DateTime.now();

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context:     context,
      initialDate: _selectedDate,
      firstDate:   DateTime.now().subtract(const Duration(days: 1)),
      lastDate:    DateTime.now().add(const Duration(days: 7)),
      selectableDayPredicate: (day) {
        // Only weekdays
        return day.weekday != DateTime.saturday &&
            day.weekday != DateTime.sunday;
      },
    );
    if (picked != null) {
      setState(() => _selectedDate = picked);
    }
  }

  Future<void> _open() async {
    final dateStr = DateFormat('yyyy-MM-dd').format(_selectedDate);
    final success = await ref
        .read(meetingActionsProvider.notifier)
        .openMeeting(widget.groupId, dateStr);

    if (!mounted) return;

    if (success) {
      toastification.show(
        context: context,
        type:    ToastificationType.success,
        title:   const Text('Meeting opened successfully'),
        autoCloseDuration: const Duration(seconds: 3),
      );
      context.pop();
    } else {
      final error = ref.read(meetingActionsProvider).error;
      toastification.show(
        context: context,
        type:    ToastificationType.error,
        title:   Text(error ?? 'Failed to open meeting'),
        autoCloseDuration: const Duration(seconds: 4),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final state       = ref.watch(meetingActionsProvider);
    final dayOfWeek   = DateFormat('EEEE').format(_selectedDate);
    final isWeekend   = _selectedDate.weekday == DateTime.saturday ||
        _selectedDate.weekday == DateTime.sunday;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Open Meeting'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => context.pop(),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [

            // ── Info card ─────────────────────────────────────
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.primary.withOpacity(0.06),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: AppColors.primary.withOpacity(0.2),
                ),
              ),
              child: Row(
                children: [
                  Icon(Iconsax.info_circle, color: AppColors.primary, size: 20),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Opening a meeting will automatically create savings '
                      'slots for all active members. Only one meeting '
                      'can be open at a time.',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),

            Text(
              'Select Meeting Date',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 4),
            Text(
              'Only weekdays (Monday – Friday) are allowed.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 20),

            // ── Date Picker ───────────────────────────────────
            GestureDetector(
              onTap: _pickDate,
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: isWeekend
                        ? AppColors.accentRed
                        : AppColors.primary,
                    width: 2,
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        Iconsax.calendar,
                        color: AppColors.primary,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            DateFormat('dd MMMM yyyy')
                                .format(_selectedDate),
                            style: Theme.of(context)
                                .textTheme
                                .headlineSmall
                                ?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            dayOfWeek,
                            style: Theme.of(context)
                                .textTheme
                                .bodyMedium
                                ?.copyWith(
                              color: isWeekend
                                  ? AppColors.accentRed
                                  : AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      Iconsax.edit,
                      color: AppColors.primary,
                      size: 18,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),

            // Weekend warning
            if (isWeekend)
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.accentRed.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: AppColors.accentRed.withOpacity(0.3),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      Iconsax.warning_2,
                      color: AppColors.accentRed,
                      size: 16,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Weekends are not allowed. Please select a weekday.',
                      style: TextStyle(
                        color: AppColors.accentRed,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),

            const Spacer(),

            // ── Open Button ───────────────────────────────────
            AppButton(
              label:     'Open Meeting',
              icon:      Iconsax.calendar_add,
              onPressed: isWeekend ? null : _open,
              isLoading: state.isLoading,
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }
}