import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:iconsax/iconsax.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/enums/user_role.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../shared/widgets/loading_widget.dart';
import '../../../shared/widgets/empty_widget.dart';
import '../../../features/auth/providers/auth_provider.dart';
import '../providers/arrears_provider.dart';
import '../widgets/arrear_card.dart';

class ArrearsListScreen extends ConsumerStatefulWidget {
  final int groupId;

  const ArrearsListScreen({super.key, required this.groupId});

  @override
  ConsumerState<ArrearsListScreen> createState() =>
      _ArrearsListScreenState();
}

class _ArrearsListScreenState extends ConsumerState<ArrearsListScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final user    = ref.watch(currentUserProvider);
    final arrears = ref.watch(groupArrearsProvider(widget.groupId));

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Arrears'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => context.pop(),
        ),
        bottom: TabBar(
          controller:           _tabController,
          indicatorColor:       Colors.white,
          labelColor:           Colors.white,
          unselectedLabelColor: Colors.white60,
          labelStyle: const TextStyle(
            fontWeight: FontWeight.w600,
            fontSize:   13,
          ),
          tabs: const [
            Tab(text: 'Open'),
            Tab(text: 'Cleared'),
          ],
        ),
      ),
      body: arrears.when(
        loading: () => const Padding(
          padding: EdgeInsets.all(20),
          child:   ShimmerList(count: 5, itemHeight: 150),
        ),
        error: (e, _) => EmptyWidget(
          title:    'Failed to load arrears',
          subtitle: e.toString(),
          icon:     Iconsax.warning_2,
          action: ElevatedButton(
            onPressed: () =>
                ref.refresh(groupArrearsProvider(widget.groupId)),
            child: const Text('Retry'),
          ),
        ),
        data: (data) => Column(
          children: [

            // ── Summary Banner ─────────────────────────────────
            _SummaryBanner(data: data),

            // ── Tab Views ──────────────────────────────────────
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [

                  // Open Arrears
                  _ArrearsList(
                    arrears:  data.arrears
                        .where((a) => a.isOpen)
                        .toList(),
                    groupId:  widget.groupId,
                    emptyMsg: 'No open arrears',
                    emptySubtitle:
                        'This group has no outstanding arrears',
                  ),

                  // Cleared Arrears
                  _ArrearsList(
                    arrears:  data.arrears
                        .where((a) => a.isCleared)
                        .toList(),
                    groupId:  widget.groupId,
                    emptyMsg: 'No cleared arrears',
                    emptySubtitle:
                        'No arrears have been cleared yet',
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

// ── Summary Banner ────────────────────────────────────────────────
class _SummaryBanner extends StatelessWidget {
  final GroupArrearsData data;

  const _SummaryBanner({required this.data});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: data.groupSuspended
              ? [
                  AppColors.accentRed,
                  AppColors.accentRed.withOpacity(0.75),
                ]
              : [
                  AppColors.accentGreen,
                  AppColors.accentGreen.withOpacity(0.75),
                ],
          begin: Alignment.topLeft,
          end:   Alignment.bottomRight,
        ),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(
                    data.groupSuspended
                        ? Iconsax.lock
                        : Iconsax.unlock,
                    color: Colors.white,
                    size:  18,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    data.groupSuspended
                        ? 'Group Suspended'
                        : 'Group Active',
                    style: const TextStyle(
                      color:      Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize:   14,
                    ),
                  ),
                ],
              ),
              Text(
                data.groupSuspended
                    ? 'Disbursements blocked'
                    : 'Disbursements allowed',
                style: const TextStyle(
                  color:    Colors.white70,
                  fontSize: 12,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _BannerStat(
                label: 'Open',
                value: '${data.openCount}',
                color: data.openCount > 0
                    ? Colors.redAccent.shade100
                    : Colors.white,
              ),
              _BannerStat(
                label: 'Outstanding',
                value: CurrencyFormatter.formatShort(
                    data.totalOpenAmount),
                color: data.totalOpenAmount > 0
                    ? Colors.redAccent.shade100
                    : Colors.white,
              ),
              _BannerStat(
                label: 'Cleared',
                value: '${data.clearedCount}',
                color: Colors.white,
              ),
              _BannerStat(
                label: 'Total Cleared',
                value: CurrencyFormatter.formatShort(
                    data.totalClearedAmount),
                color: Colors.white,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _BannerStat extends StatelessWidget {
  final String label;
  final String value;
  final Color  color;

  const _BannerStat({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(
            color:      color,
            fontWeight: FontWeight.w800,
            fontSize:   16,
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

// ── Arrears List ──────────────────────────────────────────────────
class _ArrearsList extends ConsumerWidget {
  final List<ArrearModel> arrears;
  final int    groupId;
  final String emptyMsg;
  final String emptySubtitle;

  const _ArrearsList({
    required this.arrears,
    required this.groupId,
    required this.emptyMsg,
    required this.emptySubtitle,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (arrears.isEmpty) {
      return EmptyWidget(
        title:    emptyMsg,
        subtitle: emptySubtitle,
        icon: arrears.isEmpty
            ? Iconsax.tick_circle
            : Iconsax.warning_2,
      );
    }

    return RefreshIndicator(
      color:     AppColors.primary,
      onRefresh: () =>
          ref.refresh(groupArrearsProvider(groupId).future),
      child: ListView.builder(
        padding:     const EdgeInsets.all(16),
        itemCount:   arrears.length,
        itemBuilder: (_, i) => ArrearCard(
          arrear: arrears[i],
          onTap:  () => context.push(
            '/groups/$groupId/arrears/${arrears[i].id}',
          ),
        ),
      ),
    );
  }
}