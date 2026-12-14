import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import '../services/auth_service.dart';
import 'account_widgets.dart';

class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key, this.profileOnly = false});

  final bool profileOnly;
  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _studentId = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirmation = TextEditingController();

  @override
  void dispose() {
    for (final controller in [
      _name,
      _studentId,
      _email,
      _password,
      _confirmation,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  void _backToLogin() {
    Navigator.maybePop(context);
  }

  Future<void> _signUp() async {
    if (!_formKey.currentState!.validate()) return;
    final auth = context.read<AuthProvider>();
    final profile = (
      fullName: _name.text.trim(),
      studentId: _studentId.text.trim(),
    );
    FocusScope.of(context).unfocus();
    try {
      if (widget.profileOnly) {
        await auth.completeProfile(profile);
      } else {
        await auth.signUp(_email.text, _password.text, profile);
      }
    } catch (error) {
      if (!mounted) return;
      showAccountError(
        context,
        AuthService.errorMessage(
          error,
          widget.profileOnly
              ? 'Could not save your profile. Please try again.'
              : 'Could not sign up. Please try again.',
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final busy = auth.isBusy;
    final profileOnly = widget.profileOnly;
    return PopScope(
      canPop: !busy,
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            profileOnly ? 'Finish setting up your profile' : 'Sign Up',
          ),
          automaticallyImplyLeading: false,
          leading: !profileOnly && !busy
              ? BackButton(onPressed: _backToLogin)
              : null,
        ),
        body: SafeArea(
          child: Align(
            alignment: Alignment.topCenter,
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Form(
                  key: _formKey,
                  autovalidateMode: AutovalidateMode.onUserInteraction,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        profileOnly
                            ? 'Enter your name and student ID to continue.'
                            : 'Create an account with your university email.',
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 28),
                      AccountField(
                        label: 'Full Name',
                        hint: 'e.g. Ayşe Yılmaz',
                        controller: _name,
                        validator: AccountValidation.requiredText,
                        keyboardType: TextInputType.name,
                        autofillHints: const [AutofillHints.name],
                      ),
                      AccountField(
                        label: 'Student ID',
                        hint: 'e.g. 12345',
                        controller: _studentId,
                        validator: AccountValidation.studentId,
                        keyboardType: TextInputType.number,
                        onSubmitted: profileOnly && !busy ? _signUp : null,
                      ),
                      if (!profileOnly) ...[
                        AccountField(
                          label: 'University Email',
                          hint: 'e.g. name@sabanciuniv.edu',
                          controller: _email,
                          validator: AccountValidation.email,
                          keyboardType: TextInputType.emailAddress,
                          autofillHints: const [AutofillHints.email],
                        ),
                        AccountField(
                          label: 'Password',
                          hint: 'At least 6 characters',
                          controller: _password,
                          validator: AccountValidation.password,
                          password: true,
                          autofillHints: const [AutofillHints.newPassword],
                        ),
                        AccountField(
                          label: 'Confirm Password',
                          hint: 'Re-enter your password',
                          controller: _confirmation,
                          password: true,
                          onSubmitted: busy ? null : _signUp,
                          validator: (value) => value == null || value.isEmpty
                              ? 'Confirm your password.'
                              : value != _password.text
                              ? 'Passwords do not match.'
                              : null,
                        ),
                      ],
                      const SizedBox(height: 12),
                      AccountButton(
                        label: busy
                            ? 'Saving…'
                            : (profileOnly ? 'Save Profile' : 'Sign Up'),
                        onPressed: busy ? null : _signUp,
                      ),
                      const SizedBox(height: 12),
                      if (profileOnly)
                        TextButton(
                          onPressed: busy
                              ? null
                              : () async {
                                  try {
                                    await auth.signOut();
                                  } catch (_) {
                                    if (!mounted) return;
                                    showAccountError(
                                      this.context,
                                      'Could not log out.',
                                    );
                                  }
                                },
                          child: const Text('Log Out'),
                        )
                      else
                        Wrap(
                          alignment: WrapAlignment.center,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            const Text('Already have an account?'),
                            TextButton(
                              onPressed: busy ? null : _backToLogin,
                              child: const Text('Log In'),
                            ),
                          ],
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
