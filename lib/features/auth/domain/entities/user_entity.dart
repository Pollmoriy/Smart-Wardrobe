import 'package:equatable/equatable.dart';

class UserEntity extends Equatable {
  final String uid;
  final String email;
  final String? name;
  final String? photoUrl;
  final bool onboardingCompleted;

  const UserEntity({
    required this.uid,
    required this.email,
    this.name,
    this.photoUrl,
    this.onboardingCompleted = false,
  });

  @override
  List<Object?> get props => [uid, email, name, photoUrl, onboardingCompleted];
}