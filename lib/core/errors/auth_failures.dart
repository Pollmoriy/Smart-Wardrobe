import 'package:mm/core/errors/failure.dart';

class EmailConfirmationRequiredFailure extends ServerFailure {
  final String email;
  final bool codeSent;

  EmailConfirmationRequiredFailure(this.email, {required this.codeSent})
      : super('Please confirm your email to continue.');
}