import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:iconsax/iconsax.dart';
import 'package:toastification/toastification.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/enums/user_role.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../shared/widgets/loading_widget.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/empty_widget.dart';
import '../../../features/auth/providers/auth_provider.dart';
import '../providers/arrears_provider.dart';

class ArrearDetailScreen extends ConsumerWidget {
  final int groupId;
  final int arrearId;

  const ArrearDetailScreen({
    super.key,
    required this.groupId,
    required this.arrearId,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detail = ref.watch(arrearDetailProvider(
      (groupId: groupId, arrearId: arrearId),
    ));

    return Scaffold(
      backgroundColor: AppColors.background,
      body: detail.when(
        loading: () => const Scaffold(
          body: Center(child: LoadingWidget()),
        ),
        error: (e, _) => Scaffold(
          appBar: AppBar(title: const Text('Arrear')),
          body: EmptyWidget(
            title:    'Failed to load arrear',
            subtitle: e.toString(),
            icon:     Iconsax.warning_2,
          ),
        ),
        data: (arrear) => _ArrearDetailContent(
          arrear:   arrear,
          groupId:  groupId,
          arrearId: arrearId,
          ref:      ref,
        ),
      ),
    );
  }
}

class _ArrearDetailContent extends StatelessWidget {
  final ArrearModel arrear;
  final int         groupId;
  final int         arrearId;
  final WidgetRef   ref;

  const _ArrearDetailContent({
    required this.arrear,
    required this.groupId,
    required this.arrearId,
    required this.ref,
  });

  bool get canManage {
    final role = ref.read(currentUserProvider)?.role;
    return role == UserRole.admin ||
        role == UserRole.loanOfficer ||
        role == UserRole.treasurer;
  }

  bool get canClear {
    final role = ref.read(currentUserProvider)?.role;
    return role == UserRole.admin || role == UserRole.loanOfficer;
  }

  @override
  Widget build(BuildContext context) {
    final isOpen = arrear.isOpen;

    return CustomScrollView(
      slivers: [

        // ── App Bar ─────────────────────────────────────────────
        SliverAppBar(
          pinned: true,
          expandedHeight: 180,
          backgroundColor: isOpen
              ? AppColors.accentRed
              : AppColors.accentGreen,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back, color: Colors.white),
            onPressed: () => context.pop(),
          ),
          title: const Text(
            'Arrear Detail',
            style: TextStyle(
              color:      Colors.white,
              fontWeight: FontWeight.w700,
            ),
          ),
          flexibleSpace: FlexibleSpaceBar(
            background: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: isOpen
                      ? [AppColors.accentRed,
                         AppColors.accentRed.withOpacity(0.7)]
                      : [AppColors.accentGreen,
                         AppColors.accentGreen.withOpacity(0.7)],
                  begin: Alignment.topLeft,
                  end:   Alignment.bottomRight,
                ),
              ),
              padding: const EdgeInsets.fromLTRB(20, 80, 20, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Text(
                    arrear.memberName,
                    style: const TextStyle(
                      color:      Colors.white,
                      fontSize:   22,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${arrear.applicationNumber} • Circle ${arrear.circle}',
                    style: const TextStyle(
                      color:    Colors.white70,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),

        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [

                // ── Amount Card ──────────────────────────────────
                _AmountCard(arrear: arrear),
                const SizedBox(height: 20),

                // ── Recovery Progress ────────────────────────────
                if (isOpen) ...[
                  _RecoveryProgress(arrear: arrear),
                  const SizedBox(height: 20),
                ],

                // ── Arrear Info ──────────────────────────────────
                _InfoSection(
                  title: 'Arrear Information',
                  rows: [
                    _Row(
                      label: 'Meeting Date',
                      value: DateFormatter.format(arrear.meetingDate),
                    ),
                    _Row(
                      label: 'Meeting No.',
                      value: '#${arrear.meetingNumber}',
                    ),
                    _Row(
                      label: 'Week Number',
                      value: 'Week ${arrear.weekNumber}',
                    ),
                    _Row(
                      label: 'Due Date',
                      value: DateFormatter.format(arrear.dueDate),
                    ),
                    _Row(
                      label: 'Amount Due',
                      value: CurrencyFormatter.format(arrear.amountDue),
                    ),
                    _Row(
                      label: 'Status',
                      value: isOpen ? 'Open' : 'Cleared',
                      valueColor: isOpen
                          ? AppColors.accentRed
                          : AppColors.accentGreen,
                    ),
                    _Row(
                      label: 'Recovery',
                      value: arrear.recoveryMethodLabel,
                    ),
                    if (arrear.clearedAt != null)
                      _Row(
                        label:      'Cleared At',
                        value:      DateFormatter.format(arrear.clearedAt),
                        valueColor: AppColors.accentGreen,
                      ),
                    if (arrear.notes != null)
                      _Row(
                        label: 'Notes',
                        value: arrear.notes!,
                      ),
                  ],
                ),
                const SizedBox(height: 20),

                // ── Actions ──────────────────────────────────────
                if (isOpen && canManage) ...[
                  _ActionsSection(
                    arrear:   arrear,
                    groupId:  groupId,
                    arrearId: arrearId,
                    canClear: canClear,
                    ref:      ref,
                  ),
                  const SizedBox(height: 20),
                ],

                // ── Cleared Banner ───────────────────────────────
                if (!isOpen) ...[
                  _ClearedBanner(arrear: arrear),
                  const SizedBox(height: 20),
                ],

                const SizedBox(height: 12),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

// ── Supporting Widgets ────────────────────────────────────────────

class _AmountCard extends StatelessWidget {
  final ArrearModel arrear;

  const _AmountCard({required this.arrear});

  @override
  Widget build(BuildContext context) {
    final isOpen   = arrear.isOpen;
    final progress = arrear.arrearAmount > 0
        ? (arrear.amountRecovered / arrear.arrearAmount).clamp(0.0, 1.0)
        : 0.0;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isOpen
              ? [const Color(0xFFEF4444), const Color(0xFFDC2626)]
              : [const Color(0xFF10B981), const Color(0xFF059669)],
          begin: Alignment.topLeft,
          end:   Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: isOpen
                ? AppColors.accentRed.withOpacity(0.3)
                : AppColors.accentGreen.withOpacity(0.3),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                isOpen ? 'Outstanding Arrear' : 'Arrear Cleared',
                style: const TextStyle(
                  color:    Colors.white70,
                  fontSize: 13,
                ),
              ),
              Icon(
                isOpen ? Iconsax.warning_2 : Iconsax.tick_circle5,
                color: Colors.white,
                size:  20,
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            isOpen
                ? CurrencyFormatter.format(arrear.outstanding)
                : CurrencyFormatter.format(arrear.arrearAmount),
            style: const TextStyle(
              color:      Colors.white,
              fontSize:   28,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _CardStat(
                label: 'Total Arrear',
                value: CurrencyFormatter.format(arrear.arrearAmount),
              ),
              _CardStat(
                label: 'Recovered',
                value: CurrencyFormatter.format(arrear.amountRecovered),
                align: TextAlign.center,
              ),
              _CardStat(
                label: 'Loan Amount',
                value: CurrencyFormatter.format(arrear.loanAmount),
                align: TextAlign.end,
              ),
            ],
          ),
          if (isOpen && arrear.amountRecovered > 0) ...[
            const SizedBox(height: 14),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value:           progress,
                backgroundColor: Colors.white.withOpacity(0.2),
                valueColor: const AlwaysStoppedAnimation(Colors.white),
                minHeight:  6,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '${(progress * 100).toInt()}% recovered',
              style: const TextStyle(
                color:    Colors.white70,
                fontSize: 11,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _CardStat extends StatelessWidget {
  final String    label;
  final String    value;
  final TextAlign align;

  const _CardStat({
    required this.label,
    required this.value,
    this.align = TextAlign.start,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: align == TextAlign.end
          ? CrossAxisAlignment.end
          : align == TextAlign.center
              ? CrossAxisAlignment.center
              : CrossAxisAlignment.start,
      children: [
        Text(
          value,
          style: const TextStyle(
            color:      Colors.white,
            fontSize:   13,
            fontWeight: FontWeight.w700,
          ),
        ),
        Text(
          label,
          style: const TextStyle(
            color:    Colors.white60,
            fontSize: 10,
          ),
        ),
      ],
    );
  }
}

class _RecoveryProgress extends StatelessWidget {
  final ArrearModel arrear;

  const _RecoveryProgress({required this.arrear});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color:        AppColors.accentRed.withOpacity(0.06),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.accentRed.withOpacity(0.2),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Iconsax.warning_2,
                color: AppColors.accentRed,
                size:  18,
              ),
              const SizedBox(width: 8),
              Text(
                'This arrear is blocking group disbursements',
                style: Theme.of(context).textTheme.titleMedium
                    ?.copyWith(
                  color:    AppColors.accentRed,
                  fontSize: 13,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            'All group arrears must be cleared before '
            'new loans can be disbursed.',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: AppColors.accentRed.withOpacity(0.8),
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoSection extends StatelessWidget {
  final String      title;
  final List<_Row>  rows;

  const _InfoSection({
    required this.title,
    required this.rows,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color:        AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border:       Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                title,
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
          ),
          const Divider(height: 1),
          ...rows.asMap().entries.map((entry) => Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14, vertical: 10,
                ),
                child: Row(
                  children: [
                    SizedBox(
                      width: 110,
                      child: Text(
                        entry.value.label,
                        style: Theme.of(context)
                            .textTheme
                            .bodySmall
                            ?.copyWith(color: AppColors.textTertiary),
                      ),
                    ),
                    Expanded(
                      child: Text(
                        entry.value.value,
                        style: Theme.of(context)
                            .textTheme
                            .bodyMedium
                            ?.copyWith(
                          fontWeight: FontWeight.w500,
                          color: entry.value.valueColor ??
                              AppColors.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (entry.key < rows.length - 1)
                const Divider(height: 1),
            ],
          )),
        ],
      ),
    );
  }
}

class _Row {
  final String label;
  final String value;
  final Color? valueColor;

  const _Row({
    required this.label,
    required this.value,
    this.valueColor,
  });
}

class _ActionsSection extends StatelessWidget {
  final ArrearModel arrear;
  final int         groupId;
  final int         arrearId;
  final bool        canClear;
  final WidgetRef   ref;

  const _ActionsSection({
    required this.arrear,
    required this.groupId,
    required this.arrearId,
    required this.canClear,
    required this.ref,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Recovery Actions',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 12),

        // Update Recovery
        _UpdateRecoveryCard(
          arrear:   arrear,
          groupId:  groupId,
          arrearId: arrearId,
          ref:      ref,
        ),
        const SizedBox(height: 12),

        // Manual Clear (admin + officer only)
        if (canClear) ...[
          _ClearArrearCard(
            arrear:   arrear,
            groupId:  groupId,
            arrearId: arrearId,
            ref:      ref,
          ),
        ],
      ],
    );
  }
}

class _UpdateRecoveryCard extends StatefulWidget {
  final ArrearModel arrear;
  final int         groupId;
  final int         arrearId;
  final WidgetRef   ref;

  const _UpdateRecoveryCard({
    required this.arrear,
    required this.groupId,
    required this.arrearId,
    required this.ref,
  });

  @override
  State<_UpdateRecoveryCard> createState() =>
      _UpdateRecoveryCardState();
}

class _UpdateRecoveryCardState extends State<_UpdateRecoveryCard> {
  String  _method = 'group_cover';
  double? _amount;
  final   _notesCtrl   = TextEditingController();
  final   _amountCtrl  = TextEditingController();

  final _methods = [
    ('group_cover', 'Group Cover'),
    ('collateral',  'Collateral'),
    ('self',        'Self Payment'),
  ];

  @override
  void dispose() {
    _notesCtrl.dispose();
    _amountCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.ref.watch(arrearActionsProvider);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color:        AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border:       Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Iconsax.recovery_convert,
                color: AppColors.primary,
                size:  18,
              ),
              const SizedBox(width: 8),
              Text(
                'Update Recovery',
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Recovery Method
          Text(
            'Recovery Method',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: AppColors.textTertiary,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing:    8,
            runSpacing: 8,
            children: _methods.map((m) {
              final selected = _method == m.$1;
              return GestureDetector(
                onTap: () => setState(() => _method = m.$1),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12, vertical: 7,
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
                    m.$2,
                    style: TextStyle(
                      color: selected
                          ? Colors.white
                          : AppColors.textSecondary,
                      fontSize:   12,
                      fontWeight: selected
                          ? FontWeight.w600
                          : FontWeight.w400,
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 14),

          // Amount Recovered
          TextField(
            controller:   _amountCtrl,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              labelText:  'Amount Recovered (KES)',
              hintText:   'Enter amount recovered so far',
              prefixText: 'KES ',
              filled:     true,
              fillColor:  AppColors.surfaceVariant,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: AppColors.border),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: AppColors.border),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(
                  color: AppColors.primary, width: 2,
                ),
              ),
            ),
            onChanged: (v) =>
                setState(() => _amount = double.tryParse(v)),
          ),
          const SizedBox(height: 10),

          // Notes
          TextField(
            controller: _notesCtrl,
            maxLines:   2,
            decoration: InputDecoration(
              labelText:  'Notes (Optional)',
              hintText:   'Add any notes about recovery...',
              filled:     true,
              fillColor:  AppColors.surfaceVariant,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: AppColors.border),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: AppColors.border),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(
                  color: AppColors.primary, width: 2,
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),

          AppButton(
            label:     'Update Recovery',
            icon:      Iconsax.recovery_convert,
            isLoading: state.isLoading,
            onPressed: _amount != null && _amount! > 0
                ? () async {
                    final success = await widget.ref
                        .read(arrearActionsProvider.notifier)
                        .updateRecovery(
                          groupId:        widget.groupId,
                          arrearId:       widget.arrearId,
                          recoveryMethod: _method,
                          amountRecovered: _amount!,
                          notes: _notesCtrl.text.trim().isEmpty
                              ? null
                              : _notesCtrl.text.trim(),
                        );

                    if (context.mounted) {
                      if (success) {
                        toastification.show(
                          context: context,
                          type:    ToastificationType.success,
                          title:   const Text(
                              'Recovery updated successfully'),
                          autoCloseDuration:
                              const Duration(seconds: 3),
                        );
                        widget.ref.refresh(arrearDetailProvider(
                          (groupId: widget.groupId,
                           arrearId: widget.arrearId),
                        ));
                      } else {
                        final error = widget.ref
                            .read(arrearActionsProvider)
                            .error;
                        toastification.show(
                          context: context,
                          type:    ToastificationType.error,
                          title:   Text(
                              error ?? 'Failed to update recovery'),
                          autoCloseDuration:
                              const Duration(seconds: 3),
                        );
                      }
                    }
                  }
                : null,
          ),
        ],
      ),
    );
  }
}

class _ClearArrearCard extends StatefulWidget {
  final ArrearModel arrear;
  final int         groupId;
  final int         arrearId;
  final WidgetRef   ref;

  const _ClearArrearCard({
    required this.arrear,
    required this.groupId,
    required this.arrearId,
    required this.ref,
  });

  @override
  State<_ClearArrearCard> createState() => _ClearArrearCardState();
}

class _ClearArrearCardState extends State<_ClearArrearCard> {
  String _method = 'group_cover';

  final _methods = [
    ('group_cover', 'Group Cover'),
    ('collateral',  'Collateral'),
    ('self',        'Self Payment'),
  ];

  @override
  Widget build(BuildContext context) {
    final state = widget.ref.watch(arrearActionsProvider);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.accentRed.withOpacity(0.04),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.accentRed.withOpacity(0.2),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Iconsax.close_circle,
                color: AppColors.accentRed,
                size:  18,
              ),
              const SizedBox(width: 8),
              Text(
                'Manually Clear Arrear',
                style: Theme.of(context).textTheme.titleMedium
                    ?.copyWith(color: AppColors.accentRed),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Use this when the full arrear has been settled '
            'outside the normal repayment flow.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 14),

          // Method
          Wrap(
            spacing:    8,
            runSpacing: 8,
            children: _methods.map((m) {
              final selected = _method == m.$1;
              return GestureDetector(
                onTap: () => setState(() => _method = m.$1),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10, vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: selected
                        ? AppColors.accentRed.withOpacity(0.1)
                        : AppColors.surfaceVariant,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: selected
                          ? AppColors.accentRed
                          : AppColors.border,
                    ),
                  ),
                  child: Text(
                    m.$2,
                    style: TextStyle(
                      color: selected
                          ? AppColors.accentRed
                          : AppColors.textSecondary,
                      fontSize:   11,
                      fontWeight: selected
                          ? FontWeight.w600
                          : FontWeight.w400,
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 14),

          AppButton(
            label:     'Clear Arrear — '
                '${CurrencyFormatter.format(widget.arrear.outstanding)}',
            type:      ButtonType.danger,
            icon:      Iconsax.tick_circle,
            isLoading: state.isLoading,
            onPressed: () => _showConfirmDialog(context),
          ),
        ],
      ),
    );
  }

  void _showConfirmDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        title: const Text('Clear Arrear'),
        content: Text(
          'This will mark the full arrear of '
          '${CurrencyFormatter.format(widget.arrear.outstanding)} '
          'as cleared. This action cannot be undone.\n\n'
          'Are you sure?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.accentRed,
            ),
            onPressed: () async {
              Navigator.pop(context);
              final success = await widget.ref
                  .read(arrearActionsProvider.notifier)
                  .clearArrear(
                    groupId:        widget.groupId,
                    arrearId:       widget.arrearId,
                    recoveryMethod: _method,
                  );

              if (context.mounted) {
                if (success) {
                  toastification.show(
                    context: context,
                    type:    ToastificationType.success,
                    title:   const Text(
                        'Arrear cleared successfully'),
                    autoCloseDuration: const Duration(seconds: 3),
                  );
                  widget.ref.refresh(arrearDetailProvider(
                    (groupId: widget.groupId,
                     arrearId: widget.arrearId),
                  ));
                  context.pop();
                } else {
                  final error = widget.ref
                      .read(arrearActionsProvider)
                      .error;
                  toastification.show(
                    context: context,
                    type:    ToastificationType.error,
                    title:   Text(error ?? 'Failed to clear arrear'),
                    autoCloseDuration: const Duration(seconds: 3),
                  );
                }
              }
            },
            child: const Text('Clear Arrear'),
          ),
        ],
      ),
    );
  }
}

class _ClearedBanner extends StatelessWidget {
  final ArrearModel arrear;

  const _ClearedBanner({required this.arrear});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.accentGreen.withOpacity(0.06),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.accentGreen.withOpacity(0.3),
        ),
      ),
      child: Row(
        children: [
          Icon(
            Iconsax.tick_circle5,
            color: AppColors.accentGreen,
            size:  24,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Arrear Cleared',
                  style: Theme.of(context).textTheme.titleMedium
                      ?.copyWith(color: AppColors.accentGreen),
                ),
                Text(
                  'Cleared via ${arrear.recoveryMethodLabel}'
                  '${arrear.clearedAt != null ? ' on ${DateFormatter.format(arrear.clearedAt)}' : ''}',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.accentGreen.withOpacity(0.8),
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