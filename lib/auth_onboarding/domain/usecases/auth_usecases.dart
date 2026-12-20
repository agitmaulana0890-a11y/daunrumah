import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/usecases/usecase.dart';
import '../entities/user_entity.dart';
import '../repositories/auth_repository.dart';

class SignInEmailParams extends Equatable {
  final String email;
  final String password;

  const SignInEmailParams({required this.email, required this.password});

  @override
  List<Object?> get props => [email, password];
}

class SignInWithEmail implements UseCase<UserEntity, SignInEmailParams> {
  final AuthRepository repository;
  SignInWithEmail(this.repository);

  @override
  Future<Either<Failure, UserEntity>> call(SignInEmailParams params) {
    return repository.signInWithEmail(email: params.email, password: params.password);
  }
}

class RegisterEmailParams extends Equatable {
  final String nama;
  final String email;
  final String password;
  final String role;
  final String? kota;
  final NurseryRegistrationParams? nursery;

  const RegisterEmailParams({
    required this.nama,
    required this.email,
    required this.password,
    required this.role,
    this.kota,
    this.nursery,
  });

  @override
  List<Object?> get props => [nama, email, password, role, kota, nursery];
}

class RegisterWithEmail implements UseCase<UserEntity, RegisterEmailParams> {
  final AuthRepository repository;
  RegisterWithEmail(this.repository);

  @override
  Future<Either<Failure, UserEntity>> call(RegisterEmailParams params) {
    return repository.registerWithEmail(
      nama: params.nama,
      email: params.email,
      password: params.password,
      role: params.role,
      kota: params.kota,
      nursery: params.nursery,
    );
  }
}

class GoogleSignInParams extends Equatable {
  final String role;
  final String? kota;
  final NurseryRegistrationParams? nursery;

  const GoogleSignInParams({
    this.role = 'customer',
    this.kota,
    this.nursery,
  });

  @override
  List<Object?> get props => [role, kota, nursery];
}

class SignInWithGoogle implements UseCase<UserEntity, GoogleSignInParams> {
  final AuthRepository repository;
  SignInWithGoogle(this.repository);

  @override
  Future<Either<Failure, UserEntity>> call(GoogleSignInParams params) {
    return repository.signInWithGoogle(
      role: params.role,
      kota: params.kota,
      nursery: params.nursery,
    );
  }
}

class RegisterFcmToken implements UseCase<void, NoParams> {
  final AuthRepository repository;
  RegisterFcmToken(this.repository);

  @override
  Future<Either<Failure, void>> call(NoParams params) => repository.registerFcmToken();
}

class CheckCustomerHasPlants implements UseCase<bool, NoParams> {
  final AuthRepository repository;
  CheckCustomerHasPlants(this.repository);

  @override
  Future<Either<Failure, bool>> call(NoParams params) => repository.checkCustomerHasPlants();
}

class MatchRoomParams extends Equatable {
  final String tingkatCahaya;
  final bool isSemiOutdoor;
  final bool isPetSafe;
  final String? catatan;

  const MatchRoomParams({
    required this.tingkatCahaya,
    required this.isSemiOutdoor,
    required this.isPetSafe,
    this.catatan,
  });

  @override
  List<Object?> get props => [tingkatCahaya, isSemiOutdoor, isPetSafe, catatan];
}

class MatchRoomPreferences implements UseCase<OnboardingRecommendationEntity, MatchRoomParams> {
  final AuthRepository repository;
  MatchRoomPreferences(this.repository);

  @override
  Future<Either<Failure, OnboardingRecommendationEntity>> call(MatchRoomParams params) {
    return repository.matchRoomPreferences(
      tingkatCahaya: params.tingkatCahaya,
      isSemiOutdoor: params.isSemiOutdoor,
      isPetSafe: params.isPetSafe,
      catatan: params.catatan,
    );
  }
}

class GetCachedUserProfile implements UseCase<UserEntity?, NoParams> {
  final AuthRepository repository;
  GetCachedUserProfile(this.repository);

  @override
  Future<Either<Failure, UserEntity?>> call(NoParams params) => repository.getCachedUserProfile();
}

class SignOutUser implements UseCase<void, NoParams> {
  final AuthRepository repository;
  SignOutUser(this.repository);

  @override
  Future<Either<Failure, void>> call(NoParams params) => repository.signOut();
}
