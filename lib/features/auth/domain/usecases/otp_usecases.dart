import 'package:dartz/dartz.dart';
import 'package:mm/core/errors/failure.dart';
import 'package:mm/features/auth/domain/entities/otp_purpose.dart';
import 'package:mm/features/auth/domain/repositories/auth_repository.dart';

class SendOtpUsecase {
  final AuthRepository repository;
  SendOtpUsecase({required this.repository});

  Future<Either<Failure, Unit>> call(String email, OtpPurpose purpose) =>
      repository.sendOtp(email, purpose);
}

class VerifyOtpUsecase {
  final AuthRepository repository;
  VerifyOtpUsecase({required this.repository});

  Future<Either<Failure, Unit>> call(
      String email,
      String code,
      OtpPurpose purpose,
      ) => repository.verifyOtp(email, code, purpose);
}

class UpdatePasswordUsecase {
  final AuthRepository repository;
  UpdatePasswordUsecase({required this.repository});

  Future<Either<Failure, Unit>> call(String newPassword) =>
      repository.updatePassword(newPassword);
}