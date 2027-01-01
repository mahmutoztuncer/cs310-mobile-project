import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/announcement.dart';
import '../providers/announcement_provider.dart';
import '../providers/auth_provider.dart';
import '../services/announcement_exceptions.dart';
import '../services/preferences_service.dart';
import '../utils/spacing.dart';
import '../utils/text_styles.dart';
import '../widgets/announcement_card.dart';

/// Lists the signed-in user's announcements in two tabs: the ones they
/// created and the ones they joined. Both lists come from
/// AnnouncementProvider, so they always match Firestore.
/// Created cards can be removed; joined cards can be left.
class MyAnnouncementsScreen extends StatefulWidget {
  const MyAnnouncementsScreen({
    super.key,
    this.requestedTab = 0,
    this.tabRequest = 0,
  });

  /// Tab asked for from Profile (0 = Created, 1 = Joined).
  final int requestedTab;

  /// Increases on every request, so the same tab can be asked for twice.
  final int tabRequest;

  @override
  State<MyAnnouncementsScreen> createState() => _MyAnnouncementsScreenState();
}

class _MyAnnouncementsScreenState extends State<MyAnnouncementsScreen>
    with SingleTickerProviderStateMixin {
  // Remembers which tab (Created or Joined) the user had open last time,
  // through PreferencesService, so it survives closing the app.
  static const _tabKey = 'myAnnouncementsTab';
  final _prefs = const PreferencesService();
  // IDs of announcements with a Remove or Leave in progress, so a quick
  // second tap does not open a second dialog or send a second request.
  final _inProgress = <String>{};
  static const _offlineRemoveMessage =
      'You seem to be offline. It will be removed for everyone '
      'once you are back online.';
  late final TabController _tabs = TabController(length: 2, vsync: this);

  @override
  void initState() {
    super.initState();
    _restoreTab();
    _tabs.addListener(_saveTab);
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(MyAnnouncementsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Profile asked for a specific tab: switch to it.
    if (widget.tabRequest != oldWidget.tabRequest) {
      _tabs.animateTo(widget.requestedTab);
    }
  }

  Future<void> _restoreTab() async {
    // An invalid saved value falls back to Created (0).
    final saved = await _prefs.readInt(
      _tabKey,
      fallback: 0,
      min: 0,
      max: _tabs.length - 1,
    );
    if (mounted) _tabs.index = saved;
  }

  Future<void> _saveTab() async {
    if (_tabs.indexIsChanging) return; // save once the switch has finished
    await _prefs.writeInt(_tabKey, _tabs.index);
  }

  /// Shows a confirmation dialog and returns true only if the user confirms.
  Future<bool> _confirm({
    required String title,
    required String message,
    required String action,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(action),
          ),
        ],
      ),
    );
    return result ?? false; // tapping outside the dialog returns null
  }

  void _showMessage(ScaffoldMessengerState messenger, String text) {
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _remove(Announcement a) async {
    // add() returns false if this announcement is already in progress.
    if (!_inProgress.add(a.id)) return;
    try {
      final confirmed = await _confirm(
        title: 'Remove announcement?',
        message: '"${a.courseCode} · ${a.title}" will be deleted for everyone.',
        action: 'Remove',
      );
      if (!confirmed || !mounted) return;

      // Read these before the await: after it the screen may be closed.
      final provider = context.read<AnnouncementProvider>();
      final messenger = ScaffoldMessenger.of(context);
      // Offline (Ceylin's isOffline flag): Firestore removes the card on
      // the device at once and sends the delete later, so say so right
      // away instead of waiting for the 3-second timeout.
      final offline = provider.isOffline;
      if (offline) _showMessage(messenger, _offlineRemoveMessage);
      try {
        final synced = await provider.deleteAnnouncement(a.id);
        // No setState: Firestore sends the updated list through the
        // provider, and every screen showing it rebuilds.
        if (!offline) {
          _showMessage(
            messenger,
            synced ? 'Announcement removed.' : _offlineRemoveMessage,
          );
        }
      } catch (e) {
        _showMessage(messenger, friendlyErrorMessage(e));
      }
    } finally {
      _inProgress.remove(a.id);
    }
  }

  Future<void> _leave(Announcement a) async {
    if (!_inProgress.add(a.id)) return;
    try {
      final confirmed = await _confirm(
        title: 'Leave announcement?',
        message: 'You will be removed from "${a.courseCode} · ${a.title}".',
        action: 'Leave',
      );
      if (!confirmed || !mounted) return;

      final provider = context.read<AnnouncementProvider>();
      final messenger = ScaffoldMessenger.of(context);
      final uid = context.read<AuthProvider>().uid ?? '';
      try {
        await provider.leaveAnnouncement(a.id, uid);
        _showMessage(messenger, 'You left this announcement.');
      } catch (e) {
        _showMessage(messenger, friendlyErrorMessage(e));
      }
    } finally {
      _inProgress.remove(a.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final uid = context.watch<AuthProvider>().uid ?? '';
    final provider = context.watch<AnnouncementProvider>();
    final created = provider.createdBy(uid);
    final joined = provider.joinedBy(uid);

    final Widget body;
    if (provider.isLoading) {
      body = const Center(child: CircularProgressIndicator());
    } else if (provider.error != null) {
      body = _ErrorView(message: provider.error!, onRetry: provider.listen);
    } else {
      body = TabBarView(
        controller: _tabs,
        children: [
          _AnnouncementList(
            items: created,
            actionLabel: 'Remove',
            onAction: _remove,
            emptyMessage:
                'You haven\'t created any announcements yet.\n'
                'Tap + on Home to create one.',
          ),
          _AnnouncementList(
            items: joined,
            actionLabel: 'Leave',
            onAction: _leave,
            emptyMessage:
                'You haven\'t joined any announcements yet.\n'
                'Browse Home to find a study session or team.',
          ),
        ],
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Announcements'),
        centerTitle: true,
        bottom: TabBar(
          controller: _tabs,
          tabs: [
            Tab(text: 'Created (${created.length})'),
            Tab(text: 'Joined (${joined.length})'),
          ],
        ),
      ),
      body: body,
    );
  }
}

/// Shown when the announcements could not be loaded.
class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: AppSpacing.md),
            OutlinedButton(onPressed: onRetry, child: const Text('Try again')),
          ],
        ),
      ),
    );
  }
}

/// Scrollable list of announcement cards with one action button per card.
/// Shows a message instead when the list is empty.
class _AnnouncementList extends StatelessWidget {
  final List<Announcement> items;
  final String actionLabel;
  final void Function(Announcement) onAction;
  final String emptyMessage;

  const _AnnouncementList({
    required this.items,
    required this.actionLabel,
    required this.onAction,
    required this.emptyMessage,
  });

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      final colors = Theme.of(context).colorScheme;
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.inbox_outlined,
                size: 48,
                color: colors.onSurfaceVariant,
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                emptyMessage,
                textAlign: TextAlign.center,
                style: AppTextStyles.body.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      itemCount: items.length,
      itemBuilder: (context, i) {
        final a = items[i];
        return AnnouncementCard(
          announcement: a,
          onTap: () => Navigator.pushNamed(context, '/details', arguments: a),
          trailing: TextButton(
            onPressed: () => onAction(a),
            style: TextButton.styleFrom(
              visualDensity: VisualDensity.compact,
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: Text(actionLabel),
          ),
        );
      },
    );
  }
}
