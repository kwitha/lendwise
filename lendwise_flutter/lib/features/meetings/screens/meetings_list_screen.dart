import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:iconsax/iconsax.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/enums/user_role.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../shared/widgets/loading_widget.dart';
import '../../../shared/widgets/empty_widget.dart';
import '../../../features/auth/providers/auth_provider.dart';
import '../providers/meetings_provider.dart';
import '../widgets/meeting_card.dart';

class MeetingsListScreen extends ConsumerStatefulWidget {
  final int groupId;

  const MeetingsListScreen({super.key, required this.groupId});

  @override
  ConsumerState<MeetingsListScreen> createState() =>
      _MeetingsListScreenState();
}

class _MeetingsListScreenState extends ConsumerState<MeetingsListScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final user     = ref.watch(currentUserProvider);
    final meetings = ref.watch(meetingsProvider(widget.groupId));
    final canOpen  = user?.role == UserRole.admin ||
        user?.role == UserRole.loanOfficer;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Meetings'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => context.pop(),
        ),
        actions: [
          if (canOpen)
            IconButton(
              icon: const Icon(Iconsax.add_circle, color: Colors.white),
              onPressed: () => context.push(
                '/groups/${widget.groupId}/meetings/open',
              ),
            ),
        ],
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.white,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white60,
          labelStyle: const TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 13,
          ),
          tabs: const [
            Tab(text: 'All'),
            Tab(text: 'Completed'),
            Tab(text: 'Upcoming'),
          ],
        ),
      ),
      body: meetings.when(
        loading: () => const Padding(
          padding: EdgeInsets.all(20),
          child: ShimmerList(count: 6, itemHeight: 110),
        ),
        error: (e, _) => EmptyWidget(
          title:    'Failed to load meetings',
          subtitle: e.toString(),
          icon:     Iconsax.warning_2,
          action: ElevatedButton(
            onPressed: () =>
                ref.refresh(meetingsProvider(widget.groupId)),
            child: const Text('Retry'),
          ),
        ),
        data: (meetings) {
          final inProgress = meetings
              .where((m) => m.isInProgress)
              .toList();
          final completed  = meetings
              .where((m) => m.isCompleted)
              .toList();
          final upcoming   = meetings
              .where((m) => m.isScheduled)
              .toList();

          return Column(
            children: [
              // ── In Progress Banner ───────────────────────────
              if (inProgress.isNotEmpty)
                GestureDetector(
                  onTap: () => context.push(
                    '/groups/${widget.groupId}/meetings/${inProgress.first.id}',
                  ),
                  child: Container(
                    margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [
                          Color(0xFF06B6D4),
                          Color(0xFF1A56DB),
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Iconsax.timer_1,
                          color: Colors.white,
                          size: 22,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Meeting in Progress',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 14,
                                ),
                              ),
                              Text(
                                'Meeting #${inProgress.first.meetingNumber} '
                                '— ${DateFormatter.format(inProgress.first.meetingDate)}',
                                style: const TextStyle(
                                  color: Colors.white70,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Icon(
                          Iconsax.arrow_right_3,
                          color: Colors.white,
                          size: 18,
                        ),
                      ],
                    ),
                  ),
                ),

              // ── Tabs ─────────────────────────────────────────
              Expanded(
                child: TabBarView(
                  controller: _tabController,
                  children: [
                    _MeetingsList(
                      meetings: [...inProgress, ...completed, ...upcoming],
                      groupId:  widget.groupId,
                      emptyMsg: 'No meetings yet',
                    ),
                    _MeetingsList(
                      meetings: completed,
                      groupId:  widget.groupId,
                      emptyMsg: 'No completed meetings',
                    ),
                    _MeetingsList(
                      meetings: upcoming,
                      groupId:  widget.groupId,
                      emptyMsg: 'No upcoming meetings',
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _MeetingsList extends ConsumerWidget {
  final List<MeetingModel> meetings;
  final int groupId;
  final String emptyMsg;

  const _MeetingsList({
    required this.meetings,
    required this.groupId,
    required this.emptyMsg,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (meetings.isEmpty) {
      return EmptyWidget(
        title: emptyMsg,
        icon:  Iconsax.calendar,
      );
    }

    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: () => ref.refresh(meetingsProvider(groupId).future),
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: meetings.length,
        itemBuilder: (_, i) => MeetingCard(
          meeting: meetings[i],
          onTap:   () => context.push(
            '/groups/$groupId/meetings/${meetings[i].id}',
          ),
        ),
      ),
    );
  }
}