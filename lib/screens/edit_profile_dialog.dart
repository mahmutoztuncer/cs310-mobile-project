import 'package:flutter/material.dart';

import '../providers/auth_provider.dart';
import 'account_widgets.dart';

class EditProfileDialog extends StatefulWidget {
  const EditProfileDialog({super.key, required this.auth});

  final AuthProvider auth;

  @override
  State<EditProfileDialog> createState() => _EditProfileDialogState();
}

class _EditProfileDialogState extends State<EditProfileDialog> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.auth.displayName);
  late final _studentId = TextEditingController(text: widget.auth.studentId);
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _studentId.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving || !_formKey.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.auth.updateProfile((
        fullName: _name.text,
        studentId: _studentId.text,
      ));
      if (mounted && ModalRoute.of(context)?.isCurrent == true) {
        Navigator.of(context).pop(true);
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = 'Could not save your changes. Please try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Edit Profile'),
    scrollable: true,
    content: Form(
      key: _formKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextFormField(
            controller: _name,
            enabled: !_saving,
            decoration: const InputDecoration(labelText: 'Full Name'),
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.next,
            validator: AccountValidation.requiredText,
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _studentId,
            enabled: !_saving,
            decoration: const InputDecoration(labelText: 'Student ID'),
            keyboardType: TextInputType.number,
            textInputAction: TextInputAction.done,
            validator: AccountValidation.studentId,
            onFieldSubmitted: (_) => _save(),
          ),
          if (_error case final error?) ...[
            const SizedBox(height: 12),
            Text(
              error,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ],
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: _saving ? null : () => Navigator.of(context).pop(),
        child: const Text('Cancel'),
      ),
      FilledButton(
        onPressed: _saving ? null : _save,
        child: Text(_saving ? 'Saving…' : 'Save Changes'),
      ),
    ],
  );
}
