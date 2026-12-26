import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/announcement.dart';
import '../providers/announcement_provider.dart';
import '../providers/theme_provider.dart';
import '../services/filter_service.dart';
import '../utils/spacing.dart';
import '../utils/text_styles.dart';
import '../widgets/announcement_card.dart';

/// Home: lists all announcements from Firestore (through
/// AnnouncementProvider), with search by course code and filtering by type.
/// Tap a card -> Details, tap + -> Create.
///
/// The search text and selected filter are local to this screen, so they
/// stay in setState; the announcement list itself is shared app state.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _searchController = TextEditingController();
  String _query = '';
  AnnouncementType? _selectedType; // null = All

  static const Map<String, AnnouncementType?> _filters = {
    'All': null,
    'Study Session': AnnouncementType.studySession,
    'Project Team': AnnouncementType.projectTeam,
  };

  List<Announcement> _filter(List<Announcement> all) {
    final q = _query.trim().toLowerCase();
    return all.where((a) {
      final matchesType = _selectedType == null || a.type == _selectedType;
      final matchesQuery = q.isEmpty || a.courseCode.toLowerCase().contains(q);
      return matchesType && matchesQuery;
    }).toList();
  }

  @override
  void initState() {
    super.initState();
    loadFilter();
  }

  final _filterService = FilterService();

  // load the last selected filter
  Future<void> loadFilter() async {
    final saved = await _filterService.load();
    if (mounted) setState(() => _selectedType = saved);
  }

  // save the filter when user selects a chip
  void saveFilter(AnnouncementType? type) => _filterService.save(type);

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AnnouncementProvider>();
    final theme = context.watch<ThemeProvider>();
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'CoSUtudy',
          style: AppTextStyles.appTitle.copyWith(color: colors.primary),
        ),
        actions: [
          IconButton(
            tooltip: theme.isDark ? 'Light mode' : 'Dark mode',
            icon: Icon(theme.isDark
                ? Icons.light_mode_outlined
                : Icons.dark_mode_outlined),
            onPressed: theme.toggle,
          ),
        ],
      ),
      body: Column(
        children: [
          // Search bar
          Padding(
            padding: const EdgeInsets.fromLTRB(
                AppSpacing.md, AppSpacing.md, AppSpacing.md, AppSpacing.sm),
            child: TextField(
              controller: _searchController,
              onChanged: (value) => setState(() => _query = value),
              decoration: InputDecoration(
                hintText: 'Search by course code…',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _query.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _query = '');
                        },
                      ),
                filled: true,
                fillColor: colors.surface,
                contentPadding:
                    const EdgeInsets.symmetric(vertical: AppSpacing.sm),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppSpacing.radius),
                  borderSide: BorderSide(color: colors.outlineVariant),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppSpacing.radius),
                  borderSide: BorderSide(color: colors.outlineVariant),
                ),
              ),
            ),
          ),

          // Filter chips (horizontally scrollable -> no overflow on small screens)
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            child: Row(
              children: _filters.entries.map((entry) {
                final selected = _selectedType == entry.value;
                return Padding(
                  padding: const EdgeInsets.only(right: AppSpacing.sm),
                  child: ChoiceChip(
                    label: Text(entry.key),
                    selected: selected,
                    selectedColor: colors.primary,
                    checkmarkColor: colors.onPrimary,
                    labelStyle: selected
                        ? AppTextStyles.chip.copyWith(color: colors.onPrimary)
                        : AppTextStyles.chip,
                    onSelected: (_) {
                      setState(() => _selectedType = entry.value);
                      saveFilter(entry.value);
                    },
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),

          if (provider.isOffline) const _OfflineBanner(),
          Expanded(child: _buildList(provider)),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: colors.primary,
        // No manual refresh needed: the provider updates the list
        // as soon as the new announcement is saved in Firestore.
        onPressed: () => Navigator.pushNamed(context, '/create'),
        child: Icon(Icons.add, color: colors.onPrimary),
      ),
    );
  }

  Widget _buildList(AnnouncementProvider provider) {
    if (provider.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (provider.error != null) {
      return _Message(
        icon: Icons.cloud_off_outlined,
        text: provider.error!,
        actionLabel: 'Try again',
        onAction: provider.listen,
      );
    }

    final items = _filter(provider.announcements);
    if (items.isEmpty) {
      final noData = provider.announcements.isEmpty;
      return _Message(
        icon: noData ? Icons.inbox_outlined : Icons.search_off,
        text: noData
            ? 'No announcements yet.\nTap + to create the first one.'
            : 'No announcements match your search.',
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.only(bottom: 80), // room for FAB
      itemCount: items.length,
      itemBuilder: (context, index) {
        final a = items[index];
        return AnnouncementCard(
          key: ValueKey(a.id),
          announcement: a,
          onTap: () => Navigator.pushNamed(
            context,
            '/details',
            arguments: a,
          ),
        );
      },
    );
  }
}

/// Centered icon + message, with an optional button (used for the
/// empty and error states).
class _Message extends StatelessWidget {
  const _Message({
    required this.icon,
    required this.text,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String text;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 48, color: colors.onSurfaceVariant),
            const SizedBox(height: AppSpacing.sm),
            Text(
              text,
              textAlign: TextAlign.center,
              style: AppTextStyles.body.copyWith(color: colors.onSurfaceVariant),
            ),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: AppSpacing.md),
              OutlinedButton(onPressed: onAction, child: Text(actionLabel!)),
            ],
          ],
        ),
      ),
    );
  }
}

/// Shown above the list while the announcements come from the device cache.
class _OfflineBanner extends StatelessWidget {
  const _OfflineBanner();

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      color: colors.secondaryContainer,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      child: Row(
        children: [
          Icon(
            Icons.cloud_off_outlined,
            size: 18,
            color: colors.onSecondaryContainer,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              'You are offline. Showing saved announcements.',
              style: AppTextStyles.body.copyWith(
                color: colors.onSecondaryContainer,
              ),
            ),
          ),
        ],
      ),
    );
  }
}