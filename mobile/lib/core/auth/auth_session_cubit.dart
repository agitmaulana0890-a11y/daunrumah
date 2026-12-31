import 'dart:async';
import 'package:equatable/equatable.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum AuthStatus { unknown, unauthenticated, authenticated }

class AuthSessionState extends Equatable {
  final AuthStatus status;
  final String? uid;
  final String? email;
  final String? displayName;
  final String role; // 'customer' | 'nursery'
  final bool needsOnboarding;

  const AuthSessionState({
    required this.status,
    this.uid,
    this.email,
    this.displayName,
    this.role = 'customer',
    this.needsOnboarding = false,
  });

  const AuthSessionState.unknown() : this(status: AuthStatus.unknown);

  const AuthSessionState.unauthenticated() : this(status: AuthStatus.unauthenticated);

  bool get isNursery => role == 'nursery';
  bool get isCustomer => role == 'customer';

  AuthSessionState copyWith({
    AuthStatus? status,
    String? uid,
    String? email,
    String? displayName,
    String? role,
    bool? needsOnboarding,
  }) {
    return AuthSessionState(
      status: status ?? this.status,
      uid: uid ?? this.uid,
      email: email ?? this.email,
      displayName: displayName ?? this.displayName,
      role: role ?? this.role,
      needsOnboarding: needsOnboarding ?? this.needsOnboarding,
    );
  }

  @override
  List<Object?> get props => [status, uid, email, displayName, role, needsOnboarding];
}

class AuthSessionCubit extends Cubit<AuthSessionState> {
  static const String _rolePrefKey = 'daunrumah_user_role';
  static const String _onboardingPrefix = 'daunrumah_onboarding_done_';

  final SharedPreferences _prefs;
  StreamSubscription<User?>? _authSub;

  AuthSessionCubit(this._prefs) : super(const AuthSessionState.unknown());

  Future<void> initialize() async {
    if (Firebase.apps.isEmpty) {
      emit(const AuthSessionState.unauthenticated());
      return;
    }

    final auth = FirebaseAuth.instance;
    _emitFromFirebaseUser(auth.currentUser);

    await _authSub?.cancel();
    _authSub = auth.authStateChanges().listen(_emitFromFirebaseUser);
  }

  void _emitFromFirebaseUser(User? user) {
    if (user == null) {
      emit(const AuthSessionState.unauthenticated());
      return;
    }

    final savedRole = _prefs.getString(_rolePrefKey) ?? 'customer';
    final onboardingDone = _prefs.getBool('$_onboardingPrefix${user.uid}') ?? false;

    emit(
      AuthSessionState(
        status: AuthStatus.authenticated,
        uid: user.uid,
        email: user.email,
        displayName: user.displayName,
        role: savedRole,
        needsOnboarding: savedRole == 'customer' && !onboardingDone && state.needsOnboarding,
      ),
    );
  }

  Future<void> updateSyncedProfile({
    required String role,
    String? displayName,
    String? email,
    bool? hasPlants,
  }) async {
    final normalizedRole = role == 'nursery' ? 'nursery' : 'customer';
    await _prefs.setString(_rolePrefKey, normalizedRole);

    final uid = state.uid ?? (Firebase.apps.isNotEmpty ? FirebaseAuth.instance.currentUser?.uid : null);
    final onboardingDone = uid != null ? (_prefs.getBool('$_onboardingPrefix$uid') ?? false) : false;

    bool shouldOnboard = state.needsOnboarding;
    if (normalizedRole == 'nursery') {
      shouldOnboard = false;
    } else if (hasPlants != null) {
      if (hasPlants) {
        shouldOnboard = false;
        if (uid != null) {
          await _prefs.setBool('$_onboardingPrefix$uid', true);
        }
      } else {
        shouldOnboard = !onboardingDone;
      }
    }

    emit(
      AuthSessionState(
        status: AuthStatus.authenticated,
        uid: uid,
        role: normalizedRole,
        displayName: displayName ?? state.displayName,
        email: email ?? state.email,
        needsOnboarding: shouldOnboard,
      ),
    );
  }

  Future<void> completeOnboarding() async {
    final uid = state.uid;
    if (uid != null) {
      await _prefs.setBool('$_onboardingPrefix$uid', true);
    }
    emit(state.copyWith(needsOnboarding: false));
  }

  Future<void> signOut() async {
    await _prefs.remove(_rolePrefKey);
    if (Firebase.apps.isNotEmpty) {
      await FirebaseAuth.instance.signOut();
    }
    emit(const AuthSessionState.unauthenticated());
  }

  @override
  Future<void> close() {
    _authSub?.cancel();
    return super.close();
  }
}
