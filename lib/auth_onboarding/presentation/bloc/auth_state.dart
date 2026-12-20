import 'package:equatable/equatable.dart';
import '../../domain/entities/user_entity.dart';

abstract class AuthState extends Equatable {
  const AuthState();

  @override
  List<Object?> get props => [];
}

class AuthInitial extends AuthState {
  const AuthInitial();
}

class AuthLoading extends AuthState {
  final String? message;

  const AuthLoading({this.message});

  @override
  List<Object?> get props => [message];
}

class AuthAuthenticated extends AuthState {
  final UserEntity user;
  final bool needsOnboarding;

  const AuthAuthenticated({
    required this.user,
    this.needsOnboarding = false,
  });

  @override
  List<Object?> get props => [user, needsOnboarding];
}

class AuthRoomMatched extends AuthState {
  final OnboardingRecommendationEntity recommendation;
  final String selectedLight;
  final bool selectedPetSafe;

  const AuthRoomMatched({
    required this.recommendation,
    required this.selectedLight,
    required this.selectedPetSafe,
  });

  @override
  List<Object?> get props => [recommendation, selectedLight, selectedPetSafe];
}

class AuthError extends AuthState {
  final String message;

  const AuthError({required this.message});

  @override
  List<Object?> get props => [message];
}

class AuthSignedOut extends AuthState {
  const AuthSignedOut();
}
