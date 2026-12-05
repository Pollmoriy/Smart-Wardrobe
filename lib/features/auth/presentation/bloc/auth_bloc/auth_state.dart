part of 'auth_bloc.dart';

sealed class AuthState extends Equatable {
  const AuthState();

  @override
  List<Object> get props => [];
}

class AuthInitial extends AuthState {}

class AuthLoading extends AuthState {}

class AuthAuthenticated extends AuthState {
  final UserEntity user;
  const AuthAuthenticated({required this.user});
  @override
  List<Object> get props => [user];
}

class AuthUnauthenticated extends AuthState {}

class AuthError extends AuthState {
  final String message;
  const AuthError({required this.message});
  @override
  List<Object> get props => [message];
}

class AuthEmailConfirmationRequired extends AuthState {
  final String email;
  final bool codeSent;
  const AuthEmailConfirmationRequired({
    required this.email,
    required this.codeSent,
  });
  @override
  List<Object> get props => [email, codeSent];
}
