import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../models/announcement.dart';
import '../providers/announcement_provider.dart';
import '../providers/auth_provider.dart';
import '../services/draft_service.dart';
import '../utils/spacing.dart';
import '../widgets/announcement_type_selector.dart';
import '../widgets/date_time_form_field.dart';
import '../widgets/labeled_text_field.dart';

/// Create Announcement form.
/// Opened with Navigator.pushNamed(context, AppRoutes.create).
/// Saves the announcement to Firestore through AnnouncementProvider.
///
/// Create mode: Navigator.pushNamed(context, AppRoutes.create).
/// Edit mode:   Navigator.pushNamed(context, AppRoutes.create,
///                                  arguments: announcement).
class CreateAnnouncementScreen extends StatefulWidget {
  const CreateAnnouncementScreen({super.key});

  @override
  State<CreateAnnouncementScreen> createState() =>
      _CreateAnnouncementScreenState();
}

class _CreateAnnouncementScreenState extends State<CreateAnnouncementScreen> {
  var _formKey = GlobalKey<FormState>();
  final _courseCtrl = TextEditingController();
  final _titleCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _locationCtrl = TextEditingController();
  final _capacityCtrl = TextEditingController();
  var _dateKey = GlobalKey<FormFieldState<DateTime>>();

  // The wireframe shows "Study Session" selected by default.
  AnnouncementType _type = AnnouncementType.studySession;

  // True while the write is in progress, to prevent double submits.
  bool _isSaving = false;

  // The announcement being edited, or null when creating a new one.
  Announcement? _editing;
  bool _argsRead = false;

  bool get _isEdit => _editing != null;

  // Unfinished form, only used in create mode.
  final _drafts = const DraftService();
  String? _draftUid;
  DateTime? _draftDate;
  bool _isLoadingDraft = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_argsRead) return;
    _argsRead = true;
    final args = ModalRoute.of(context)?.settings.arguments;
    if (args is Announcement) {
      _editing = args;
      _type = args.type;
      _courseCtrl.text = args.courseCode;
      _titleCtrl.text = args.title;
      _descCtrl.text = args.description;
      _locationCtrl.text = args.location ?? '';
      _capacityCtrl.text = args.capacity.toString();
    } else {
      _draftUid = context.read<AuthProvider>().uid;
      if (_draftUid != null) {
        _isLoadingDraft = true;
        _restoreDraft(_draftUid!);
      }
    }
  }

  // ---- draft --------------------------------------------------------------

  Future<void> _restoreDraft(String uid) async {
    final draft = await _drafts.load(uid);
    if (!mounted) return;

    setState(() {
      if (draft != null) {
        _type = draft.type;
        _courseCtrl.text = draft.courseCode;
        _titleCtrl.text = draft.title;
        _descCtrl.text = draft.description;
        _locationCtrl.text = draft.location;
        _capacityCtrl.text = draft.capacity;
        _draftDate = draft.dateTime;
      }
      _isLoadingDraft = false;
    });

    if (draft != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          persist: false,
          content: const Text('Draft restored'),
          action: SnackBarAction(
            label: 'Discard',
            onPressed: () => _discardDraft(uid),
          ),
        ),
      );
    }
  }

  Future<void> _discardDraft(String uid) async {
    if (!mounted ||
        _isSaving ||
        _isLoadingDraft ||
        ModalRoute.of(context)?.isCurrent != true) {
      return;
    }

    setState(() => _isLoadingDraft = true);

    try {
      await _drafts.clear(uid);
      if (!mounted) return;

      setState(() {
        _courseCtrl.clear();
        _titleCtrl.clear();
        _descCtrl.clear();
        _locationCtrl.clear();
        _capacityCtrl.clear();

        _type = AnnouncementType.studySession;
        _draftDate = null;

        _formKey = GlobalKey<FormState>();
        _dateKey = GlobalKey<FormFieldState<DateTime>>();
        _isLoadingDraft = false;
      });

      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Draft discarded')));
    } catch (_) {
      if (!mounted) return;

      setState(() => _isLoadingDraft = false);

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Could not discard draft')));
    }
  }

  void _saveDraft() {
    final uid = _draftUid;
    if (uid == null || _isSaving || _isLoadingDraft) return;
    // The date field is not on screen for project teams, so keep its value.
    final dateField = _dateKey.currentState;
    if (dateField != null) _draftDate = dateField.value;
    _drafts.save(
      uid,
      AnnouncementDraft(
        type: _type,
        courseCode: _courseCtrl.text,
        title: _titleCtrl.text,
        description: _descCtrl.text,
        location: _locationCtrl.text,
        capacity: _capacityCtrl.text,
        dateTime: _draftDate,
      ),
    );
  }

  bool get _isStudy => _type == AnnouncementType.studySession;

  @override
  void dispose() {
    _courseCtrl.dispose();
    _titleCtrl.dispose();
    _descCtrl.dispose();
    _locationCtrl.dispose();
    _capacityCtrl.dispose();
    super.dispose();
  }

  // ---- validators ---------------------------------------------------------

  String? _validateCourse(String? v) {
    final value = (v ?? '').trim();
    if (value.isEmpty) return 'Course code is required';
    if (!RegExp(r'^[A-Za-z]{2,5}\s?\d{3}$').hasMatch(value)) {
      return 'Use a format like CS310 or MATH 204';
    }
    return null;
  }

  String? _validateTitle(String? v) {
    final value = (v ?? '').trim();
    if (value.isEmpty) return 'Title is required';
    if (value.length < 3) return 'Title must be at least 3 characters';
    return null;
  }

  String? _validateDescription(String? v) {
    final value = (v ?? '').trim();
    if (value.isEmpty) return 'Description is required';
    if (value.length < 10) return 'Description must be at least 10 characters';
    return null;
  }

  String? _validateLocation(String? v) {
    if ((v ?? '').trim().isEmpty) return 'Location is required';
    return null;
  }

  String? _validateCapacity(String? v) {
    final n = int.tryParse((v ?? '').trim());
    if (n == null) return 'Enter a number';
    if (n < 2 || n > 50) return 'Must be between 2 and 50';
    final joined = _editing?.joinedCount ?? 0;
    if (n < joined) return 'Already $joined people joined';
    return null;
  }

  // ---- submit -------------------------------------------------------------

  Future<void> _submit() async {
    if (_isSaving || !_formKey.currentState!.validate()) return;

    final editing = _editing;
    final auth = context.read<AuthProvider>();
    final uid = auth.uid;
    if (uid == null) return;
    final announcement = Announcement(
      id: editing?.id ?? '', // Firestore generates the id for new ones
      type: _type,
      courseCode: _courseCtrl.text.trim().toUpperCase().replaceAll(' ', ''),
      title: _titleCtrl.text.trim(),
      description: _descCtrl.text.trim(),
      capacity: int.parse(_capacityCtrl.text.trim()),
      participantIds: editing?.participantIds ?? [uid],
      location: _isStudy ? _locationCtrl.text.trim() : null,
      dateTime: _isStudy ? _dateKey.currentState!.value : null,
      creatorId: editing?.creatorId ?? uid,
      creatorName: editing?.creatorName ?? auth.displayName ?? '',
      creatorPhotoUrl: editing?.creatorPhotoUrl ?? auth.photoUrl ?? '',
      createdAt: editing?.createdAt,
    );

    final messenger = ScaffoldMessenger.of(context);
    final provider = context.read<AnnouncementProvider>();
    setState(() => _isSaving = true);
    try {
      final write = editing != null
          ? provider.updateAnnouncement(announcement)
          : provider.createAnnouncement(announcement);
      // The write is already queued, so the draft is finished. Clearing it
      // now avoids a duplicate if the app closes before the server answers.
      if (editing == null) _drafts.clear(uid);
      // Offline, Firestore keeps the write on the device and the Future only
      // completes once the server answers, so we do not wait forever.
      var isPending = false;
      await write
          .then<void>((_) {})
          .timeout(
            const Duration(seconds: 8),
            onTimeout: () => isPending = true,
          );
      messenger.hideCurrentSnackBar();
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            isPending
                ? 'No connection. Your changes will sync when you are online.'
                : editing != null
                ? 'Announcement updated'
                : 'Announcement created',
          ),
        ),
      );
      if (mounted) Navigator.pop(context);
    } catch (_) {
      messenger.hideCurrentSnackBar();
      messenger.showSnackBar(
        const SnackBar(content: Text('Could not save. Please try again.')),
      );
      if (mounted) {
        setState(() => _isSaving = false);
        _saveDraft(); // the write failed, so keep what the user typed
      }
    }
  }

  // ---- UI -----------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEdit ? 'Edit Announcement' : 'Create Announcement'),
      ),
      body: _isLoadingDraft
          ? const Center(child: CircularProgressIndicator())
          : SafeArea(
              child: GestureDetector(
                onTap: () => FocusScope.of(context).unfocus(),
                child: SingleChildScrollView(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Form(
                    key: _formKey,
                    onChanged: _saveDraft,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        LabeledTextField(
                          label: 'Course Code',
                          hint: 'e.g. CS310',
                          controller: _courseCtrl,
                          validator: _validateCourse,
                          textCapitalization: TextCapitalization.characters,
                          textInputAction: TextInputAction.next,
                        ),
                        const SizedBox(height: AppSpacing.md),
                        AnnouncementTypeSelector(
                          initialValue: _type,
                          onChanged: (t) {
                            setState(() => _type = t);
                            _saveDraft();
                          },
                        ),
                        const SizedBox(height: AppSpacing.md),
                        LabeledTextField(
                          label: 'Announcement Title',
                          hint: 'e.g. Flutter widgets review',
                          controller: _titleCtrl,
                          validator: _validateTitle,
                          textCapitalization: TextCapitalization.sentences,
                          textInputAction: TextInputAction.next,
                        ),
                        const SizedBox(height: AppSpacing.md),
                        LabeledTextField(
                          label: 'Description',
                          hint:
                              'Describe your study session or project team...',
                          controller: _descCtrl,
                          validator: _validateDescription,
                          maxLines: 5,
                          keyboardType: TextInputType.multiline,
                          textCapitalization: TextCapitalization.sentences,
                        ),
                        const SizedBox(height: AppSpacing.md),
                        // Location (study sessions only) + capacity side by side.
                        // Expanded keeps this overflow-safe on narrow phones.
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (_isStudy) ...[
                              Expanded(
                                flex: 3,
                                child: LabeledTextField(
                                  label: 'Location',
                                  hint: 'e.g. IC Library',
                                  controller: _locationCtrl,
                                  validator: _validateLocation,
                                  textCapitalization: TextCapitalization.words,
                                  textInputAction: TextInputAction.next,
                                ),
                              ),
                              const SizedBox(width: AppSpacing.md),
                            ],
                            Expanded(
                              flex: 2,
                              child: LabeledTextField(
                                label: 'Max Participants',
                                hint: 'e.g. 4',
                                controller: _capacityCtrl,
                                validator: _validateCapacity,
                                keyboardType: TextInputType.number,
                                inputFormatters: [
                                  FilteringTextInputFormatter.digitsOnly,
                                  LengthLimitingTextInputFormatter(2),
                                ],
                              ),
                            ),
                          ],
                        ),
                        if (_isStudy) ...[
                          const SizedBox(height: AppSpacing.md),
                          DateTimeFormField(
                            key: _dateKey,
                            initialValue: _editing?.dateTime ?? _draftDate,
                          ),
                        ],
                        const SizedBox(height: AppSpacing.md * 1.5),
                        SizedBox(
                          height: 44,
                          child: FilledButton(
                            onPressed: _isSaving ? null : _submit,
                            style: FilledButton.styleFrom(
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                            child: Text(
                              _isSaving
                                  ? 'Saving...'
                                  : _isEdit
                                  ? 'Save Changes'
                                  : 'Create Announcement',
                            ),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                      ],
                    ),
                  ),
                ),
              ),
            ),
    );
  }
}
