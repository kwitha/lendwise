import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:iconsax/iconsax.dart';
import 'package:toastification/toastification.dart';
import '../../../core/constants/app_colors.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_text_field.dart';
import '../providers/groups_provider.dart';

class CreateGroupScreen extends ConsumerStatefulWidget {
  const CreateGroupScreen({super.key});

  @override
  ConsumerState<CreateGroupScreen> createState() =>
      _CreateGroupScreenState();
}

class _CreateGroupScreenState extends ConsumerState<CreateGroupScreen> {
  final _formKey      = GlobalKey<FormState>();
  final _nameCtrl     = TextEditingController();
  final _venueCtrl    = TextEditingController();
  String _meetingDay  = 'monday';
  String? _meetingTime;

  final _days = [
    'monday', 'tuesday', 'wednesday', 'thursday', 'friday',
  ];

  final _times = [
    '07:00', '08:00', '09:00', '10:00', '11:00',
    '12:00', '13:00', '14:00', '15:00', '16:00',
  ];

  @override
  void dispose() {
    _nameCtrl.dispose();
    _venueCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    final success = await ref.read(createGroupProvider.notifier).createGroup(
      name:         _nameCtrl.text.trim(),
      meetingDay:   _meetingDay,
      meetingTime:  _meetingTime,
      meetingVenue: _venueCtrl.text.trim().isEmpty
          ? null
          : _venueCtrl.text.trim(),
    );

    if (!mounted) return;

    if (success) {
      toastification.show(
        context: context,
        type:    ToastificationType.success,
        title:   const Text('Group created successfully'),
        autoCloseDuration: const Duration(seconds: 3),
      );
      context.pop();
    } else {
      final error = ref.read(createGroupProvider).error;
      toastification.show(
        context: context,
        type:    ToastificationType.error,
        title:   Text(error ?? 'Failed to create group'),
        autoCloseDuration: const Duration(seconds: 4),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(createGroupProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Create Group'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => context.pop(),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [

              // ── Header ────────────────────────────────────────
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.primary.withOpacity(0.06),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: AppColors.primary.withOpacity(0.15),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      Iconsax.user_add,
                      color: AppColors.primary,
                      size: 22,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'New groups start in training status. '
                        'You must record 3 training sessions before '
                        'activating the group.',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // ── Group Name ────────────────────────────────────
              Text(
                'Group Details',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 12),
              AppTextField(
                label:     'Group Name',
                hint:      'e.g. Mathare Traders',
                controller: _nameCtrl,
                prefixIcon: Iconsax.people,
                validator: (v) {
                  if (v == null || v.isEmpty) return 'Group name is required';
                  if (v.length < 3) return 'Name must be at least 3 characters';
                  return null;
                },
              ),
              const SizedBox(height: 16),
              AppTextField(
                label:      'Meeting Venue',
                hint:       'e.g. Mathare Community Hall',
                controller: _venueCtrl,
                prefixIcon: Iconsax.location,
              ),
              const SizedBox(height: 24),

              // ── Meeting Day ────────────────────────────────────
              Text(
                'Meeting Schedule',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 12),
              Text(
                'Meeting Day',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _days.map((day) {
                  final selected = _meetingDay == day;
                  return GestureDetector(
                    onTap: () => setState(() => _meetingDay = day),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: selected
                            ? AppColors.primary
                            : AppColors.surfaceVariant,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: selected
                              ? AppColors.primary
                              : AppColors.border,
                        ),
                      ),
                      child: Text(
                        _capitalize(day),
                        style: TextStyle(
                          color: selected
                              ? Colors.white
                              : AppColors.textSecondary,
                          fontWeight: selected
                              ? FontWeight.w600
                              : FontWeight.w400,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),

              // ── Meeting Time ───────────────────────────────────
              Text(
                'Meeting Time (Optional)',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _times.map((time) {
                  final selected = _meetingTime == time;
                  return GestureDetector(
                    onTap: () => setState(() => _meetingTime =
                        selected ? null : time),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: selected
                            ? AppColors.accent.withOpacity(0.1)
                            : AppColors.surfaceVariant,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: selected
                              ? AppColors.accent
                              : AppColors.border,
                        ),
                      ),
                      child: Text(
                        time,
                        style: TextStyle(
                          color: selected
                              ? AppColors.accent
                              : AppColors.textSecondary,
                          fontWeight: selected
                              ? FontWeight.w600
                              : FontWeight.w400,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 32),

              // ── Submit ────────────────────────────────────────
              AppButton(
                label:     'Create Group',
                onPressed: _submit,
                isLoading: state.isLoading,
                icon:      Iconsax.user_add,
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  String _capitalize(String s) =>
      s.isEmpty ? s : '${s[0].toUpperCase()}${s.substring(1)}';
}