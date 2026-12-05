/// Thrown when the account exists but its email is not confirmed yet.
class EmailConfirmationRequiredException implements Exception {
  final String email;

  /// true if Supabase has already emailed a code (right after sign up).
  final bool codeSent;

  EmailConfirmationRequiredException(this.email, {required this.codeSent});
}