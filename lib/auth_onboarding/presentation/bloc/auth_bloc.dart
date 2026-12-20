import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/auth/auth_session_cubit.dart';
import '../../../../core/usecases/usecase.dart';
import '../../domain/entities/user_entity.dart';
import '../../domain/usecases/auth_usecases.dart';
import 'auth_event.dart';
import 'auth_state.dart';

class AuthBloc extends Bloc<AuthEvent, AuthState> {
  final SignInWithEmail _signInWithEmail;
  final RegisterWithEmail _registerWithEmail;
  final SignInWithGoogle _signInWithGoogle;
  final RegisterFcmToken _registerFcmToken;
  final CheckCustomerHasPlants _checkCustomerHasPlants;
  final MatchRoomPreferences _matchRoomPreferences;
  final GetCachedUserProfile _getCachedUserProfile;
  final SignOutUser _signOutUser;
  final AuthSessionCubit _sessionCubit;

  AuthBloc({
    required this._signInWithEmail,
    required this._registerWithEmail,
    required this._signInWithGoogle,
    required this._registerFcmToken,
    required this._checkCustomerHasPlants,
    required this._matchRoomPreferences,
    required this._getCachedUserProfile,
    required this._signOutUser,
    required this._sessionCubit,
  }) : super(const AuthInitial()) {
    on<AuthLoadProfileRequested>(_onLoadProfile);
    on<AuthLoginWithEmailRequested>(_onLoginWithEmail);
    on<AuthRegisterRequested>(_onRegister);
    on<AuthGoogleSignInRequested>(_onGoogleSignIn);
    on<AuthMatchRoomRequested>(_onMatchRoom);
    on<AuthCompleteOnboardingRequested>(_onCompleteOnboarding);
    on<AuthLogoutRequested>(_onLogout);
  }

  Future<void> _onLoadProfile(
    AuthLoadProfileRequested event,
    Emitter<AuthState> emit,
  ) async {
    final result = await _getCachedUserProfile(const NoParams());
    result.fold(
      (failure) => emit(AuthError(message: failure.message)),
      (user) {
        if (user != null) {
          emit(
            AuthAuthenticated(
              user: user,
              needsOnboarding: _sessionCubit.state.needsOnboarding,
            ),
          );
        }
      },
    );
  }

  Future<void> _onLoginWithEmail(
    AuthLoginWithEmailRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(const AuthLoading(message: 'Memverifikasi akun...'));
    final result = await _signInWithEmail(
      SignInEmailParams(email: event.email, password: event.password),
    );

    await result.fold(
      (failure) async => emit(AuthError(message: failure.message)),
      (user) async => _finalizeUserLogin(user, emit),
    );
  }

  Future<void> _onRegister(
    AuthRegisterRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(const AuthLoading(message: 'Mendaftarkan akun DaunRumah...'));
    final result = await _registerWithEmail(
      RegisterEmailParams(
        nama: event.nama,
        email: event.email,
        password: event.password,
        role: event.role,
        kota: event.kota,
        nursery: event.nursery,
      ),
    );

    await result.fold(
      (failure) async => emit(AuthError(message: failure.message)),
      (user) async => _finalizeUserLogin(user, emit, forceCheckOnboarding: true),
    );
  }

  Future<void> _onGoogleSignIn(
    AuthGoogleSignInRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(const AuthLoading(message: 'Menghubungkan akun Google...'));
    final result = await _signInWithGoogle(
      GoogleSignInParams(
        role: event.role,
        kota: event.kota,
        nursery: event.nursery,
      ),
    );

    await result.fold(
      (failure) async => emit(AuthError(message: failure.message)),
      (user) async => _finalizeUserLogin(user, emit),
    );
  }

  Future<void> _finalizeUserLogin(
    UserEntity user,
    Emitter<AuthState> emit, {
    bool forceCheckOnboarding = false,
  }) async {
    await _registerFcmToken(const NoParams());

    bool? hasPlants;
    if (user.isCustomer) {
      final plantsRes = await _checkCustomerHasPlants(const NoParams());
      hasPlants = plantsRes.fold((_) => forceCheckOnboarding ? false : null, (v) => v);
    }

    await _sessionCubit.updateSyncedProfile(
      role: user.role,
      displayName: user.nama,
      email: user.email,
      hasPlants: hasPlants,
    );

    emit(
      AuthAuthenticated(
        user: user,
        needsOnboarding: _sessionCubit.state.needsOnboarding,
      ),
    );
  }

  Future<void> _onMatchRoom(
    AuthMatchRoomRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(const AuthLoading(message: 'Gemini AI sedang mencocokkan tanaman untuk ruanganmu...'));
    final result = await _matchRoomPreferences(
      MatchRoomParams(
        tingkatCahaya: event.tingkatCahaya,
        isSemiOutdoor: event.isSemiOutdoor,
        isPetSafe: event.isPetSafe,
        catatan: event.catatan,
      ),
    );

    await result.fold(
      (failure) async => emit(AuthError(message: failure.message)),
      (rec) async {
        await _sessionCubit.completeOnboarding();
        emit(
          AuthRoomMatched(
            recommendation: rec,
            selectedLight: event.tingkatCahaya,
            selectedPetSafe: event.isPetSafe,
          ),
        );
      },
    );
  }

  Future<void> _onCompleteOnboarding(
    AuthCompleteOnboardingRequested event,
    Emitter<AuthState> emit,
  ) async {
    await _sessionCubit.completeOnboarding();
  }

  Future<void> _onLogout(
    AuthLogoutRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(const AuthLoading(message: 'Keluar dari akun...'));
    await _signOutUser(const NoParams());
    await _sessionCubit.signOut();
    emit(const AuthSignedOut());
  }
}
