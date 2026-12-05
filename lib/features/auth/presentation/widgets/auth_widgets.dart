import 'dart:ui';
import 'package:flutter/material.dart';
import 'dart:math' as math;

class AuthColors {
  static const ink = Color(0xFF111111);
  static const muted = Color(0xFF7C7A86);
  static const error = Color(0xFFD33A3A);
  static const base = Color(0xFFF6F3F9);

  // Background blobs / glows
  static const lilac = Color(0xFFCDBBFF);
  static const pink = Color(0xFFFFB9DB);
  static const sky = Color(0xFFB5E3FF);
  static const peach = Color(0xFFFFD2BA);
  static const violetGlow = Color(0xFF8B6CFF);
  static const pinkGlow = Color(0xFFFF6FB5);
}

class AuthText {
  static const headline = TextStyle(
    fontFamily: 'serif',
    fontSize: 42,
    height: 1.05,
    fontWeight: FontWeight.w500,
    letterSpacing: -0.8,
    color: AuthColors.ink,
  );
  static const subtitle = TextStyle(
    fontSize: 15,
    height: 1.4,
    color: AuthColors.muted,
  );
}

void showAuthError(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(message, style: const TextStyle(color: Colors.white)),
        backgroundColor: AuthColors.ink,
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    );
}

/// Animated "aurora" background: soft colored blobs drifting slowly.
class AuthBackdrop extends StatefulWidget {
  final Widget child;
  const AuthBackdrop({super.key, required this.child});

  @override
  State<AuthBackdrop> createState() => _AuthBackdropState();
}

class _AuthBackdropState extends State<AuthBackdrop>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 12),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Widget _blob(Color color, double size) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [color.withValues(alpha: 0.9), color.withValues(alpha: 0)],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        const Positioned.fill(child: ColoredBox(color: AuthColors.base)),
        Positioned.fill(
          child: AnimatedBuilder(
            animation: _c,
            builder: (context, _) {
              final t = Curves.easeInOut.transform(_c.value);
              return Stack(
                clipBehavior: Clip.hardEdge,
                children: [
                  Positioned(
                    top: -80 + 40 * t,
                    left: -100 + 30 * t,
                    child: _blob(AuthColors.lilac, 400),
                  ),
                  Positioned(
                    top: 140 - 30 * t,
                    right: -150,
                    child: _blob(AuthColors.pink, 340),
                  ),
                  Positioned(
                    bottom: -110 + 40 * t,
                    left: -70,
                    child: _blob(AuthColors.sky, 380),
                  ),
                  Positioned(
                    bottom: 60,
                    right: -130 + 30 * t,
                    child: _blob(AuthColors.peach, 300),
                  ),
                ],
              );
            },
          ),
        ),
        widget.child,
      ],
    );
  }
}

/// Frosted glass surface (blur + translucent gradient + white rim + soft shadow).
class GlassPanel extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final double blur;

  const GlassPanel({
    super.key,
    required this.child,
    this.padding = EdgeInsets.zero,
    this.radius = 32,
    this.blur = 22,
  });

  @override
  Widget build(BuildContext context) {
    final r = BorderRadius.circular(radius);
    return Container(
      decoration: BoxDecoration(
        borderRadius: r,
        boxShadow: const [
          BoxShadow(
            color: Color(0x225B3FA0),
            blurRadius: 40,
            offset: Offset(0, 18),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: r,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
          child: Container(
            padding: padding,
            decoration: BoxDecoration(
              borderRadius: r,
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Colors.white.withValues(alpha: 0.78),
                  Colors.white.withValues(alpha: 0.38),
                ],
              ),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.9),
                width: 1.2,
              ),
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}

/// Logo in a big glass tile with glass tiles floating around it.
class AuthHero extends StatefulWidget {
  final bool compact;
  const AuthHero({super.key, this.compact = false});

  @override
  State<AuthHero> createState() => _AuthHeroState();
}

class _AuthHeroState extends State<AuthHero>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 6),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  // Smooth -1..1 wave, shifted by [phase] so tiles don't move in sync.
  double _wave(double phase) =>
      math.sin(2 * math.pi * (_c.value + phase));

  Widget _floating({
    required IconData icon,
    required double size,
    required double tilt,
    required double phase,
    double amplitude = 7,
  }) {
    final w = _wave(phase);
    return Transform.translate(
      offset: Offset(0, w * amplitude),
      child: Transform.rotate(
        angle: tilt + w * 0.05,
        child: SizedBox(
          width: size,
          height: size,
          child: GlassPanel(
            radius: size * 0.34,
            blur: 12,
            child: Center(
              child: Icon(icon, size: size * 0.46, color: AuthColors.ink),
            ),
          ),
        ),
      ),
    );
  }

  Widget _twinkle(double size, double phase) {
    final v = (_wave(phase) + 1) / 2; // 0..1
    return Opacity(
      opacity: 0.25 + 0.75 * v,
      child: Transform.scale(
        scale: 0.7 + 0.5 * v,
        child: Icon(
          Icons.auto_awesome_rounded,
          size: size,
          color: AuthColors.violetGlow,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final compact = widget.compact;
    final logoSize = compact ? 88.0 : 116.0;
    final height = compact ? 130.0 : 250.0;

    return SizedBox(
      width: double.infinity, // important: Stack gets the full screen width
      height: height,
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) {
          return LayoutBuilder(
            builder: (context, box) {
              final w = box.maxWidth;
              return Stack(
                clipBehavior: Clip.none,
                children: [
                  // Logo in the center
                  Center(
                    child: Transform.translate(
                      offset: Offset(0, _wave(0.0) * 4),
                      child: SizedBox(
                        width: logoSize,
                        height: logoSize,
                        child: GlassPanel(
                          radius: logoSize * 0.3,
                          padding: const EdgeInsets.all(8),
                          child: ClipRRect(
                            borderRadius:
                            BorderRadius.circular(logoSize * 0.22),
                            child: Image.asset(
                              'lib/core/assets/logo_wardrobe.png',
                              fit: BoxFit.cover,
                              errorBuilder: (context, error, stack) =>
                              const Icon(
                                Icons.checkroom_rounded,
                                size: 44,
                                color: AuthColors.ink,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),

                  // Floating tiles spread around the logo
                  Positioned(
                    left: w * 0.05,
                    top: compact ? 14 : 30,
                    child: _floating(
                      icon: Icons.checkroom_rounded,
                      size: compact ? 46 : 58,
                      tilt: -0.22,
                      phase: 0.0,
                    ),
                  ),
                  Positioned(
                    right: w * 0.07,
                    top: compact ? 4 : 6,
                    child: _floating(
                      icon: Icons.auto_awesome_rounded,
                      size: compact ? 40 : 46,
                      tilt: 0.24,
                      phase: 0.33,
                    ),
                  ),
                  if (!compact) ...[
                    Positioned(
                      left: w * 0.12,
                      bottom: 18,
                      child: _floating(
                        icon: Icons.diamond_outlined,
                        size: 44,
                        tilt: 0.16,
                        phase: 0.66,
                      ),
                    ),
                    Positioned(
                      right: w * 0.05,
                      bottom: 34,
                      child: _floating(
                        icon: Icons.shopping_bag_outlined,
                        size: 52,
                        tilt: -0.18,
                        phase: 0.15,
                      ),
                    ),
                    // Tiny twinkling sparkles
                    Positioned(
                      left: w * 0.34,
                      top: 6,
                      child: _twinkle(14, 0.1),
                    ),
                    Positioned(
                      right: w * 0.30,
                      bottom: 6,
                      child: _twinkle(12, 0.5),
                    ),
                    Positioned(
                      left: w * 0.03,
                      top: 130,
                      child: _twinkle(10, 0.8),
                    ),
                  ],
                ],
              );
            },
          );
        },
      ),
    );
  }
}

class AuthGlassIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const AuthGlassIconButton({super.key, required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: 46,
        height: 46,
        child: GlassPanel(
          radius: 23,
          blur: 12,
          child: Center(child: Icon(icon, size: 20, color: AuthColors.ink)),
        ),
      ),
    );
  }
}

/// Wordmark: spaced uppercase serif, like a fashion magazine masthead.
class AuthWordmark extends StatelessWidget {
  const AuthWordmark({super.key});

  @override
  Widget build(BuildContext context) {
    return const Text(
      'SMART WARDROBE',
      style: TextStyle(
        fontFamily: 'serif',
        fontSize: 14,
        fontWeight: FontWeight.w600,
        letterSpacing: 4,
        color: AuthColors.ink,
      ),
    );
  }
}

/// Soft entrance animation for the whole screen body.
class AuthFadeIn extends StatelessWidget {
  final Widget child;
  const AuthFadeIn({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 650),
      curve: Curves.easeOutCubic,
      builder: (context, t, child) => Opacity(
        opacity: t,
        child: Transform.translate(
          offset: Offset(0, 20 * (1 - t)),
          child: child,
        ),
      ),
      child: child,
    );
  }
}

class AuthField extends StatefulWidget {
  final String label;
  final String hint;
  final TextEditingController controller;
  final String? Function(String?)? validator;
  final TextInputType? keyboardType;
  final bool isPassword;
  final TextInputAction textInputAction;
  final VoidCallback? onSubmitted;
  final Iterable<String>? autofillHints;

  const AuthField({
    super.key,
    required this.label,
    required this.hint,
    required this.controller,
    this.validator,
    this.keyboardType,
    this.isPassword = false,
    this.textInputAction = TextInputAction.next,
    this.onSubmitted,
    this.autofillHints,
  });

  @override
  State<AuthField> createState() => _AuthFieldState();
}

class _AuthFieldState extends State<AuthField> {
  late bool _obscure = widget.isPassword;

  OutlineInputBorder _border(Color color, [double width = 1]) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: BorderSide(color: color, width: width),
      );

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          widget.label.toUpperCase(),
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            letterSpacing: 1.2,
            color: AuthColors.muted,
          ),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: widget.controller,
          obscureText: _obscure,
          keyboardType: widget.keyboardType,
          textInputAction: widget.textInputAction,
          autofillHints: widget.autofillHints,
          onFieldSubmitted: (_) => widget.onSubmitted?.call(),
          validator: widget.validator,
          cursorColor: AuthColors.ink,
          style: const TextStyle(fontSize: 16, color: AuthColors.ink),
          decoration: InputDecoration(
            hintText: widget.hint,
            hintStyle: TextStyle(color: AuthColors.muted.withValues(alpha: 0.65)),
            filled: true,
            fillColor: Colors.white.withValues(alpha: 0.7),
            contentPadding:
            const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
            border: _border(Colors.white),
            enabledBorder: _border(Colors.white.withValues(alpha: 0.95)),
            focusedBorder: _border(AuthColors.ink, 1.3),
            errorBorder: _border(AuthColors.error),
            focusedErrorBorder: _border(AuthColors.error, 1.3),
            errorStyle: const TextStyle(color: AuthColors.error, fontSize: 12),
            suffixIcon: widget.isPassword
                ? IconButton(
              splashRadius: 20,
              icon: Icon(
                _obscure
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined,
                size: 20,
                color: AuthColors.muted,
              ),
              onPressed: () => setState(() => _obscure = !_obscure),
            )
                : null,
          ),
        ),
      ],
    );
  }
}

/// Glossy black "liquid glass" button with a colored glow underneath.
class AuthPrimaryButton extends StatelessWidget {
  final String label;
  final bool loading;
  final VoidCallback onPressed;

  const AuthPrimaryButton({
    super.key,
    required this.label,
    required this.loading,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(30);
    return Opacity(
      opacity: loading ? 0.75 : 1,
      child: Container(
        width: double.infinity,
        height: 60,
        decoration: BoxDecoration(
          borderRadius: radius,
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF34343D), Color(0xFF0B0B0E)],
          ),
          border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
          boxShadow: [
            BoxShadow(
              color: AuthColors.violetGlow.withValues(alpha: 0.45),
              blurRadius: 26,
              offset: const Offset(-8, 14),
            ),
            BoxShadow(
              color: AuthColors.pinkGlow.withValues(alpha: 0.4),
              blurRadius: 26,
              offset: const Offset(8, 14),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: radius,
            onTap: loading ? null : onPressed,
            child: Stack(
              alignment: Alignment.center,
              children: [
                // Glossy highlight on the top edge
                Positioned(
                  top: 2,
                  left: 20,
                  right: 20,
                  height: 22,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.white.withValues(alpha: 0.24),
                          Colors.white.withValues(alpha: 0),
                        ],
                      ),
                    ),
                  ),
                ),
                loading
                    ? const SizedBox(
                  height: 20,
                  width: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
                    : Text(
                  label,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.6,
                    color: Colors.white,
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