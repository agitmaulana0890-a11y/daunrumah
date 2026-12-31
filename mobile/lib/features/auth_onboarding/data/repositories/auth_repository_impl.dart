import 'package:dartz/dartz.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/error/guard.dart';
import '../../domain/entities/user_entity.dart';
import '../../domain/repositories/auth_repository.dart';
import '../datasources/auth_remote_data_source.dart';

class AuthRepositoryImpl implements AuthRepository {
  final AuthRemoteDataSource remote;
  AuthRepositoryImpl(this.remote);

  @override
  Future<Either<Failure, UserEntity?>> restoreSession() =>
      guard(() async => remote.hasSession ? await remote.loginBackend() : null);

  @override
  Future<Either<Failure, UserEntity>> loginEmail(String email, String password) =>
      guard(() => remote.signInEmail(email, password));

  @override
  Future<Either<Failure, UserEntity>> loginGoogle() => guard(remote.signInGoogle);

  @override
  Future<Either<Failure, UserEntity>> register(RegisterParams params) =>
      guard(() => remote.register(params));

  @override
  Future<Either<Failure, Unit>> logout() => guard(() async {
        await remote.signOut();
        return unit;
      });
}
