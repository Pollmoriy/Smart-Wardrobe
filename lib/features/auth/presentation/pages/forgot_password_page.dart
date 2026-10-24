import 'package:flutter/material.dart';
import 'package:mm/features/auth/domain/entities/otp_purpose.dart';
import 'package:mm/features/auth/domain/usecases/otp_usecases.dart';
import 'package:mm/features/auth/presentation/pages/otp_page.dart';
import 'package:mm/features/auth/presentation/widgets/auth_widgets.dart';
import 'package:mm/injection_container.dart'; // adjust path / `sl` name

class ForgotPasswordPage extends StatefulWidget {
  final String initialEmail;
  const ForgotPasswordPage({super.key, this.initialEmail = ''});

  @override
  State<ForgotPasswordPage> createState() => _ForgotPasswordPageState();
}

class _ForgotPasswordPageState extends State<ForgotPasswordPage> {
  late final _emailController =
  TextEditingController(text: widget.initialEmail);
  final _formKey = GlobalKey<FormState>();
  bool _loading = false;

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    final email = _emailController.text.trim();
    setState(() => _loading = true);
    final result = await sl<SendOtpUsecase>()(email, OtpPurpose.recovery);
    if (!mounted) return;
    setState(() => _loading = false);

    result.fold(
          (failure) => showAuthError(context, failure.message),
          (_) => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => OtpPage(email: email, purpose: OtpPurpose.recovery),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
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
                          'Forgot password?',
                          style: AuthText.headline.copyWith(fontSize: 34),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Enter your email and we\'ll send you a 6-digit code.',
                          style: AuthText.subtitle,
                        ),
                        const SizedBox(height: 26),
                        Form(
                          key: _formKey,
                          child: AuthField(
                            label: 'Email',
                            hint: 'you@email.com',
                            controller: _emailController,
                            keyboardType: TextInputType.emailAddress,
                            textInputAction: TextInputAction.done,
                            autofillHints: const [AutofillHints.email],
                            onSubmitted: _submit,
                            validator: (v) {
                              final value = v?.trim() ?? '';
                              if (value.isEmpty) return 'Please enter your email';
                              if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
                                  .hasMatch(value)) {
                                return 'Please enter a valid email';
                              }
                              return null;
                            },
                          ),
                        ),
                        const SizedBox(height: 28),
                        AuthPrimaryButton(
                          label: 'Send code',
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
    );
  }
}