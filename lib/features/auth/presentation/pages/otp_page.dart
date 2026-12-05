import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mm/features/auth/domain/entities/otp_purpose.dart';
import 'package:mm/features/auth/domain/usecases/otp_usecases.dart';
import 'package:mm/features/auth/presentation/bloc/auth_bloc/auth_bloc.dart';
import 'package:mm/features/auth/presentation/widgets/auth_widgets.dart';
import 'package:mm/injection_container.dart'; // adjust path / `sl` name
import 'package:mm/features/auth/presentation/pages/new_password_page.dart';

class OtpPage extends StatefulWidget {
  final String email;
  final OtpPurpose purpose;

  /// true -> send a fresh code as soon as the page opens
  /// (when no email has been sent yet).
  final bool sendOnOpen;

  const OtpPage({
    super.key,
    required this.email,
    required this.purpose,
    this.sendOnOpen = false,
  });

  @override
  State<OtpPage> createState() => _OtpPageState();
}

class _OtpPageState extends State<OtpPage> {
  final _codeController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  Timer? _timer;
  int _cooldown = 0;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    if (widget.sendOnOpen) {
      _send();
    } else {
      _startCooldown();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _codeController.dispose();
    super.dispose();
  }

  void _startCooldown() {
    _timer?.cancel();
    _cooldown = 60;
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      setState(() => _cooldown--);
      if (_cooldown <= 0) t.cancel();
    });
  }

  Future<void> _send() async {
    final result = await sl<SendOtpUsecase>()(widget.email, widget.purpose);
    if (!mounted) return;
    result.fold(
          (failure) => showAuthError(context, failure.message),
          (_) => setState(_startCooldown),
    );
  }

  Future<void> _verify() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);

    final result = await sl<VerifyOtpUsecase>()(
      widget.email,
      _codeController.text.trim(),
      widget.purpose,
    );
    if (!mounted) return;

    result.fold(
          (failure) {
        setState(() => _loading = false);
        showAuthError(context, failure.message);
      },
          (_) {
        if (widget.purpose == OtpPurpose.recovery) {
          // Code is valid: let the user choose a new password.
          setState(() => _loading = false);
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const NewPasswordPage()),
          );
        } else {

          context.read<AuthBloc>().add(AuthCheckRequested());
        }
      },
    );
  }

  String get _title => switch (widget.purpose) {
    OtpPurpose.signup => 'Confirm your email.',
    OtpPurpose.login => 'Check your inbox.',
    OtpPurpose.recovery => 'Reset password.',
  };

  String get _button => switch (widget.purpose) {
    OtpPurpose.signup => 'Confirm',
    OtpPurpose.login => 'Sign in',
    OtpPurpose.recovery => 'Continue',
  };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AuthColors.base,
      body: BlocListener<AuthBloc, AuthState>(
        listener: (context, state) {
          if (state is AuthAuthenticated) {
            Navigator.of(context).popUntil((route) => route.isFirst);
          }
        },
        child: AuthBackdrop(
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
                            _title,
                            style: AuthText.headline.copyWith(fontSize: 34),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            widget.purpose == OtpPurpose.recovery
                                ? 'If an account exists for ${widget.email}, we sent a 6-digit code.'
                                : 'We sent a 6-digit code to ${widget.email}.',
                            style: AuthText.subtitle,
                          ),
                          const SizedBox(height: 26),
                          Form(
                            key: _formKey,
                            child: AuthField(
                              label: 'Code',
                              hint: '123456',
                              controller: _codeController,
                              keyboardType: TextInputType.number,
                              textInputAction: TextInputAction.done,
                              onSubmitted: _verify,
                              autofillHints: const [AutofillHints.oneTimeCode],
                              validator: (v) =>
                              RegExp(r'^\d{6}$').hasMatch(v?.trim() ?? '')
                                  ? null
                                  : 'Enter the 6-digit code',
                            ),
                          ),
                          const SizedBox(height: 28),
                          AuthPrimaryButton(
                            label: _button,
                            loading: _loading,
                            onPressed: _verify,
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 24),
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: _cooldown > 0 ? null : _send,
                        child: Text(
                          _cooldown > 0
                              ? 'Resend code in ${_cooldown}s'
                              : 'Resend code',
                          style: TextStyle(
                            fontSize: 14,
                            color: _cooldown > 0
                                ? AuthColors.muted
                                : AuthColors.ink,
                            fontWeight: _cooldown > 0
                                ? FontWeight.w400
                                : FontWeight.w700,
                            decoration: _cooldown > 0
                                ? TextDecoration.none
                                : TextDecoration.underline,
                          ),
                        ),
                      ),
                    ),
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