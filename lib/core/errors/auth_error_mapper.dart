import 'dart:async';
import 'dart:io';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Turns any auth-related exception into a short, user-friendly message.
String mapAuthError(Object error) {
  if (error is TimeoutException) {
    return 'The server is taking too long to respond. Please try again.';
  }

  // Must be checked before AuthException (it is a subclass of it).
  if (error is SocketException || error is AuthRetryableFetchException) {
    return 'No internet connection. Please check it and try again.';
  }

  if (error is AuthException) {
    switch (error.code) {
      case 'invalid_credentials':
        return 'Incorrect email or password.';
      case 'user_already_exists':
      case 'email_exists':
        return 'An account with this email already exists.';
      case 'weak_password':
        return 'This password is too weak. Try a longer one.';
      case 'email_not_confirmed':
        return 'Please confirm your email first. Check your inbox.';
      case 'over_request_rate_limit':
      case 'over_email_send_rate_limit':
        return 'Too many attempts. Please wait a bit and try again.';
      case 'signup_disabled':
        return 'Sign-ups are currently disabled.';
      case 'otp_expired':
        return 'This code is invalid or has expired. Request a new one.';
      case 'otp_disabled':
      case 'user_not_found':
        return 'No account found with this email.';
      case 'same_password':
        return 'The new password must be different from the old one.';
    }

    // Fallback for older server responses without a `code`.
    final msg = error.message.toLowerCase();
    if (msg.contains('invalid login credentials')) {
      return 'Incorrect email or password.';
    }
    if (msg.contains('already registered')) {
      return 'An account with this email already exists.';
    }
    if (msg.contains('email not confirmed')) {
      return 'Please confirm your email first. Check your inbox.';
    }
    if (msg.contains('rate limit')) {
      return 'Too many attempts. Please wait a bit and try again.';
    }
    if (msg.contains('expired or is invalid')) {
      return 'This code is invalid or has expired. Request a new one.';
    }
  }

  return 'Something went wrong. Please try again.';
}