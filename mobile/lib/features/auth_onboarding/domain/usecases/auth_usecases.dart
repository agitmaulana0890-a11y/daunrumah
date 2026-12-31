import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/usecases/usecase.dart';
import '../entities/user_entity.dart';
import '../repositories/auth_repository.dart';

class RestoreSession extends UseCase<UserEntity?, NoParams> {
  final AuthRepository repo;
  RestoreSession(this.repo);
  @override
  Future<Either<Failure, UserEntity?>> call(NoParams p) => repo.restoreSession();
}

class LoginParams extends Equatable {
  final String email, password;
  const LoginParams(this.email, this.password);
  @override
  List<Object?> get props => [email, password];
}

class LoginWithEmail extends UseCase<UserEntity, LoginParams> {
  final AuthRepository repo;
  LoginWithEmail(this.repo);
  @override
  Future<Either<Failure, UserEntity>> call(LoginParams p) => repo.loginEmail(p.email, p.password);
}

class LoginWithGoogle extends UseCase<UserEntity, NoParams> {
  final AuthRepository repo;
  LoginWithGoogle(this.repo);
  @override
  Future<Either<Failure, UserEntity>> call(NoParams p) => repo.loginGoogle();
}

class RegisterUser extends UseCase<UserEntity, RegisterParams> {
  final AuthRepository repo;
  RegisterUser(this.repo);
  @override
  Future<Either<Failure, UserEntity>> call(RegisterParams p) => repo.register(p);
}

class LogoutUser extends UseCase<Unit, NoParams> {
  final AuthRepository repo;
  LogoutUser(this.repo);
  @override
  Future<Either<Failure, Unit>> call(NoParams p) => repo.logout();
}
