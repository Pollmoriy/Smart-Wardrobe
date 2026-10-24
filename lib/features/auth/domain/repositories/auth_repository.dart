import 'package:dartz/dartz.dart';
import 'package:mm/core/errors/failure.dart';
import 'package:mm/features/auth/domain/entities/user_entity.dart';
import 'package:mm/features/auth/domain/entities/otp_purpose.dart';

abstract class AuthRepository {
  Future<Either<Failure, UserEntity>> loginWithEmail(
    String email,
    String password,
  );
  Future<Either<Failure, UserEntity>> registerWithEmail(
    String email,
    String password,
    String name,
  );
  Future<void> logout();
  Future<UserEntity?> getCurrentUser();
  Future<Either<Failure, Unit>> sendOtp(String email, OtpPurpose purpose);
  Future<Either<Failure, Unit>> verifyOtp(
      String email,
      String code,
      OtpPurpose purpose,
      );
  Future<Either<Failure, Unit>> updatePassword(String newPassword);
}
