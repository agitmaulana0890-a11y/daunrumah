import 'package:dartz/dartz.dart';

import '../../../../core/error/failures.dart';
import '../entities/user_entity.dart';

abstract class AuthRepository {
  /// Pulihkan sesi jika Firebase masih login. Right(null) = belum login.
  Future<Either<Failure, UserEntity?>> restoreSession();
  Future<Either<Failure, UserEntity>> loginEmail(String email, String password);
  Future<Either<Failure, UserEntity>> loginGoogle();
  Future<Either<Failure, UserEntity>> register(RegisterParams params);
  Future<Either<Failure, Unit>> logout();
}
