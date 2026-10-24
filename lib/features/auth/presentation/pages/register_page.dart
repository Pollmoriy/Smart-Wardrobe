import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mm/features/auth/presentation/bloc/auth_bloc/auth_bloc.dart';
import 'package:mm/features/auth/presentation/widgets/auth_widgets.dart';
import 'package:mm/features/auth/presentation/widgets/password_policy.dart';
import 'package:mm/features/auth/domain/entities/otp_purpose.dart';
import 'package:mm/features/auth/presentation/pages/otp_page.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  void _submit() {
    FocusScope.of(context).unfocus();
    if (_formKey.currentState!.validate()) {
      context.read<AuthBloc>().add(
        AuthRegisterRequested(
          email: _emailController.text.trim(),
          password: _passwordController.text,
          name: _nameController.text.trim(),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AuthColors.base,
      body: BlocListener<AuthBloc, AuthState>(
        listener: (context, state) {
          if (state is AuthError) showAuthError(context, state.message);
          if (state is AuthAuthenticated) {
            Navigator.of(context).popUntil((route) => route.isFirst);
          }
          if (state is AuthEmailConfirmationRequired &&
              (ModalRoute.of(context)?.isCurrent ?? false)) {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => OtpPage(
                  email: state.email,
                  purpose: OtpPurpose.signup,
                  sendOnOpen: !state.codeSent,
                ),
              ),
            );
          }
        },
        child: AuthBackdrop(
          child: SafeArea(
            child: CustomScrollView(
              slivers: [
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: AuthFadeIn(
                      child: Column(
                        children: [
                          const SizedBox(height: 8),
                          Align(
                            alignment: Alignment.centerLeft,
                            child: AuthGlassIconButton(
                              icon: Icons.arrow_back_rounded,
                              onTap: () => Navigator.pop(context),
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
                                  'Create account.',
                                  style: AuthText.headline.copyWith(fontSize: 34),
                                ),
                                const SizedBox(height: 8),
                                const Text(
                                  'Next, we\'ll set up your style profile.',
                                  style: AuthText.subtitle,
                                ),
                                const SizedBox(height: 26),
                                Form(
                                  key: _formKey,
                                  child: Column(
                                    children: [
                                      AuthField(
                                        label: 'Full name',
                                        hint: 'Jane Doe',
                                        controller: _nameController,
                                        autofillHints: const [AutofillHints.name],
                                        validator: (v) =>
                                        (v == null || v.trim().isEmpty)
                                            ? 'Please enter your name'
                                            : null,
                                      ),
                                      const SizedBox(height: 16),
                                      AuthField(
                                        label: 'Email',
                                        hint: 'you@email.com',
                                        controller: _emailController,
                                        keyboardType: TextInputType.emailAddress,
                                        autofillHints: const [AutofillHints.email],
                                        validator: (v) {
                                          if (v == null || v.trim().isEmpty) {
                                            return 'Please enter your email';
                                          }
                                          if (!v.contains('@')) {
                                            return 'Please enter a valid email';
                                          }
                                          return null;
                                        },
                                      ),
                                      const SizedBox(height: 16),
                                      AuthField(
                                        label: 'Password',
                                        hint: 'Create a strong password',
                                        controller: _passwordController,
                                        isPassword: true,
                                        autofillHints: const [
                                          AutofillHints.newPassword,
                                        ],
                                        validator: PasswordPolicy.validate,
                                      ),
                                      PasswordRequirements(controller: _passwordController),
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
                                BlocBuilder<AuthBloc, AuthState>(
                                  builder: (context, state) => AuthPrimaryButton(
                                    label: 'Continue',
                                    loading: state is AuthLoading,
                                    onPressed: _submit,
                                  ),
                                ),
                                const SizedBox(height: 10),
                              ],
                            ),
                          ),
                          const Spacer(),
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 24),
                            child: GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: () => Navigator.pop(context),
                              child: const Text.rich(
                                TextSpan(
                                  text: 'Already have an account?  ',
                                  style: TextStyle(
                                    color: AuthColors.muted,
                                    fontSize: 14,
                                  ),
                                  children: [
                                    TextSpan(
                                      text: 'Sign in',
                                      style: TextStyle(
                                        color: AuthColors.ink,
                                        fontWeight: FontWeight.w700,
                                        decoration: TextDecoration.underline,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}