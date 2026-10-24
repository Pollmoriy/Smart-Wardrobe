import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mm/features/auth/presentation/bloc/auth_bloc/auth_bloc.dart';
import 'package:mm/features/auth/presentation/pages/register_page.dart';
import 'package:mm/features/auth/presentation/widgets/auth_widgets.dart';
import 'package:mm/features/auth/domain/entities/otp_purpose.dart';
import 'package:mm/features/auth/presentation/pages/otp_page.dart';
import 'package:mm/features/auth/presentation/pages/forgot_password_page.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _submit() {
    FocusScope.of(context).unfocus();
    if (_formKey.currentState!.validate()) {
      context.read<AuthBloc>().add(
        AuthLoginRequested(
          email: _emailController.text.trim(),
          password: _passwordController.text,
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
                          const AuthHero(),
                          const AuthWordmark(),
                          const SizedBox(height: 22),
                          GlassPanel(
                            padding: const EdgeInsets.fromLTRB(24, 28, 24, 28),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Welcome back.',
                                  style: AuthText.headline.copyWith(fontSize: 34),
                                ),
                                const SizedBox(height: 8),
                                const Text(
                                  'Sign in to open your closet.',
                                  style: AuthText.subtitle,
                                ),
                                const SizedBox(height: 28),
                                Form(
                                  key: _formKey,
                                  child: Column(
                                    children: [
                                      AuthField(
                                        label: 'Email',
                                        hint: 'you@email.com',
                                        controller: _emailController,
                                        keyboardType: TextInputType.emailAddress,
                                        autofillHints: const [AutofillHints.email],
                                        validator: (v) =>
                                        (v == null || v.isEmpty) ? 'Please enter your password' : null,
                                      ),
                                      const SizedBox(height: 18),
                                      AuthField(
                                        label: 'Password',
                                        hint: '••••••••',
                                        controller: _passwordController,
                                        isPassword: true,
                                        textInputAction: TextInputAction.done,
                                        autofillHints: const [
                                          AutofillHints.password,
                                        ],
                                        onSubmitted: _submit,
                                        validator: (v) {
                                          if (v == null || v.isEmpty) {
                                            return 'Please enter your password';
                                          }
                                          if (v.length < 6) {
                                            return 'At least 6 characters';
                                          }
                                          return null;
                                        },
                                      ),
                                    ],
                                  ),
                                ),   // конец Form
                                const SizedBox(height: 12),
                                Align(
                                  alignment: Alignment.centerRight,
                                  child: GestureDetector(
                                    behavior: HitTestBehavior.opaque,
                                    onTap: () => Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) => ForgotPasswordPage(
                                          initialEmail:
                                          _emailController.text.trim(),
                                        ),
                                      ),
                                    ),
                                    child: const Padding(
                                      padding: EdgeInsets.symmetric(vertical: 4),
                                      child: Text(
                                        'Forgot password?',
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                          color: AuthColors.muted,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 16),
                                BlocBuilder<AuthBloc, AuthState>(
                                  builder: (context, state) => AuthPrimaryButton(
                                    label: 'Sign in',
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
                              onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => const RegisterPage(),
                                ),
                              ),
                              child: const Text.rich(
                                TextSpan(
                                  text: 'New here?  ',
                                  style: TextStyle(
                                    color: AuthColors.muted,
                                    fontSize: 14,
                                  ),
                                  children: [
                                    TextSpan(
                                      text: 'Create account',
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