import 'package:dartz/dartz.dart';
import 'package:mm/core/errors/failure.dart';
import 'package:mm/features/auth/data/datasources/auth_remote_data_source.dart';
import 'package:mm/features/auth/domain/entities/user_entity.dart';
import 'package:mm/features/auth/domain/repositories/auth_repository.dart';
import 'package:flutter/foundation.dart';
import 'package:mm/core/errors/auth_error_mapper.dart';
import 'package:mm/core/errors/auth_exceptions.dart';
import 'package:mm/core/errors/auth_failures.dart';
import 'package:mm/features/auth/domain/entities/otp_purpose.dart';

class AuthRepositoryImpl implements AuthRepository {
  final AuthRemoteDataSource remoteDataSource;

  AuthRepositoryImpl({required this.remoteDataSource});

  @override
  Future<UserEntity?> getCurrentUser() async {
    try {
      return await remoteDataSource.getCurrentUser();
    } catch (e) {
      return null;
    }
  }

  @override
  Future<Either<Failure, Unit>> sendOtp(
      String email,
      OtpPurpose purpose,
      ) async {
    try {
      await remoteDataSource.sendOtp(email, purpose);
      return const Right(unit);
    } catch (e) {
      debugPrint('AuthRepository: sendOtp error - $e');
      return Left(ServerFailure(mapAuthError(e)));
    }
  }

  @override
  Future<Either<Failure, Unit>> verifyOtp(
      String email,
      String code,
      OtpPurpose purpose,
      ) async {
    try {
      await remoteDataSource.verifyOtp(email, code, purpose);
      return const Right(unit);
    } catch (e) {
      debugPrint('AuthRepository: verifyOtp error - $e');
      return Left(ServerFailure(mapAuthError(e)));
    }
  }

  @override
  Future<Either<Failure, Unit>> updatePassword(String newPassword) async {
    try {
      await remoteDataSource.updatePassword(newPassword);
      return const Right(unit);
    } catch (e) {
      debugPrint('AuthRepository: updatePassword error - $e');
      return Left(ServerFailure(mapAuthError(e)));
    }
  }

  @override
  Future<Either<Failure, UserEntity>> loginWithEmail(
    String email,
    String password,
  ) async {
    try {
      final user = await remoteDataSource.loginWithEmail(email, password);
      return Right(user);
    } on EmailConfirmationRequiredException catch (e) {
      return Left(
        EmailConfirmationRequiredFailure(e.email, codeSent: e.codeSent),
      );
    } catch (e) {
      debugPrint('AuthRepository: login error - $e');
      return Left(ServerFailure(mapAuthError(e)));
    }
  }

  @override
  Future<void> logout() async {
    await remoteDataSource.logout();
  }

  @override
  Future<Either<Failure, UserEntity>> registerWithEmail(
    String email,
    String password,
    String name,
  ) async {
    try {
      final user = await remoteDataSource.registerWithEmail(
        email,
        password,
        name,
      );
      return Right(user);
    } on EmailConfirmationRequiredException catch (e) {
      return Left(
        EmailConfirmationRequiredFailure(e.email, codeSent: e.codeSent),
      );
    } catch (e) {
      debugPrint('AuthRepository: register error - $e');
      return Left(ServerFailure(mapAuthError(e)));
    }
  }
}
