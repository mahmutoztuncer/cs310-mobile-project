import 'package:flutter/material.dart';

void showAccountError(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

class AccountValidation {
  static String? requiredText(String? value) =>
      value == null || value.trim().isEmpty ? 'This field is required.' : null;

  static String? email(String? value) =>
      RegExp(
        r'^[^\s@]+@sabanciuniv\.edu$',
        caseSensitive: false,
      ).hasMatch(value?.trim() ?? '')
      ? null
      : 'Enter your Sabancı University email.';

  static String? studentId(String? value) =>
      RegExp(r'^\d+$').hasMatch(value?.trim() ?? '')
      ? null
      : 'Enter a numeric student ID.';

  static String? password(String? value) =>
      (value?.length ?? 0) < 6 ? 'Use at least 6 characters.' : null;
}

/// Reusable wireframe field with theme-aware colors and password visibility.
class AccountField extends StatefulWidget {
  const AccountField({
    super.key,
    required this.label,
    required this.hint,
    required this.controller,
    required this.validator,
    this.password = false,
    this.keyboardType,
    this.autofillHints,
    this.onSubmitted,
  });

  final String label;
  final String hint;
  final TextEditingController controller;
  final FormFieldValidator<String> validator;
  final bool password;
  final TextInputType? keyboardType;
  final Iterable<String>? autofillHints;
  final VoidCallback? onSubmitted;

  @override
  State<AccountField> createState() => _AccountFieldState();
}

class _AccountFieldState extends State<AccountField> {
  bool _hidden = true;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 18),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(widget.label, style: const TextStyle(fontWeight: FontWeight.w600)),
        const SizedBox(height: 6),
        TextFormField(
          controller: widget.controller,
          validator: widget.validator,
          keyboardType: widget.keyboardType,
          autofillHints: widget.autofillHints,
          obscureText: widget.password && _hidden,
          autocorrect: false,
          enableSuggestions: !widget.password,
          textCapitalization: widget.label == 'Full Name'
              ? TextCapitalization.words
              : TextCapitalization.none,
          textInputAction: widget.onSubmitted == null
              ? TextInputAction.next
              : TextInputAction.done,
          onFieldSubmitted: (_) => widget.onSubmitted?.call(),
          decoration: InputDecoration(
            hintText: widget.hint,
            filled: true,
            fillColor: Theme.of(context).colorScheme.surfaceContainerHighest,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide.none,
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 14,
            ),
            suffixIcon: widget.password
                ? IconButton(
                    tooltip:
                        '${_hidden ? 'Show' : 'Hide'} ${widget.label.toLowerCase()}',
                    onPressed: () => setState(() => _hidden = !_hidden),
                    icon: Icon(
                      _hidden
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                    ),
                  )
                : null,
          ),
        ),
      ],
    ),
  );
}

class AccountButton extends StatelessWidget {
  const AccountButton({
    super.key,
    required this.label,
    required this.onPressed,
  });
  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    child: FilledButton(
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(50),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
      onPressed: onPressed,
      child: Text(label),
    ),
  );
}
