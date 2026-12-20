import 'package:dartz/dartz.dart';
import '../../../../core/error/failures.dart';
import '../entities/user_entity.dart';

abstract class AuthRepository {
  Future<Either<Failure, UserEntity>> signInWithEmail({
    required String email,
    required String password,
  });

  Future<Either<Failure, UserEntity>> registerWithEmail({
    required String nama,
    required String email,
    required String password,
    required String role,
    String? kota,
    NurseryRegistrationParams? nursery,
  });

  Future<Either<Failure, UserEntity>> signInWithGoogle({
    String role = 'customer',
    String? kota,
    NurseryRegistrationParams? nursery,
  });

  Future<Either<Failure, UserEntity>> syncCurrentUser({
    String? nama,
    String? role,
    String? kota,
    NurseryRegistrationParams? nursery,
  });

  Future<Either<Failure, void>> registerFcmToken();

  Future<Either<Failure, bool>> checkCustomerHasPlants();

  Future<Either<Failure, OnboardingRecommendationEntity>> matchRoomPreferences({
    required String tingkatCahaya,
    required bool isSemiOutdoor,
    required bool isPetSafe,
    String? catatan,
  });

  Future<Either<Failure, UserEntity?>> getCachedUserProfile();

  Future<Either<Failure, void>> signOut();
}
