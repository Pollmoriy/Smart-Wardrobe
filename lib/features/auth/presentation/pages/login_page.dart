import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mm/core/theme/app_theme.dart';
import 'package:mm/core/widgets/decorative.dart';
import 'package:mm/features/auth/presentation/bloc/auth_bloc/auth_bloc.dart';
import 'package:mm/features/auth/presentation/pages/register_page.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _obscurePassword = true;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      body: BlocListener<AuthBloc, AuthState>(
        listener: (context, state) {
          if (state is AuthError) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.message),
                backgroundColor: AppTheme.secondaryColor,
                behavior: SnackBarBehavior.floating,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            );
          }
        },
        child: SafeArea(
          child: SingleChildScrollView(
            child: Column(
              children: [
                const SizedBox(height: 24),
                const _BrandHeader(),
                const SizedBox(height: 24),
                const LaceTrim(bumpSize: 16, color: Colors.white),
                Container(
                  width: double.infinity,
                  color: Colors.white,
                  padding: const EdgeInsets.fromLTRB(24, 32, 24, 40),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "Welcome\nback",
                        style: Theme.of(context).textTheme.displayLarge,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        "Sign in to continue to your wardrobe",
                        style: TextStyle(
                          fontSize: 15,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 32),
                      Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildLabel("Email"),
                            const SizedBox(height: 8),
                            TextFormField(
                              controller: _emailController,
                              keyboardType: TextInputType.emailAddress,
                              style: TextStyle(
                                fontSize: 16,
                                color: AppTheme.textPrimary,
                              ),
                              decoration: const InputDecoration(
                                hintText: "your@email.com",
                              ),
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return "Please enter your email";
                                }
                                if (!value.contains('@')) {
                                  return "Please enter a valid email";
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 22),
                            _buildLabel("Password"),
                            const SizedBox(height: 8),
                            TextFormField(
                              controller: _passwordController,
                              obscureText: _obscurePassword,
                              style: TextStyle(
                                fontSize: 16,
                                color: AppTheme.textPrimary,
                              ),
                              decoration: InputDecoration(
                                hintText: "••••••••",
                                suffixIcon: IconButton(
                                  icon: Icon(
                                    _obscurePassword
                                        ? Icons.visibility_off_outlined
                                        : Icons.visibility_outlined,
                                    color: AppTheme.textLight,
                                    size: 20,
                                  ),
                                  onPressed: () {
                                    setState(() {
                                      _obscurePassword = !_obscurePassword;
                                    });
                                  },
                                ),
                              ),
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return "Please enter your password";
                                } else if (value.length < 6) {
                                  return "Password must be at least 6 characters";
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 36),
                            BlocBuilder<AuthBloc, AuthState>(
                              builder: (context, state) {
                                final isLoading = state is AuthLoading;
                                return SizedBox(
                                  width: double.infinity,
                                  height: 56,
                                  child: ElevatedButton(
                                    onPressed: isLoading
                                        ? null
                                        : () {
                                      if (_formKey.currentState!
                                          .validate()) {
                                        context.read<AuthBloc>().add(
                                          AuthLoginRequested(
                                            email: _emailController.text
                                                .trim(),
                                            password:
                                            _passwordController.text
                                                .trim(),
                                          ),
                                        );
                                      }
                                    },
                                    child: isLoading
                                        ? const SizedBox(
                                      height: 20,
                                      width: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                        : const Text(
                                      "Sign In",
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w600,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 28),
                      Center(
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              "New here? ",
                              style: TextStyle(
                                color: AppTheme.textSecondary,
                                fontSize: 14,
                              ),
                            ),
                            GestureDetector(
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) =>
                                    const RegisterPage(),
                                  ),
                                );
                              },
                              child: Text(
                                "Create account",
                                style: TextStyle(
                                  color: AppTheme.secondaryColor,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 14,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLabel(String text) {
    return Text(
      text,
      style: TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: AppTheme.textSecondary,
        letterSpacing: 0.5,
      ),
    );
  }
}

/// Pink header: logo on a dashed ring backdrop, surrounded by a scatter of
/// sparkles/stars, plus the app name and tagline.
class _BrandHeader extends StatelessWidget {
  const _BrandHeader();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SizedBox(
          height: 190,
          child: Stack(
            alignment: Alignment.center,
            clipBehavior: Clip.none,
            children: [
              DashedRing(
                size: 150,
                color: AppTheme.primaryColor.withValues(alpha: 0.45),
              ),
              const _WardrobeMark(),
              const Positioned(
                top: 8,
                left: 30,
                child: _Sparkle(icon: Icons.auto_awesome_rounded, size: 20),
              ),
              const Positioned(
                top: 30,
                right: 20,
                child: _Sparkle(icon: Icons.star_rounded, size: 14),
              ),
              const Positioned(
                bottom: 26,
                left: 12,
                child: _Sparkle(icon: Icons.star_rounded, size: 11),
              ),
              const Positioned(
                bottom: 10,
                right: 34,
                child: _Sparkle(icon: Icons.auto_awesome_rounded, size: 16),
              ),
              const Positioned(
                top: 60,
                left: -4,
                child: _Sparkle(icon: Icons.star_rounded, size: 9),
              ),
              const Positioned(
                bottom: 54,
                right: -6,
                child: _Sparkle(icon: Icons.star_rounded, size: 10),
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        Text("Smart Wardrobe", style: Theme.of(context).textTheme.displayMedium),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
          decoration: BoxDecoration(
            color: AppTheme.inkColor,
            borderRadius: BorderRadius.circular(20),
          ),
          child: const Text(
            "your closet, styled by AI",
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: Colors.white,
              letterSpacing: 0.6,
            ),
          ),
        ),
      ],
    );
  }
}

class _Sparkle extends StatelessWidget {
  final IconData icon;
  final double size;
  const _Sparkle({required this.icon, required this.size});

  @override
  Widget build(BuildContext context) {
    return Icon(icon, size: size, color: AppTheme.secondaryColor.withValues(alpha: 0.7));
  }
}

class _WardrobeMark extends StatelessWidget {
  const _WardrobeMark();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 104,
      height: 104,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(30),
        boxShadow: [
          BoxShadow(
            color: AppTheme.inkColor.withValues(alpha: 0.12),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      padding: EdgeInsets.zero,
      child: Image.asset(
        'lib/core/assets/logo_wardrobe.png',
        fit: BoxFit.cover,
        errorBuilder: (context, error, stack) =>
            CustomPaint(painter: _WardrobePainter()),
      ),
    );
  }
}

/// Simple hand-drawn wardrobe silhouette, used until the real logo is added.
class _WardrobePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final outline = Paint()
      ..color = AppTheme.secondaryColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;

    final body = RRect.fromRectAndRadius(
      Rect.fromLTWH(4, 2, size.width - 8, size.height - 6),
      const Radius.circular(6),
    );
    canvas.drawRRect(body, outline);

    canvas.drawLine(
      Offset(size.width / 2, 4),
      Offset(size.width / 2, size.height - 6),
      outline,
    );

    final knobPaint = Paint()..color = AppTheme.secondaryColor;
    canvas.drawCircle(
      Offset(size.width / 2 - 6, size.height / 2),
      2.2,
      knobPaint,
    );
    canvas.drawCircle(
      Offset(size.width / 2 + 6, size.height / 2),
      2.2,
      knobPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _WardrobePainter oldDelegate) => false;
}