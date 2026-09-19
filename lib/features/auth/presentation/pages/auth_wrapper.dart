import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mm/features/auth/presentation/bloc/auth_bloc/auth_bloc.dart';
import 'package:mm/features/auth/presentation/pages/login_page.dart';
import 'package:mm/features/navigation/presentation/pages/main_shell_page.dart';
import 'package:mm/features/onboarding/presentation/pages/onboarding_flow_page.dart';

class AuthWrapper extends StatefulWidget {
  const AuthWrapper({super.key});

  @override
  State<AuthWrapper> createState() => _AuthWrapperState();
}

class _AuthWrapperState extends State<AuthWrapper> {
  final MainShellPage _homePage = const MainShellPage();
  final LoginPage _loginPage = const LoginPage();
  final OnboardingFlowPage _onboardingPage = const OnboardingFlowPage();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AuthBloc, AuthState>(
      buildWhen: (previous, current) {
        final wasAuthenticated = previous is AuthAuthenticated;
        final isAuthenticated = current is AuthAuthenticated;
        if (wasAuthenticated != isAuthenticated) return true;
        if (wasAuthenticated && isAuthenticated) {
          return (previous as AuthAuthenticated).user.onboardingCompleted !=
              (current as AuthAuthenticated).user.onboardingCompleted;
        }
        return false;
      },
      builder: (context, state) {
        debugPrint("AuthWrapper State: $state");
        if (state is AuthAuthenticated) {
          return state.user.onboardingCompleted
              ? _homePage
              : _onboardingPage;
        }
        return _loginPage;
      },
    );
  }
}