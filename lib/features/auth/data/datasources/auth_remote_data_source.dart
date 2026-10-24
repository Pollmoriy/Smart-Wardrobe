import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:mm/features/auth/data/models/user_model.dart';
import 'package:mm/core/errors/auth_exceptions.dart';
import 'package:mm/features/auth/domain/entities/otp_purpose.dart';

abstract class AuthRemoteDataSource {
  Future<UserModel> loginWithEmail(String email, String password);
  Future<UserModel> registerWithEmail(
      String email,
      String password,
      String name,
      );
  Future<void> logout();
  Future<UserModel?> getCurrentUser();
  Future<void> sendOtp(String email, OtpPurpose purpose);
  Future<void> verifyOtp(String email, String code, OtpPurpose purpose);
  Future<void> updatePassword(String newPassword);
}

class AuthRemoteDataSourceImpl implements AuthRemoteDataSource {
  final SupabaseClient supabaseClient;

  AuthRemoteDataSourceImpl({required this.supabaseClient});

  Future<bool> _fetchOnboardingCompleted(String userId) async {
    try {
      final row = await supabaseClient
          .from('users')
          .select('onboarding_completed')
          .eq('id', userId)
          .maybeSingle();
      return row?['onboarding_completed'] ?? false;
    } catch (e) {
      debugPrint('AuthDataSource: onboarding flag fetch failed - $e');
      return false;
    }
  }

  @override
  Future<void> sendOtp(String email, OtpPurpose purpose) async {
    final auth = supabaseClient.auth;
    switch (purpose) {
      case OtpPurpose.signup:
        await auth.resend(type: OtpType.signup, email: email);
      case OtpPurpose.recovery:
        await auth.resetPasswordForEmail(email);
      case OtpPurpose.login:
        await auth.signInWithOtp(email: email, shouldCreateUser: false);
    }
  }

  @override
  Future<void> verifyOtp(String email, String code, OtpPurpose purpose) async {
    final type = switch (purpose) {
      OtpPurpose.signup => OtpType.signup,
      OtpPurpose.recovery => OtpType.recovery,
      OtpPurpose.login => OtpType.email,
    };
    final response = await supabaseClient.auth
        .verifyOTP(type: type, email: email, token: code)
        .timeout(const Duration(seconds: 30));
    if (response.session == null) {
      throw Exception('Verification failed');
    }
  }

  @override
  Future<void> updatePassword(String newPassword) async {
    await supabaseClient.auth.updateUser(UserAttributes(password: newPassword));
  }

  @override
  Future<UserModel> loginWithEmail(String email, String password) async {
    debugPrint('AuthDataSource: Starting login...');
    try {
      final response = await supabaseClient.auth
          .signInWithPassword(email: email, password: password)
          .timeout(const Duration(seconds: 30)
      );

      debugPrint('AuthDataSource: Login response received');

      if (response.user == null) {
        throw Exception('Login failed - no user returned');
      }

      final onboardingCompleted = await _fetchOnboardingCompleted(
        response.user!.id,
      );

      debugPrint(
        'AuthDataSource: Login successful for ${response.user!.id}',
      );
      return UserModel.fromSupabaseUser(
        response.user!,
        onboardingCompleted: onboardingCompleted,
      );
    } on AuthException catch (e) {
      debugPrint('AuthDataSource: Login error - $e');
      if (e.code == 'email_not_confirmed') {
        throw EmailConfirmationRequiredException(email, codeSent: false);
      }
      rethrow;
    } catch (e) {
      debugPrint('AuthDataSource: Login error - $e');
      rethrow;
    }
  }

  @override
  Future<UserModel> registerWithEmail(
      String email,
      String password,
      String name,
      ) async {
    debugPrint('AuthDataSource: Starting registration...');
    try {
      final response = await supabaseClient.auth
          .signUp(email: email, password: password, data: {'name': name})
          .timeout(const Duration(seconds: 30)
      );

      debugPrint('AuthDataSource: Registration response received');

      if (response.user == null) {
        throw Exception('Registration failed - no user returned');
      }
      if (response.user!.identities?.isEmpty ?? false) {
        throw AuthException(
          'User already registered',
          code: 'user_already_exists',
        );
      }

      if (response.session == null) {
        throw EmailConfirmationRequiredException(email, codeSent: true);
      }
      debugPrint(
        'AuthDataSource: Registration successful for ${response.user!.id}',
      );
      return UserModel.fromSupabaseUser(
        response.user!,
        name: name,
        onboardingCompleted: false,
      );
    } catch (e) {
      debugPrint('AuthDataSource: Registration error - $e');
      rethrow;
    }
  }

  @override
  Future<void> logout() async {
    debugPrint('AuthDataSource: Logging out...');
    await supabaseClient.auth.signOut();
    debugPrint('AuthDataSource: Logout complete');
  }

  @override
  Future<UserModel?> getCurrentUser() async {
    final user = supabaseClient.auth.currentUser;
    if (user != null) {
      debugPrint('AuthDataSource: Current user found - ${user.id}');
      final onboardingCompleted = await _fetchOnboardingCompleted(user.id);
      return UserModel.fromSupabaseUser(
        user,
        onboardingCompleted: onboardingCompleted,
      );
    }
    debugPrint('AuthDataSource: No current user');
    return null;
  }
}