import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/announcement.dart';
import '../providers/announcement_provider.dart';
import '../providers/auth_provider.dart';
import '../services/announcement_exceptions.dart';
import '../utils/date_utils.dart';
import '../utils/spacing.dart';
import '../utils/text_styles.dart';
import '../widgets/announcement_card.dart';

/// Shows the full information of one announcement and lets the user
/// join or leave it.
/// Home and My Announcements open it with:
/// Navigator.pushNamed(context, '/details', arguments: announcement)
class DetailsScreen extends StatefulWidget {
  const DetailsScreen({super.key});

  @override
  State<DetailsScreen> createState() => _DetailsScreenState();
}

class _DetailsScreenState extends State<DetailsScreen> {
  // True while a join/leave request is running, so the button is disabled
  // and cannot be pressed twice. Only this screen uses it, so setState is fine.
  bool _busy = false;

  Future<void> _toggleJoin(Announcement a, String uid) async {
    // Read these before the await: after it the screen may be closed.
    final provider = context.read<AnnouncementProvider>();
    final messenger = ScaffoldMessenger.of(context);
    final joining = !a.hasJoined(uid);

    setState(() => _busy = true);
    try {
      if (joining) {
        await provider.joinAnnouncement(a.id, uid);
      } else {
        await provider.leaveAnnouncement(a.id, uid);
      }
      // No setState for the new data: Firestore sends the updated
      // announcement through the provider and this screen rebuilds.
      _showMessage(
        messenger,
        joining
            ? 'You joined this announcement.'
            : 'You left this announcement.',
      );
    } catch (e) {
      _showMessage(messenger, friendlyErrorMessage(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _showMessage(ScaffoldMessengerState messenger, String text) {
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  @override
  Widget build(BuildContext context) {
    // Only the id of the tapped announcement is used. The current version
    // comes from AnnouncementProvider, which listens to Firestore, so this
    // screen updates when someone joins, edits or deletes it.
    final tapped = ModalRoute.of(context)!.settings.arguments as Announcement;
    final provider = context.watch<AnnouncementProvider>();
    final a = provider.byId(tapped.id);

    if (a == null) {
      // Not in the live list: still loading, failed to load, or deleted.
      return Scaffold(
        appBar: AppBar(title: const Text('Announcement Details')),
        body: Center(
          child: provider.isLoading
              ? const CircularProgressIndicator()
              : Padding(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        provider.error ?? 'This announcement no longer exists.',
                        textAlign: TextAlign.center,
                      ),
                      if (provider.error != null) ...[
                        const SizedBox(height: AppSpacing.md),
                        OutlinedButton(
                          onPressed: provider.listen,
                          child: const Text('Try again'),
                        ),
                      ],
                    ],
                  ),
                ),
        ),
      );
    }

    final colors = Theme.of(context).colorScheme;
    final uid = context.watch<AuthProvider>().uid ?? '';
    final joined = a.hasJoined(uid);
    final isOwner = a.creatorId == uid;

    return Scaffold(
      appBar: AppBar(title: const Text('Announcement Details')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (provider.isOffline) ...[
                const _OfflineNote(),
                const SizedBox(height: AppSpacing.md),
              ],
              AnnouncementTypeTag(type: a.type),
              const SizedBox(height: AppSpacing.sm),
              Text(
                '${a.courseCode} · ${a.title}',
                style: AppTextStyles.appTitle,
              ),
              const SizedBox(height: AppSpacing.md),

              // Creator row: network image with a fallback icon
              Row(
                children: [
                  CircleAvatar(
                    radius: 18,
                    backgroundColor: colors.surfaceContainerHighest,
                    child: ClipOval(
                      child: Image.network(
                        a.creatorPhotoUrl,
                        width: 36,
                        height: 36,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) => Icon(
                          Icons.person_outline,
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Posted by',
                          style: AppTextStyles.caption.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                        Text(
                          a.creatorName,
                          style: AppTextStyles.cardTitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              _InfoCard(
                rows: [
                  _InfoRow(label: 'Course Code', value: a.courseCode),
                  if (a.location != null)
                    _InfoRow(label: 'Location', value: a.location!),
                  if (a.dateTime != null)
                    _InfoRow(
                      label: 'Date & Time',
                      value: AppDateUtils.formatDateTime(a.dateTime!),
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              _ParticipantsSection(joined: a.joinedCount, capacity: a.capacity),
              const SizedBox(height: AppSpacing.lg),
              const Text('Description', style: AppTextStyles.cardTitle),
              const SizedBox(height: AppSpacing.sm),
              Text(
                a.description,
                style: AppTextStyles.body.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),

      // Action button stays at the bottom while the content scrolls.
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: SizedBox(
            width: double.infinity,
            height: 48,
            child: isOwner
                ? FilledButton.icon(
                    // The creator edits instead of joining. The create form
                    // opens in edit mode when it receives an announcement.
                    onPressed: () =>
                        Navigator.pushNamed(context, '/create', arguments: a),
                    icon: const Icon(Icons.edit_outlined),
                    label: const Text('Edit announcement'),
                  )
                : joined
                ? OutlinedButton(
                    onPressed: _busy ? null : () => _toggleJoin(a, uid),
                    child: const Text('Leave'),
                  )
                : FilledButton(
                    onPressed: (_busy || a.isFull)
                        ? null
                        : () => _toggleJoin(a, uid),
                    child: Text(a.isFull ? 'Full' : 'Join'),
                  ),
          ),
        ),
      ),
    );
  }
}

/// One label/value pair shown in the info card.
class _InfoRow {
  final String label;
  final String value;
  const _InfoRow({required this.label, required this.value});
}

/// Bordered card that lists label/value rows separated by dividers.
class _InfoCard extends StatelessWidget {
  final List<_InfoRow> rows;
  const _InfoCard({required this.rows});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: colors.outlineVariant),
        borderRadius: BorderRadius.circular(AppSpacing.radius),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < rows.length; i++) ...[
            if (i > 0) Divider(height: 1, color: colors.outlineVariant),
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.sm + AppSpacing.xs,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    rows[i].label,
                    style: AppTextStyles.caption.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(rows[i].value, style: AppTextStyles.cardTitle),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Joined count, progress bar and remaining places.
class _ParticipantsSection extends StatelessWidget {
  final int joined;
  final int capacity;
  const _ParticipantsSection({required this.joined, required this.capacity});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final left = capacity - joined;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text('Participants', style: AppTextStyles.cardTitle),
            ),
            Text(
              '$joined/$capacity joined',
              style: AppTextStyles.caption.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        ClipRRect(
          borderRadius: BorderRadius.circular(AppSpacing.xs),
          child: LinearProgressIndicator(
            value: capacity == 0 ? 0 : joined / capacity,
            minHeight: 6,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          left > 0 ? '$left ${left == 1 ? 'place' : 'places'} left' : 'Full',
          style: AppTextStyles.caption.copyWith(color: colors.onSurfaceVariant),
        ),
      ],
    );
  }
}

/// Shown while the data comes from the device cache (the provider's
/// isOffline flag): places left may be out of date, and joining or
/// leaving needs a connection.
class _OfflineNote extends StatelessWidget {
  const _OfflineNote();

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: colors.secondaryContainer,
        borderRadius: BorderRadius.circular(8),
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
              'You are offline. Places left may be out of date, and '
              'joining or leaving needs a connection.',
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
