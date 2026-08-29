import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:iconsax/iconsax.dart';
import 'package:toastification/toastification.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../features/auth/providers/auth_provider.dart';
import '../providers/loans_provider.dart';

class ApplyLoanScreen extends ConsumerStatefulWidget {
  final int groupId;
  final int? preselectedMemberId;

  const ApplyLoanScreen({
    super.key,
    required this.groupId,
    this.preselectedMemberId,
  });

  @override
  ConsumerState<ApplyLoanScreen> createState() =>
      _ApplyLoanScreenState();
}

class _ApplyLoanScreenState extends ConsumerState<ApplyLoanScreen> {
  int    _selectedCircle    = 1;
  double? _selectedAmount;
  int?   _selectedDuration;
  LoanProduct? _selectedProduct;
  int?   _selectedMemberId;

  List<LoanProduct> get _availableProducts {
    if (_selectedCircle == 1) return circle1Products;
    if (_selectedDuration == 4) return circle2Products4wk;
    return circle2Products6wk;
  }

  @override
  void initState() {
    super.initState();
    _selectedMemberId = widget.preselectedMemberId;
    _selectedDuration = 4;
  }

  @override
  Widget build(BuildContext context) {
    final state   = ref.watch(loanActionsProvider);
    final loans   = ref.watch(loansProvider(widget.groupId));

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Apply for Loan'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => context.pop(),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [

            // ── Info Banner ───────────────────────────────────
            _InfoBanner(),
            const SizedBox(height: 24),

            // ── Member Selector ───────────────────────────────
            loans.when(
              loading: () => const SizedBox.shrink(),
              error:   (_,__) => const SizedBox.shrink(),
              data: (data) {
                final eligible = data.membersWithoutLoans;
                if (eligible.isEmpty) {
                  return Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.accentOrange.withOpacity(0.08),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Text(
                      'All eligible members already have active loans.',
                    ),
                  );
                }

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Select Member',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<int>(
                      value: _selectedMemberId,
                      decoration: InputDecoration(
                        filled:    true,
                        fillColor: AppColors.surfaceVariant,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(
                            color: AppColors.border,
                          ),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(
                            color: AppColors.border,
                          ),
                        ),
                      ),
                      hint: const Text('Select a member'),
                      items: eligible.map((m) => DropdownMenuItem(
                        value: m.memberId,
                        child: Text(
                          '${m.memberName} — '
                          '${CurrencyFormatter.format(m.totalSavings)} saved',
                        ),
                      )).toList(),
                      onChanged: (v) => setState(() => _selectedMemberId = v),
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: 20),

            // ── Circle Selector ───────────────────────────────
            Text(
              'Select Circle',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 10),
            Row(
              children: [1, 2].map((circle) {
                final selected = _selectedCircle == circle;
                return Expanded(
                  child: GestureDetector(
                    onTap: () => setState(() {
                      _selectedCircle   = circle;
                      _selectedAmount   = null;
                      _selectedProduct  = null;
                      _selectedDuration = circle == 1 ? 4 : 6;
                    }),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      margin: EdgeInsets.only(right: circle == 1 ? 8 : 0),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      decoration: BoxDecoration(
                        color: selected
                            ? AppColors.primary
                            : AppColors.surfaceVariant,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: selected
                              ? AppColors.primary
                              : AppColors.border,
                        ),
                      ),
                      child: Column(
                        children: [
                          Text(
                            'Circle $circle',
                            style: TextStyle(
                              color: selected
                                  ? Colors.white
                                  : AppColors.textSecondary,
                              fontWeight: FontWeight.w700,
                              fontSize: 15,
                            ),
                          ),
                          Text(
                            circle == 1
                                ? 'KES 2K–5K • 4wks'
                                : 'KES 6K–10K • 4/6wks',
                            style: TextStyle(
                              color: selected
                                  ? Colors.white70
                                  : AppColors.textTertiary,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 20),

            // ── Duration (Circle 2 only) ───────────────────────
            if (_selectedCircle == 2) ...[
              Text(
                'Select Duration',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 10),
              Row(
                children: [4, 6].map((weeks) {
                  final selected = _selectedDuration == weeks;
                  return Expanded(
                    child: GestureDetector(
                      onTap: () => setState(() {
                        _selectedDuration = weeks;
                        _selectedAmount  = null;
                        _selectedProduct = null;
                      }),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        margin: EdgeInsets.only(right: weeks == 4 ? 8 : 0),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        decoration: BoxDecoration(
                          color: selected
                              ? AppColors.accent.withOpacity(0.1)
                              : AppColors.surfaceVariant,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: selected
                                ? AppColors.accent
                                : AppColors.border,
                          ),
                        ),
                        child: Column(
                          children: [
                            Text(
                              '$weeks Weeks',
                              style: TextStyle(
                                color: selected
                                    ? AppColors.accent
                                    : AppColors.textSecondary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              weeks == 4 ? '20% interest' : '40% interest',
                              style: TextStyle(
                                color: selected
                                    ? AppColors.accent
                                    : AppColors.textTertiary,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 20),
            ],

            // ── Amount Selector ───────────────────────────────
            Text(
              'Select Amount',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 10),
            ...(_availableProducts.map((product) {
              final selected = _selectedAmount == product.amount;
              return GestureDetector(
                onTap: () => setState(() {
                  _selectedAmount  = product.amount;
                  _selectedProduct = product;
                }),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: selected
                        ? AppColors.primary.withOpacity(0.06)
                        : AppColors.surface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: selected
                          ? AppColors.primary
                          : AppColors.border,
                      width: selected ? 2 : 1,
                    ),
                  ),
                  child: Row(
                    children: [
                      // ── Radio ─────────────────────────────
                      Container(
                        width: 20,
                        height: 20,
                        decoration: BoxDecoration(
                          shape:       BoxShape.circle,
                          color:       selected
                              ? AppColors.primary
                              : AppColors.surfaceVariant,
                          border: Border.all(
                            color: selected
                                ? AppColors.primary
                                : AppColors.border,
                            width: 2,
                          ),
                        ),
                        child: selected
                            ? const Icon(
                                Icons.check,
                                size: 12,
                                color: Colors.white,
                              )
                            : null,
                      ),
                      const SizedBox(width: 12),
                      // ── Loan Amount ───────────────────────
                      Expanded(
                        child: Text(
                          CurrencyFormatter.format(product.amount),
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(
                            color: selected
                                ? AppColors.primary
                                : AppColors.textPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      // ── Details ───────────────────────────
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            'Total: ${CurrencyFormatter.format(product.totalRepayable)}',
                            style: TextStyle(
                              color: selected
                                  ? AppColors.primary
                                  : AppColors.textSecondary,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            '${CurrencyFormatter.format(product.weeklyInstallment)}/wk'
                            ' × ${product.durationWeeks}',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            }).toList()),

            // ── Summary ───────────────────────────────────────
            if (_selectedProduct != null) ...[
              const SizedBox(height: 20),
              _LoanSummaryCard(product: _selectedProduct!),
            ],

            const SizedBox(height: 32),

            // ── Submit ────────────────────────────────────────
            AppButton(
              label:     'Submit Loan Application',
              icon:      Iconsax.money_add,
              onPressed: _selectedProduct != null && _selectedMemberId != null
                  ? _submit
                  : null,
              isLoading: state.isLoading,
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Future<void> _submit() async {
    if (_selectedProduct == null || _selectedMemberId == null) return;

    final success = await ref.read(loanActionsProvider.notifier).applyLoan(
      groupId:       widget.groupId,
      groupMemberId: _selectedMemberId!,
      circle:        _selectedProduct!.circle,
      amount:        _selectedProduct!.amount,
      durationWeeks: _selectedProduct!.durationWeeks,
    );

    if (!mounted) return;

    if (success) {
      toastification.show(
        context: context,
        type:    ToastificationType.success,
        title:   const Text('Loan application submitted successfully'),
        autoCloseDuration: const Duration(seconds: 3),
      );
      context.pop();
    } else {
      final error = ref.read(loanActionsProvider).error;
      toastification.show(
        context: context,
        type:    ToastificationType.error,
        title:   Text(error ?? 'Application failed'),
        autoCloseDuration: const Duration(seconds: 4),
      );
    }
  }
}

class _InfoBanner extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.primary.withOpacity(0.06),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: AppColors.primary.withOpacity(0.2),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Iconsax.info_circle,
            color: AppColors.primary,
            size: 18,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Loan Requirements',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: AppColors.primary,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '• Meeting must be in progress\n'
                  '• All members must have saved today\n'
                  '• Group must have no arrears\n'
                  '• Member must meet savings qualification\n'
                  '• Admin disburses within 24hrs of meeting close',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.primary,
                    height: 1.6,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LoanSummaryCard extends StatelessWidget {
  final LoanProduct product;

  const _LoanSummaryCard({required this.product});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: AppColors.greenGradient,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Loan Summary',
            style: const TextStyle(
              color:      Colors.white70,
              fontSize:   12,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            CurrencyFormatter.format(product.amount),
            style: const TextStyle(
              color:      Colors.white,
              fontSize:   26,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _SumStat(
                label: 'Interest',
                value: '${product.interestRate.toInt()}%',
              ),
              _SumStat(
                label: 'Total Repayable',
                value: CurrencyFormatter.format(product.totalRepayable),
              ),
              _SumStat(
                label: 'Weekly',
                value: CurrencyFormatter.format(product.weeklyInstallment),
              ),
              _SumStat(
                label: 'Weeks',
                value: '${product.durationWeeks}',
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SumStat extends StatelessWidget {
  final String label;
  final String value;

  const _SumStat({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            color:      Colors.white,
            fontWeight: FontWeight.w700,
            fontSize:   13,
          ),
        ),
        Text(
          label,
          style: const TextStyle(
            color:    Colors.white70,
            fontSize: 10,
          ),
        ),
      ],
    );
  }
}