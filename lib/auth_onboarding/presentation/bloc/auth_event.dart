import 'package:equatable/equatable.dart';
import '../../domain/entities/user_entity.dart';

abstract class AuthEvent extends Equatable {
  const AuthEvent();

  @override
  List<Object?> get props => [];
}

class AuthLoadProfileRequested extends AuthEvent {
  const AuthLoadProfileRequested();
}

class AuthLoginWithEmailRequested extends AuthEvent {
  final String email;
  final String password;

  const AuthLoginWithEmailRequested({
    required this.email,
    required this.password,
  });

  @override
  List<Object?> get props => [email, password];
}

class AuthRegisterRequested extends AuthEvent {
  final String nama;
  final String email;
  final String password;
  final String role;
  final String? kota;
  final NurseryRegistrationParams? nursery;

  const AuthRegisterRequested({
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

class AuthGoogleSignInRequested extends AuthEvent {
  final String role;
  final String? kota;
  final NurseryRegistrationParams? nursery;

  const AuthGoogleSignInRequested({
    this.role = 'customer',
    this.kota,
    this.nursery,
  });

  @override
  List<Object?> get props => [role, kota, nursery];
}

class AuthMatchRoomRequested extends AuthEvent {
  final String tingkatCahaya;
  final bool isSemiOutdoor;
  final bool isPetSafe;
  final String? catatan;

  const AuthMatchRoomRequested({
    required this.tingkatCahaya,
    required this.isSemiOutdoor,
    required this.isPetSafe,
    this.catatan,
  });

  @override
  List<Object?> get props => [tingkatCahaya, isSemiOutdoor, isPetSafe, catatan];
}

class AuthCompleteOnboardingRequested extends AuthEvent {
  const AuthCompleteOnboardingRequested();
}

class AuthLogoutRequested extends AuthEvent {
  const AuthLogoutRequested();
}
