import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:iconsax/iconsax.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/utils/currency_formatter.dart';
import '../providers/meetings_provider.dart';

class SavingsTile extends StatefulWidget {
  final SavingModel saving;
  final bool canRecord;
  final void Function(double amount) onRecord;
  final VoidCallback onMarkAbsent;
  final bool isLoading;

  const SavingsTile({
    super.key,
    required this.saving,
    required this.canRecord,
    required this.onRecord,
    required this.onMarkAbsent,
    this.isLoading = false,
  });

  @override
  State<SavingsTile> createState() => _SavingsTileState();
}

class _SavingsTileState extends State<SavingsTile> {
  final _ctrl = TextEditingController();
  bool  _showInput = false;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final saving   = widget.saving;
    final isPresent= saving.isPresent;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isPresent
            ? AppColors.accentGreen.withOpacity(0.05)
            : AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isPresent
              ? AppColors.accentGreen.withOpacity(0.3)
              : AppColors.border,
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              // ── Avatar ─────────────────────────────────────
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: isPresent
                      ? AppColors.accentGreen.withOpacity(0.15)
                      : AppColors.surfaceVariant,
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Text(
                    saving.memberName.substring(0, 1).toUpperCase(),
                    style: TextStyle(
                      color: isPresent
                          ? AppColors.accentGreen
                          : AppColors.textTertiary,
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),

              // ── Info ───────────────────────────────────────
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      saving.memberName,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    Text(
                      isPresent
                          ? 'Saved ${CurrencyFormatter.format(saving.amount)}'
                          : 'Not yet saved',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: isPresent
                            ? AppColors.accentGreen
                            : AppColors.textTertiary,
                      ),
                    ),
                  ],
                ),
              ),

              // ── Action ─────────────────────────────────────
              if (widget.isLoading)
                const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppColors.primary,
                  ),
                )
              else if (isPresent)
                Icon(
                  Iconsax.tick_circle5,
                  color: AppColors.accentGreen,
                  size: 22,
                )
              else if (widget.canRecord)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Mark absent
                    GestureDetector(
                      onTap: () => _showAbsentConfirm(context),
                      child: Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: AppColors.accentRed.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Icon(
                          Iconsax.close_circle,
                          size: 16,
                          color: AppColors.accentRed,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    // Record saving
                    GestureDetector(
                      onTap: () =>
                          setState(() => _showInput = !_showInput),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Text(
                          'Record',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
            ],
          ),

          // ── Input Row ─────────────────────────────────────
          if (_showInput && widget.canRecord && !isPresent) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller:   _ctrl,
                    keyboardType: TextInputType.number,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                    ],
                    autofocus: true,
                    decoration: InputDecoration(
                      hintText:    'Min KES 100',
                      prefixText:  'KES ',
                      filled:      true,
                      fillColor:   AppColors.surfaceVariant,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 10,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: const BorderSide(
                          color: AppColors.border,
                        ),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: const BorderSide(
                          color: AppColors.border,
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: const BorderSide(
                          color: AppColors.primary, width: 2,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                GestureDetector(
                  onTap: () {
                    final amount = double.tryParse(_ctrl.text);
                    if (amount != null && amount >= 100) {
                      widget.onRecord(amount);
                      setState(() => _showInput = false);
                      _ctrl.clear();
                    } else {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Minimum saving is KES 100'),
                          backgroundColor: AppColors.accentRed,
                        ),
                      );
                    }
                  },
                  child: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.accentGreen,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Iconsax.tick_circle,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                GestureDetector(
                  onTap: () => setState(() {
                    _showInput = false;
                    _ctrl.clear();
                  }),
                  child: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.border,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      Iconsax.close_circle,
                      color: AppColors.textSecondary,
                      size: 20,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  void _showAbsentConfirm(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        title: const Text('Mark as Absent?'),
        content: Text(
          'Marking ${widget.saving.memberName} as absent will block '
          'loan disbursement for the entire group today.',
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
            onPressed: () {
              Navigator.pop(context);
              widget.onMarkAbsent();
            },
            child: const Text('Mark Absent'),
          ),
        ],
      ),
    );
  }
}