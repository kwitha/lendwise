import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:iconsax/iconsax.dart';
import 'package:toastification/toastification.dart';
import '../../../core/constants/app_colors.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_text_field.dart';
import '../providers/profile_provider.dart';

class ChangePasswordScreen extends ConsumerStatefulWidget {
  const ChangePasswordScreen({super.key});

  @override
  ConsumerState<ChangePasswordScreen> createState() =>
      _ChangePasswordScreenState();
}

class _ChangePasswordScreenState
    extends ConsumerState<ChangePasswordScreen> {
  final _formKey        = GlobalKey<FormState>();
  final _currentCtrl    = TextEditingController();
  final _newCtrl        = TextEditingController();
  final _confirmCtrl    = TextEditingController();

  @override
  void dispose() {
    _currentCtrl.dispose();
    _newCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    final success = await ref
        .read(changePasswordProvider.notifier)
        .changePassword(
          currentPassword: _currentCtrl.text,
          newPassword:     _newCtrl.text,
          confirmPassword: _confirmCtrl.text,
        );

    if (!mounted) return;

    if (success) {
      toastification.show(
        context: context,
        type:    ToastificationType.success,
        title:   const Text('Password changed successfully'),
        autoCloseDuration: const Duration(seconds: 3),
      );
      context.pop();
    } else {
      final error = ref.read(changePasswordProvider).error;
      toastification.show(
        context: context,
        type:    ToastificationType.error,
        title:   Text(error ?? 'Failed to change password'),
        autoCloseDuration: const Duration(seconds: 4),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(changePasswordProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Change Password'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => context.pop(),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [

              // ── Lock Icon ─────────────────────────────────────
              Center(
                child: Container(
                  width:  80,
                  height: 80,
                  decoration: BoxDecoration(
                    color:  AppColors.primary.withOpacity(0.1),
                    shape:  BoxShape.circle,
                  ),
                  child: const Icon(
                    Iconsax.lock,
                    color: AppColors.primary,
                    size:  36,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Center(
                child: Text(
                  'Update your password',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              Center(
                child: Text(
                  'Choose a strong password of at least 8 characters',
                  style: Theme.of(context).textTheme.bodySmall,
                  textAlign: TextAlign.center,
                ),
              ),
              const SizedBox(height: 32),

              // ── Fields ────────────────────────────────────────
              AppTextField(
                label:      'Current Password',
                controller: _currentCtrl,
                isPassword: true,
                prefixIcon: Iconsax.lock_1,
                validator: (v) =>
                    v == null || v.isEmpty
                        ? 'Current password required'
                        : null,
              ),
              const SizedBox(height: 16),
              AppTextField(
                label:      'New Password',
                controller: _newCtrl,
                isPassword: true,
                prefixIcon: Iconsax.lock,
                validator: (v) {
                  if (v == null || v.isEmpty) return 'New password required';
                  if (v.length < 8) return 'Min 8 characters';
                  return null;
                },
              ),
              const SizedBox(height: 16),
              AppTextField(
                label:      'Confirm New Password',
                controller: _confirmCtrl,
                isPassword: true,
                prefixIcon: Iconsax.lock,
                validator: (v) {
                  if (v == null || v.isEmpty) return 'Please confirm password';
                  if (v != _newCtrl.text) return 'Passwords do not match';
                  return null;
                },
              ),
              const SizedBox(height: 32),

              // ── Password Tips ─────────────────────────────────
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color:        AppColors.surfaceVariant,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Password Tips',
                      style: Theme.of(context).textTheme.titleMedium
                          ?.copyWith(fontSize: 13),
                    ),
                    const SizedBox(height: 8),
                    ...[
                      'Use at least 8 characters',
                      'Include uppercase and lowercase letters',
                      'Add numbers and special characters',
                      'Avoid using your name or email',
                    ].map((tip) => Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Row(
                        children: [
                          Icon(
                            Iconsax.tick_circle,
                            size:  12,
                            color: AppColors.accentGreen,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            tip,
                            style: Theme.of(context)
                                .textTheme
                                .bodySmall
                                ?.copyWith(fontSize: 11),
                          ),
                        ],
                      ),
                    )),
                  ],
                ),
              ),
              const SizedBox(height: 32),

              AppButton(
                label:     'Change Password',
                icon:      Iconsax.lock,
                onPressed: _submit,
                isLoading: state.isLoading,
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }
}