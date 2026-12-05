import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mm/features/auth/domain/usecases/otp_usecases.dart';
import 'package:mm/features/auth/presentation/bloc/auth_bloc/auth_bloc.dart';
import 'package:mm/features/auth/presentation/widgets/auth_widgets.dart';
import 'package:mm/features/auth/presentation/widgets/password_policy.dart';
import 'package:mm/injection_container.dart'; // adjust path / `sl` name

class NewPasswordPage extends StatefulWidget {
  const NewPasswordPage({super.key});

  @override
  State<NewPasswordPage> createState() => _NewPasswordPageState();
}

class _NewPasswordPageState extends State<NewPasswordPage> {
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _loading = false;

  @override
  void dispose() {
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  /// The code was already accepted, so Supabase has opened a session.
  /// If the user backs out, close that session and return to login.
  void _cancel() {
    context.read<AuthBloc>().add(AuthLogoutRequested());
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    setState(() => _loading = true);
    final result = await sl<UpdatePasswordUsecase>()(_passwordController.text);
    if (!mounted) return;

    result.fold(
          (failure) {
        setState(() => _loading = false);
        showAuthError(context, failure.message);
      },
          (_) {
        context.read<AuthBloc>().add(AuthLogoutRequested());
        showAuthError(context, 'Password updated. Please sign in.');
        Navigator.of(context).popUntil((route) => route.isFirst);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _cancel();
      },
      child: Scaffold(
        backgroundColor: AuthColors.base,
        body: AuthBackdrop(
          child: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: AuthFadeIn(
                child: Column(
                  children: [
                    const SizedBox(height: 8),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: AuthGlassIconButton(
                        icon: Icons.close_rounded,
                        onTap: _cancel,
                      ),
                    ),
                    const AuthHero(compact: true),
                    const AuthWordmark(),
                    const SizedBox(height: 20),
                    GlassPanel(
                      padding: const EdgeInsets.fromLTRB(24, 28, 24, 28),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'New password.',
                            style: AuthText.headline.copyWith(fontSize: 34),
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'Choose a strong password for your account.',
                            style: AuthText.subtitle,
                          ),
                          const SizedBox(height: 26),
                          Form(
                            key: _formKey,
                            child: Column(
                              children: [
                                AuthField(
                                  label: 'New password',
                                  hint: 'Create a strong password',
                                  controller: _passwordController,
                                  isPassword: true,
                                  autofillHints: const [
                                    AutofillHints.newPassword,
                                  ],
                                  validator: PasswordPolicy.validate,
                                ),
                                PasswordRequirements(
                                  controller: _passwordController,
                                ),
                                const SizedBox(height: 16),
                                AuthField(
                                  label: 'Confirm password',
                                  hint: '••••••••',
                                  controller: _confirmController,
                                  isPassword: true,
                                  textInputAction: TextInputAction.done,
                                  onSubmitted: _submit,
                                  validator: (v) {
                                    if (v == null || v.isEmpty) {
                                      return 'Please confirm your password';
                                    }
                                    if (v != _passwordController.text) {
                                      return 'Passwords do not match';
                                    }
                                    return null;
                                  },
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 28),
                          AuthPrimaryButton(
                            label: 'Update password',
                            loading: _loading,
                            onPressed: _submit,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}