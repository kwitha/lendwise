import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:iconsax/iconsax.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/enums/user_role.dart';
import '../../../shared/widgets/loading_widget.dart';
import '../../../shared/widgets/empty_widget.dart';
import '../../../features/auth/providers/auth_provider.dart';
import '../providers/groups_provider.dart';
import '../widgets/group_card.dart';

class GroupsListScreen extends ConsumerStatefulWidget {
  const GroupsListScreen({super.key});

  @override
  ConsumerState<GroupsListScreen> createState() => _GroupsListScreenState();
}

class _GroupsListScreenState extends ConsumerState<GroupsListScreen> {
  String _search    = '';
  String _filter    = 'all'; // all, active, training, suspended

  @override
  Widget build(BuildContext context) {
    final user   = ref.watch(currentUserProvider);
    final groups = ref.watch(groupsProvider);
    final canCreate = user?.role == UserRole.admin ||
        user?.role == UserRole.loanOfficer;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Groups'),
        actions: [
          if (canCreate)
            IconButton(
              icon: const Icon(Iconsax.add_circle),
              onPressed: () => context.push('/groups/create'),
            ),
        ],
      ),
      body: Column(
        children: [

          // ── Search & Filter ─────────────────────────────────
          Container(
            color: AppColors.surface,
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: Column(
              children: [
                // Search bar
                TextField(
                  decoration: InputDecoration(
                    hintText: 'Search groups...',
                    prefixIcon: const Icon(
                      Iconsax.search_normal,
                      size: 18,
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 10,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: AppColors.border),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: AppColors.border),
                    ),
                    filled: true,
                    fillColor: AppColors.surfaceVariant,
                  ),
                  onChanged: (v) => setState(() => _search = v),
                ),
                const SizedBox(height: 10),

                // Filter chips
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _FilterChip(
                        label: 'All',
                        selected: _filter == 'all',
                        onTap: () => setState(() => _filter = 'all'),
                      ),
                      _FilterChip(
                        label: 'Active',
                        selected: _filter == 'active',
                        color: AppColors.statusActive,
                        onTap: () => setState(() => _filter = 'active'),
                      ),
                      _FilterChip(
                        label: 'Training',
                        selected: _filter == 'training',
                        color: AppColors.statusTraining,
                        onTap: () => setState(() => _filter = 'training'),
                      ),
                      _FilterChip(
                        label: 'Suspended',
                        selected: _filter == 'suspended',
                        color: AppColors.statusSuspended,
                        onTap: () => setState(() => _filter = 'suspended'),
                      ),
                      _FilterChip(
                        label: 'Has Arrears',
                        selected: _filter == 'arrears',
                        color: AppColors.accentRed,
                        onTap: () => setState(() => _filter = 'arrears'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // ── List ────────────────────────────────────────────
          Expanded(
            child: groups.when(
              loading: () => const Padding(
                padding: EdgeInsets.all(20),
                child: ShimmerList(count: 5, itemHeight: 130),
              ),
              error: (e, _) => EmptyWidget(
                title: 'Failed to load groups',
                subtitle: e.toString(),
                icon: Iconsax.warning_2,
                action: ElevatedButton(
                  onPressed: () => ref.refresh(groupsProvider),
                  child: const Text('Retry'),
                ),
              ),
              data: (groups) {
                // Apply search and filter
                var filtered = groups.where((g) {
                  final matchSearch = _search.isEmpty ||
                      g.name.toLowerCase().contains(_search.toLowerCase());

                  final matchFilter = _filter == 'all'
                      ? true
                      : _filter == 'arrears'
                          ? g.hasArrears
                          : g.status == _filter;

                  return matchSearch && matchFilter;
                }).toList();

                if (filtered.isEmpty) {
                  return EmptyWidget(
                    title: 'No groups found',
                    subtitle: _search.isNotEmpty
                        ? 'Try a different search term'
                        : 'No groups match the selected filter',
                    icon: Iconsax.people,
                    action: canCreate
                        ? ElevatedButton.icon(
                            icon: const Icon(Icons.add),
                            label: const Text('Create Group'),
                            onPressed: () => context.push('/groups/create'),
                          )
                        : null,
                  );
                }

                return RefreshIndicator(
                  color: AppColors.primary,
                  onRefresh: () => ref.refresh(groupsProvider.future),
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: filtered.length,
                    itemBuilder: (_, i) => GroupCard(
                      group: filtered[i],
                      onTap: () => context.push(
                        '/groups/${filtered[i].id}',
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final bool selected;
  final Color? color;
  final VoidCallback onTap;

  const _FilterChip({
    required this.label,
    required this.selected,
    this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final activeColor = color ?? AppColors.primary;

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        margin: const EdgeInsets.only(right: 8),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          color: selected
              ? activeColor.withOpacity(0.12)
              : AppColors.surfaceVariant,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? activeColor : AppColors.border,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? activeColor : AppColors.textSecondary,
            fontSize: 12,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
          ),
        ),
      ),
    );
  }
}