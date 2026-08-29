import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:iconsax/iconsax.dart';
import 'package:toastification/toastification.dart';
import '../../../core/constants/app_colors.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_text_field.dart';
import '../providers/members_provider.dart';

class RegisterMemberScreen extends ConsumerStatefulWidget {
  final int groupId;

  const RegisterMemberScreen({super.key, required this.groupId});

  @override
  ConsumerState<RegisterMemberScreen> createState() =>
      _RegisterMemberScreenState();
}

class _RegisterMemberScreenState
    extends ConsumerState<RegisterMemberScreen> {
  final _formKey         = GlobalKey<FormState>();
  int   _currentStep     = 0;

  // Controllers
  final _nameCtrl        = TextEditingController();
  final _emailCtrl       = TextEditingController();
  final _passwordCtrl    = TextEditingController();
  final _phoneCtrl       = TextEditingController();
  final _mpesaCtrl       = TextEditingController();
  final _idCtrl          = TextEditingController();
  final _businessCtrl    = TextEditingController();
  final _permitCtrl      = TextEditingController();
  final _businessDescCtrl= TextEditingController();
  final _locationCtrl    = TextEditingController();
  final _capitalCtrl     = TextEditingController();
  final _homeCtrl        = TextEditingController();
  final _collateralCtrl  = TextEditingController();
  bool  _regFeePaid      = false;

  @override
  void dispose() {
    for (final c in [
      _nameCtrl, _emailCtrl, _passwordCtrl, _phoneCtrl,
      _mpesaCtrl, _idCtrl, _businessCtrl, _permitCtrl,
      _businessDescCtrl, _locationCtrl, _capitalCtrl,
      _homeCtrl, _collateralCtrl,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    final success = await ref.read(registerMemberProvider.notifier).register(
      groupId:              widget.groupId,
      name:                 _nameCtrl.text.trim(),
      email:                _emailCtrl.text.trim(),
      password:             _passwordCtrl.text,
      phone:                _phoneCtrl.text.trim(),
      mpesaNumber:          _mpesaCtrl.text.trim(),
      idNumber:             _idCtrl.text.trim(),
      businessName:         _businessCtrl.text.trim(),
      businessPermitNumber: _permitCtrl.text.trim().isEmpty
          ? null
          : _permitCtrl.text.trim(),
      businessDescription:  _businessDescCtrl.text.trim().isEmpty
          ? null
          : _businessDescCtrl.text.trim(),
      businessLocation:     _locationCtrl.text.trim().isEmpty
          ? null
          : _locationCtrl.text.trim(),
      estimatedBusinessCapital: _capitalCtrl.text.trim().isEmpty
          ? null
          : double.tryParse(_capitalCtrl.text.trim()),
      homeAddress:          _homeCtrl.text.trim().isEmpty
          ? null
          : _homeCtrl.text.trim(),
      collateralDescription: _collateralCtrl.text.trim().isEmpty
          ? null
          : _collateralCtrl.text.trim(),
      registrationFeePaid:  _regFeePaid,
      registrationFeePaidAt: _regFeePaid
          ? DateTime.now().toIso8601String().split('T').first
          : null,
    );

    if (!mounted) return;

    if (success) {
      toastification.show(
        context: context,
        type:    ToastificationType.success,
        title:   const Text('Member registered successfully'),
        autoCloseDuration: const Duration(seconds: 3),
      );
      context.pop();
    } else {
      final error = ref.read(registerMemberProvider).error;
      toastification.show(
        context: context,
        type:    ToastificationType.error,
        title:   Text(error ?? 'Registration failed'),
        autoCloseDuration: const Duration(seconds: 4),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(registerMemberProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Register Member'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => context.pop(),
        ),
      ),
      body: Form(
        key: _formKey,
        child: Stepper(
          currentStep: _currentStep,
          onStepTapped: (s) => setState(() => _currentStep = s),
          onStepContinue: () {
            if (_currentStep < 2) {
              setState(() => _currentStep++);
            } else {
              _submit();
            }
          },
          onStepCancel: () {
            if (_currentStep > 0) {
              setState(() => _currentStep--);
            } else {
              context.pop();
            }
          },
          controlsBuilder: (context, details) {
            final isLast = _currentStep == 2;
            return Padding(
              padding: const EdgeInsets.only(top: 16),
              child: Row(
                children: [
                  Expanded(
                    child: AppButton(
                      label:     isLast ? 'Register Member' : 'Next',
                      onPressed: details.onStepContinue,
                      isLoading: isLast && state.isLoading,
                      icon:      isLast
                          ? Iconsax.user_add
                          : Icons.arrow_forward_rounded,
                    ),
                  ),
                  if (_currentStep > 0) ...[
                    const SizedBox(width: 12),
                    Expanded(
                      child: AppButton(
                        label:    'Back',
                        type:     ButtonType.secondary,
                        onPressed: details.onStepCancel,
                      ),
                    ),
                  ],
                ],
              ),
            );
          },
          steps: [
            // ── Step 1: Personal Info ─────────────────────────
            Step(
              title: const Text('Personal Info'),
              subtitle: const Text('Name, email, ID, phone'),
              isActive: _currentStep >= 0,
              state: _currentStep > 0
                  ? StepState.complete
                  : StepState.indexed,
              content: Column(
                children: [
                  AppTextField(
                    label:      'Full Name',
                    hint:       'e.g. Jane Wanjiku',
                    controller: _nameCtrl,
                    prefixIcon: Iconsax.user,
                    validator:  (v) =>
                        v == null || v.isEmpty ? 'Name required' : null,
                  ),
                  const SizedBox(height: 12),
                  AppTextField(
                    label:        'Email Address',
                    hint:         'e.g. jane.wanjiku.matharetraders@lendwise.com',
                    controller:   _emailCtrl,
                    keyboardType: TextInputType.emailAddress,
                    prefixIcon:   Iconsax.sms,
                    validator: (v) {
                      if (v == null || v.isEmpty) return 'Email required';
                      if (!v.contains('@')) return 'Invalid email';
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  AppTextField(
                    label:      'Password',
                    controller: _passwordCtrl,
                    isPassword: true,
                    prefixIcon: Iconsax.lock,
                    validator: (v) => v != null && v.length >= 8
                        ? null
                        : 'Min 8 characters',
                  ),
                  const SizedBox(height: 12),
                  AppTextField(
                    label:        'Phone Number',
                    hint:         '0712 345 678',
                    controller:   _phoneCtrl,
                    keyboardType: TextInputType.phone,
                    prefixIcon:   Iconsax.call,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                    ],
                    validator: (v) =>
                        v == null || v.isEmpty ? 'Phone required' : null,
                  ),
                  const SizedBox(height: 12),
                  AppTextField(
                    label:        'M-Pesa Number',
                    hint:         '0712 345 678',
                    controller:   _mpesaCtrl,
                    keyboardType: TextInputType.phone,
                    prefixIcon:   Iconsax.mobile,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                    ],
                    validator: (v) =>
                        v == null || v.isEmpty ? 'M-Pesa number required' : null,
                  ),
                  const SizedBox(height: 12),
                  AppTextField(
                    label:      'National ID / Passport No.',
                    hint:       'e.g. 12345678',
                    controller: _idCtrl,
                    prefixIcon: Iconsax.card,
                    validator:  (v) =>
                        v == null || v.isEmpty ? 'ID required' : null,
                  ),
                ],
              ),
            ),

            // ── Step 2: Business Info ──────────────────────────
            Step(
              title: const Text('Business Info'),
              subtitle: const Text('Business & collateral details'),
              isActive: _currentStep >= 1,
              state: _currentStep > 1
                  ? StepState.complete
                  : StepState.indexed,
              content: Column(
                children: [
                  AppTextField(
                    label:      'Business Name',
                    hint:       'e.g. Jane Groceries',
                    controller: _businessCtrl,
                    prefixIcon: Iconsax.shop,
                    validator:  (v) =>
                        v == null || v.isEmpty ? 'Business name required' : null,
                  ),
                  const SizedBox(height: 12),
                  AppTextField(
                    label:      'Business Permit Number',
                    hint:       'County govt permit',
                    controller: _permitCtrl,
                    prefixIcon: Iconsax.document,
                  ),
                  const SizedBox(height: 12),
                  AppTextField(
                    label:      'Business Location',
                    hint:       'e.g. Mathare North',
                    controller: _locationCtrl,
                    prefixIcon: Iconsax.location,
                  ),
                  const SizedBox(height: 12),
                  AppTextField(
                    label:        'Estimated Business Capital (KES)',
                    hint:         'e.g. 50000',
                    controller:   _capitalCtrl,
                    keyboardType: TextInputType.number,
                    prefixIcon:   Iconsax.wallet,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                    ],
                  ),
                  const SizedBox(height: 12),
                  AppTextField(
                    label:    'Business Description',
                    hint:     'Briefly describe the business',
                    controller: _businessDescCtrl,
                    maxLines:   3,
                  ),
                ],
              ),
            ),

            // ── Step 3: Home & Registration ────────────────────
            Step(
              title: const Text('Home & Registration'),
              subtitle: const Text('Collateral & fee'),
              isActive: _currentStep >= 2,
              state: StepState.indexed,
              content: Column(
                children: [
                  AppTextField(
                    label:     'Home Address',
                    hint:      'e.g. Plot 12, Mathare North',
                    controller: _homeCtrl,
                    prefixIcon: Iconsax.home,
                    maxLines:   2,
                  ),
                  const SizedBox(height: 12),
                  AppTextField(
                    label:     'Collateral Description',
                    hint:      'e.g. Business stock, household TV',
                    controller: _collateralCtrl,
                    prefixIcon: Iconsax.security_safe,
                    maxLines:   3,
                  ),
                  const SizedBox(height: 16),

                  // Registration fee toggle
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: _regFeePaid
                          ? AppColors.accentGreen.withOpacity(0.08)
                          : AppColors.surfaceVariant,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: _regFeePaid
                            ? AppColors.accentGreen.withOpacity(0.3)
                            : AppColors.border,
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Iconsax.money_recive,
                          color: _regFeePaid
                              ? AppColors.accentGreen
                              : AppColors.textTertiary,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Registration Fee (KES 500)',
                                style: Theme.of(context)
                                    .textTheme
                                    .titleMedium,
                              ),
                              Text(
                                'Confirm that the member has paid',
                                style: Theme.of(context)
                                    .textTheme
                                    .bodySmall,
                              ),
                            ],
                          ),
                        ),
                        Switch(
                          value:     _regFeePaid,
                          onChanged: (v) =>
                              setState(() => _regFeePaid = v),
                          activeColor: AppColors.accentGreen,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withOpacity(0.06),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Iconsax.info_circle,
                          size: 16,
                          color: AppColors.primary,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'The member will also need to save a minimum of '
                            'KES 100 at the first meeting to be marked as present.',
                            style: Theme.of(context)
                                .textTheme
                                .bodySmall
                                ?.copyWith(color: AppColors.primary),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}