import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:iconsax/iconsax.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/enums/user_role.dart';
import '../../../shared/widgets/loading_widget.dart';
import '../../../shared/widgets/empty_widget.dart';
import '../../../features/auth/providers/auth_provider.dart';
import '../providers/members_provider.dart';
import '../widgets/member_card.dart';

class MembersListScreen extends ConsumerStatefulWidget {
  final int groupId;

  const MembersListScreen({super.key, required this.groupId});

  @override
  ConsumerState<MembersListScreen> createState() =>
      _MembersListScreenState();
}

class _MembersListScreenState extends ConsumerState<MembersListScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  String _search = '';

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
    final user      = ref.watch(currentUserProvider);
    final members   = ref.watch(membersProvider(widget.groupId));
    final canManage = user?.role == UserRole.admin ||
        user?.role == UserRole.loanOfficer;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Members'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => context.pop(),
        ),
        actions: [
          if (canManage)
            IconButton(
              icon: const Icon(Iconsax.add_circle, color: Colors.white),
              onPressed: () =>
                  context.push('/groups/${widget.groupId}/members/register'),
            ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(90),
          child: Column(
            children: [
              // Search
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: TextField(
                  decoration: InputDecoration(
                    hintText: 'Search members...',
                    prefixIcon: const Icon(
                      Iconsax.search_normal,
                      size: 18,
                      color: Colors.white70,
                    ),
                    hintStyle: const TextStyle(color: Colors.white60),
                    filled: true,
                    fillColor: Colors.white.withOpacity(0.15),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 10,
                    ),
                  ),
                  style: const TextStyle(color: Colors.white),
                  onChanged: (v) => setState(() => _search = v),
                ),
              ),

              // Tabs
              TabBar(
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
                  Tab(text: 'Active'),
                  Tab(text: 'Leaders'),
                ],
              ),
            ],
          ),
        ),
      ),
      body: members.when(
        loading: () => const Padding(
          padding: EdgeInsets.all(20),
          child: ShimmerList(count: 6, itemHeight: 120),
        ),
        error: (e, _) => EmptyWidget(
          title: 'Failed to load members',
          subtitle: e.toString(),
          icon: Iconsax.warning_2,
          action: ElevatedButton(
            onPressed: () =>
                ref.refresh(membersProvider(widget.groupId)),
            child: const Text('Retry'),
          ),
        ),
        data: (members) {
          return TabBarView(
            controller: _tabController,
            children: [
              // All members
              _MembersList(
                members: _applySearch(members),
                groupId: widget.groupId,
                canManage: canManage,
                emptyMessage: 'No members found',
              ),
              // Active only
              _MembersList(
                members: _applySearch(
                  members.where((m) => m.isActive).toList(),
                ),
                groupId: widget.groupId,
                canManage: canManage,
                emptyMessage: 'No active members',
              ),
              // Leaders only
              _MembersList(
                members: _applySearch(
                  members.where((m) => m.isLeader).toList(),
                ),
                groupId: widget.groupId,
                canManage: canManage,
                emptyMessage: 'No leaders assigned yet',
              ),
            ],
          );
        },
      ),
    );
  }

  List<MemberModel> _applySearch(List<MemberModel> list) {
    if (_search.isEmpty) return list;
    return list.where((m) =>
      m.name.toLowerCase().contains(_search.toLowerCase()) ||
      (m.businessName?.toLowerCase().contains(_search.toLowerCase()) ?? false),
    ).toList();
  }
}

class _MembersList extends ConsumerWidget {
  final List<MemberModel> members;
  final int groupId;
  final bool canManage;
  final String emptyMessage;

  const _MembersList({
    required this.members,
    required this.groupId,
    required this.canManage,
    required this.emptyMessage,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (members.isEmpty) {
      return EmptyWidget(
        title: emptyMessage,
        icon: Iconsax.user,
        action: canManage
            ? ElevatedButton.icon(
                icon: const Icon(Icons.add),
                label: const Text('Register Member'),
                onPressed: () =>
                    context.push('/groups/$groupId/members/register'),
              )
            : null,
      );
    }

    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: () => ref.refresh(membersProvider(groupId).future),
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: members.length,
        itemBuilder: (_, i) => MemberCard(
          member: members[i],
          onTap: () => context.push(
            '/groups/$groupId/members/${members[i].id}',
          ),
        ),
      ),
    );
  }
}