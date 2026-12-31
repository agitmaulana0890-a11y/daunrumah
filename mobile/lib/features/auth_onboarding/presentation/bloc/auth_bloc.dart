import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/usecases/usecase.dart';
import '../../domain/entities/user_entity.dart';
import '../../domain/usecases/auth_usecases.dart';

// ---------- Events ----------
abstract class AuthEvent extends Equatable {
  const AuthEvent();
  @override
  List<Object?> get props => [];
}

class AuthStarted extends AuthEvent {}

class AuthLoginRequested extends AuthEvent {
  final String email, password;
  const AuthLoginRequested(this.email, this.password);
}

class AuthGoogleRequested extends AuthEvent {}

class AuthRegisterRequested extends AuthEvent {
  final RegisterParams params;
  const AuthRegisterRequested(this.params);
}

class AuthLogoutRequested extends AuthEvent {}

class AuthOnboardingDone extends AuthEvent {}

// ---------- States ----------
abstract class AuthState extends Equatable {
  const AuthState();
  @override
  List<Object?> get props => [];
}

class AuthInitial extends AuthState {}

class AuthLoading extends AuthState {}

class Unauthenticated extends AuthState {
  final String? message;
  const Unauthenticated([this.message]);
  @override
  List<Object?> get props => [message];
}

/// Akun Firebase valid tetapi belum punya profil/role di MySQL (mis. Google baru).
class AuthNeedsProfile extends AuthState {
  final String name, email;
  const AuthNeedsProfile(this.name, this.email);
  @override
  List<Object?> get props => [name, email];
}

class Authenticated extends AuthState {
  final UserEntity user;
  final bool needsOnboarding;
  const Authenticated(this.user, {this.needsOnboarding = false});
  @override
  List<Object?> get props => [user, needsOnboarding];
}

// ---------- Bloc ----------
class AuthBloc extends Bloc<AuthEvent, AuthState> {
  final RestoreSession restoreSession;
  final LoginWithEmail loginEmail;
  final LoginWithGoogle loginGoogle;
  final RegisterUser registerUser;
  final LogoutUser logoutUser;

  AuthBloc({
    required this.restoreSession,
    required this.loginEmail,
    required this.loginGoogle,
    required this.registerUser,
    required this.logoutUser,
  }) : super(AuthInitial()) {
    on<AuthStarted>(_onStarted);
    on<AuthLoginRequested>((e, emit) => _login(emit, () => loginEmail(LoginParams(e.email, e.password))));
    on<AuthGoogleRequested>((e, emit) => _login(emit, () => loginGoogle(const NoParams())));
    on<AuthRegisterRequested>((e, emit) => _login(emit, () => registerUser(e.params)));
    on<AuthLogoutRequested>((e, emit) async {
      await logoutUser(const NoParams());
      emit(const Unauthenticated());
    });
    on<AuthOnboardingDone>((e, emit) {
      final s = state;
      if (s is Authenticated) emit(Authenticated(s.user));
    });
  }

  Future<void> _onStarted(AuthStarted e, Emitter<AuthState> emit) async {
    emit(AuthLoading());
    final r = await restoreSession(const NoParams());
    r.fold(
      (f) => emit(f.code == 'USER_NOT_REGISTERED' ? _needsProfile() : Unauthenticated(f.message)),
      (u) => emit(u == null ? const Unauthenticated() : _ok(u)),
    );
  }

  Future<void> _login(Emitter<AuthState> emit, Future<Either<Failure, UserEntity>> Function() action) async {
    emit(AuthLoading());
    final r = await action();
    r.fold(
      (f) => emit(f.code == 'USER_NOT_REGISTERED' ? _needsProfile() : Unauthenticated(f.message)),
      (u) => emit(_ok(u)),
    );
  }

  Authenticated _ok(UserEntity u) =>
      Authenticated(u, needsOnboarding: u.isCustomer && u.plantCount == 0);

  AuthState _needsProfile() {
    final u = FirebaseAuth.instance.currentUser;
    return AuthNeedsProfile(u?.displayName ?? '', u?.email ?? '');
  }
}
