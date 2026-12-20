import 'package:dartz/dartz.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../../../core/error/exceptions.dart';
import '../../../../core/error/failures.dart';
import '../../domain/entities/user_entity.dart';
import '../../domain/repositories/auth_repository.dart';
import '../datasources/auth_remote_datasource.dart';

class AuthRepositoryImpl implements AuthRepository {
  final AuthRemoteDataSource remoteDataSource;

  AuthRepositoryImpl({required this.remoteDataSource});

  Failure _mapError(Object err) {
    if (err is FirebaseAuthException) {
      return ServerFailure(
        message: _mapFirebaseMessage(err),
        code: err.code,
      );
    }
    if (err is NetworkException) {
      return NetworkFailure(message: err.message);
    }
    if (err is ValidationException) {
      return ValidationFailure(message: err.message);
    }
    if (err is UnauthorizedException) {
      return ServerFailure(message: err.message, statusCode: 401, code: 'UNAUTHORIZED');
    }
    if (err is ServerException) {
      return ServerFailure(
        message: err.message,
        statusCode: err.statusCode,
        code: err.code,
      );
    }
    return ServerFailure(message: err.toString());
  }

  String _mapFirebaseMessage(FirebaseAuthException e) {
    switch (e.code) {
      case 'invalid-email':
        return 'Format alamat email tidak valid.';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'Email atau kata sandi salah.';
      case 'email-already-in-use':
        return 'Email sudah terdaftar. Silakan masuk.';
      case 'weak-password':
        return 'Kata sandi terlalu lemah (minimal 6 karakter).';
      default:
        return e.message ?? 'Autentikasi Firebase gagal.';
    }
  }

  @override
  Future<Either<Failure, UserEntity>> signInWithEmail({
    required String email,
    required String password,
  }) async {
    try {
      final user = await remoteDataSource.signInWithEmail(email: email, password: password);
      return Right(user);
    } catch (e) {
      return Left(_mapError(e));
    }
  }

  @override
  Future<Either<Failure, UserEntity>> registerWithEmail({
    required String nama,
    required String email,
    required String password,
    required String role,
    String? kota,
    NurseryRegistrationParams? nursery,
  }) async {
    try {
      final user = await remoteDataSource.registerWithEmail(
        nama: nama,
        email: email,
        password: password,
        role: role,
        kota: kota,
        nursery: nursery,
      );
      return Right(user);
    } catch (e) {
      return Left(_mapError(e));
    }
  }

  @override
  Future<Either<Failure, UserEntity>> signInWithGoogle({
    String role = 'customer',
    String? kota,
    NurseryRegistrationParams? nursery,
  }) async {
    try {
      final user = await remoteDataSource.signInWithGoogle(
        role: role,
        kota: kota,
        nursery: nursery,
      );
      return Right(user);
    } catch (e) {
      return Left(_mapError(e));
    }
  }

  @override
  Future<Either<Failure, UserEntity>> syncCurrentUser({
    String? nama,
    String? role,
    String? kota,
    NurseryRegistrationParams? nursery,
  }) async {
    try {
      final user = await remoteDataSource.syncWithBackend(
        nama: nama,
        role: role,
        kota: kota,
        nursery: nursery,
      );
      return Right(user);
    } catch (e) {
      return Left(_mapError(e));
    }
  }

  @override
  Future<Either<Failure, void>> registerFcmToken() async {
    try {
      await remoteDataSource.registerFcmToken();
      return const Right(null);
    } catch (e) {
      return Left(_mapError(e));
    }
  }

  @override
  Future<Either<Failure, bool>> checkCustomerHasPlants() async {
    try {
      final hasPlants = await remoteDataSource.checkCustomerHasPlants();
      return Right(hasPlants);
    } catch (e) {
      return Left(_mapError(e));
    }
  }

  @override
  Future<Either<Failure, OnboardingRecommendationEntity>> matchRoomPreferences({
    required String tingkatCahaya,
    required bool isSemiOutdoor,
    required bool isPetSafe,
    String? catatan,
  }) async {
    try {
      final rec = await remoteDataSource.matchRoomPreferences(
        tingkatCahaya: tingkatCahaya,
        isSemiOutdoor: isSemiOutdoor,
        isPetSafe: isPetSafe,
        catatan: catatan,
      );
      return Right(rec);
    } catch (e) {
      return Left(_mapError(e));
    }
  }

  @override
  Future<Either<Failure, UserEntity?>> getCachedUserProfile() async {
    return Right(remoteDataSource.getCachedUser());
  }

  @override
  Future<Either<Failure, void>> signOut() async {
    try {
      await remoteDataSource.signOut();
      return const Right(null);
    } catch (e) {
      return Left(_mapError(e));
    }
  }
}
