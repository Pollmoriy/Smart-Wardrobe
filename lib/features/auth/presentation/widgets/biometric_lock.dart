import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mm/core/security/biometric_service.dart';
import 'package:mm/features/auth/presentation/bloc/auth_bloc/auth_bloc.dart';
import 'package:mm/features/auth/presentation/widgets/auth_widgets.dart';

class BiometricLockOverlay extends StatefulWidget {
  final Widget child;
  const BiometricLockOverlay({super.key, required this.child});

  @override
  State<BiometricLockOverlay> createState() => _BiometricLockOverlayState();
}

class _BiometricLockOverlayState extends State<BiometricLockOverlay>
    with WidgetsBindingObserver {
  static const _grace = Duration(seconds: 60);

  final _service = BiometricService.instance;
  DateTime? _pausedAt;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _service.addListener(_onChange);
    if (_service.locked) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _service.unlock());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _service.removeListener(_onChange);
    super.dispose();
  }

  void _onChange() {
    if (mounted) setState(() {});
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // The system biometric dialog can trigger lifecycle events itself.
    if (_service.busy) return;

    if (state == AppLifecycleState.paused) {
      _pausedAt = DateTime.now();
    } else if (state == AppLifecycleState.resumed) {
      final at = _pausedAt;
      _pausedAt = null;
      if (at != null && DateTime.now().difference(at) > _grace) {
        _service.lock();
        if (_service.locked) _service.unlock();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        widget.child,
        if (_service.locked) const Positioned.fill(child: BiometricLockScreen()),
      ],
    );
  }
}

class BiometricLockScreen extends StatelessWidget {
  const BiometricLockScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AuthColors.base,
      body: AuthBackdrop(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(
              children: [
                const Spacer(),
                const AuthHero(compact: true),
                const AuthWordmark(),
                const SizedBox(height: 24),
                GlassPanel(
                  padding: const EdgeInsets.fromLTRB(24, 28, 24, 28),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Locked.',
                        style: AuthText.headline.copyWith(fontSize: 34),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Use your fingerprint or face to open your closet.',
                        style: AuthText.subtitle,
                      ),
                      const SizedBox(height: 28),
                      AuthPrimaryButton(
                        label: 'Unlock',
                        loading: false,
                        onPressed: () => BiometricService.instance.unlock(),
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 24),
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () =>
                        context.read<AuthBloc>().add(AuthLogoutRequested()),
                    child: const Text(
                      'Sign out and use password',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AuthColors.ink,
                        decoration: TextDecoration.underline,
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