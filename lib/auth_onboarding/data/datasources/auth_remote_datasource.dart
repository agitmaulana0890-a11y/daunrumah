import 'dart:convert';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:google_sign_in/google_sign_in.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/constants/api_constants.dart';
import '../../../../core/error/exceptions.dart';
import '../../../../core/network/dio_client.dart';
import '../../domain/entities/user_entity.dart';
import '../models/user_model.dart';

abstract class AuthRemoteDataSource {
  Future<UserModel> signInWithEmail({required String email, required String password});

  Future<UserModel> registerWithEmail({
    required String nama,
    required String email,
    required String password,
    required String role,
    String? kota,
    NurseryRegistrationParams? nursery,
  });

  Future<UserModel> signInWithGoogle({
    String role = 'customer',
    String? kota,
    NurseryRegistrationParams? nursery,
  });

  Future<UserModel> syncWithBackend({
    String? nama,
    String? role,
    String? kota,
    NurseryRegistrationParams? nursery,
  });

  Future<void> registerFcmToken();

  Future<bool> checkCustomerHasPlants();

  Future<OnboardingRecommendationModel> matchRoomPreferences({
    required String tingkatCahaya,
    required bool isSemiOutdoor,
    required bool isPetSafe,
    String? catatan,
  });

  UserModel? getCachedUser();

  Future<void> signOut();
}

class AuthRemoteDataSourceImpl implements AuthRemoteDataSource {
  static const String _profileCacheKey = 'daunrumah_cached_user_profile';

  final DioClient _dioClient;
  final SharedPreferences _prefs;
  GoogleSignIn? _googleSignIn;

  AuthRemoteDataSourceImpl({
    required this._dioClient,
    required this._prefs,
    GoogleSignIn? googleSignIn,
  }) : _googleSignIn = googleSignIn;

  FirebaseAuth get _auth {
    if (Firebase.apps.isEmpty) {
      throw const ServerException(
        message: 'Firebase belum terkonfigurasi pada perangkat ini.',
        code: 'FIREBASE_NOT_INITIALIZED',
      );
    }
    return FirebaseAuth.instance;
  }

  Future<String?> _tryGetFcmToken() async {
    if (Firebase.apps.isEmpty) return null;
    try {
      await FirebaseMessaging.instance.requestPermission();
      return await FirebaseMessaging.instance.getToken();
    } catch (_) {
      return null;
    }
  }

  @override
  Future<UserModel> signInWithEmail({
    required String email,
    required String password,
  }) async {
    await _auth.signInWithEmailAndPassword(email: email.trim(), password: password);
    return syncWithBackend();
  }

  @override
  Future<UserModel> registerWithEmail({
    required String nama,
    required String email,
    required String password,
    required String role,
    String? kota,
    NurseryRegistrationParams? nursery,
  }) async {
    final cred = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    await cred.user?.updateDisplayName(nama.trim());
    return syncWithBackend(
      nama: nama.trim(),
      role: role,
      kota: kota,
      nursery: nursery,
    );
  }

  @override
  Future<UserModel> signInWithGoogle({
    String role = 'customer',
    String? kota,
    NurseryRegistrationParams? nursery,
  }) async {
    final cached = getCachedUser();
    String? googleDisplayName;

    if (kIsWeb) {
      final userCred = await _auth.signInWithPopup(GoogleAuthProvider());
      googleDisplayName = userCred.user?.displayName;
    } else {
      final googleSignIn = _googleSignIn ??= GoogleSignIn();
      final googleUser = await googleSignIn.signIn();
      if (googleUser == null) {
        throw const ValidationException(message: 'Login Google dibatalkan oleh pengguna.');
      }

      final googleAuth = await googleUser.authentication;
      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      await _auth.signInWithCredential(credential);
      googleDisplayName = googleUser.displayName;
    }

    return syncWithBackend(
      nama: googleDisplayName ?? cached?.nama,
      role: cached?.role ?? role,
      kota: kota ?? cached?.kota,
      nursery: nursery,
    );
  }

  @override
  Future<UserModel> syncWithBackend({
    String? nama,
    String? role,
    String? kota,
    NurseryRegistrationParams? nursery,
  }) async {
    final currentUser = _auth.currentUser;
    if (currentUser == null) {
      throw const UnauthorizedException();
    }

    final cached = getCachedUser();
    final fcmToken = await _tryGetFcmToken();

    final body = <String, dynamic>{
      'nama': nama ?? currentUser.displayName ?? cached?.nama ?? currentUser.email?.split('@').first ?? 'Pengguna DaunRumah',
      'email': currentUser.email,
      'role': role ?? cached?.role ?? 'customer',
      'kota': ?(kota ?? cached?.kota),
      'fcm_token': ?fcmToken,
      if (nursery != null) 'nursery': nursery.toJson(),
    };

    final response = await _dioClient.post<Map<String, dynamic>>(
      ApiConstants.authSync,
      data: body,
    );

    final payload = response.data?['data'] as Map<String, dynamic>?;
    if (payload == null) {
      throw const ServerException(message: 'Respons sinkronisasi akun tidak valid.');
    }

    final userModel = UserModel.fromSyncResponse(payload);
    await _prefs.setString(_profileCacheKey, jsonEncode(userModel.toJson()));
    return userModel;
  }

  @override
  Future<void> registerFcmToken() async {
    final fcmToken = await _tryGetFcmToken();
    if (fcmToken == null || fcmToken.isEmpty) return;

    await _dioClient.put(
      ApiConstants.authFcmToken,
      data: {'fcm_token': fcmToken},
    );
  }

  @override
  Future<bool> checkCustomerHasPlants() async {
    final response = await _dioClient.get<Map<String, dynamic>>(ApiConstants.plants);
    final items = response.data?['data'] as List<dynamic>? ?? const [];
    return items.isNotEmpty;
  }

  @override
  Future<OnboardingRecommendationModel> matchRoomPreferences({
    required String tingkatCahaya,
    required bool isSemiOutdoor,
    required bool isPetSafe,
    String? catatan,
  }) async {
    final response = await _dioClient.post<Map<String, dynamic>>(
      ApiConstants.aiMatchRoom,
      data: {
        'tingkat_cahaya': tingkatCahaya,
        'is_semi_outdoor': isSemiOutdoor,
        'is_pet_safe': isPetSafe,
        if (catatan != null && catatan.isNotEmpty) 'catatan': catatan,
      },
    );

    final data = response.data?['data'] as Map<String, dynamic>?;
    if (data == null) {
      throw const ServerException(message: 'Respons rekomendasi ruangan AI tidak valid.');
    }
    return OnboardingRecommendationModel.fromJson(data);
  }

  @override
  UserModel? getCachedUser() {
    final raw = _prefs.getString(_profileCacheKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return UserModel.fromSyncResponse(decoded);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> signOut() async {
    try {
      await _dioClient.put(ApiConstants.authFcmToken, data: {'fcm_token': null});
    } catch (_) {
      // Proceed with local sign out even when offline
    }
    await _prefs.remove(_profileCacheKey);
    try {
      if (!kIsWeb) {
        await _googleSignIn?.signOut();
      }
    } catch (_) {}
    if (Firebase.apps.isNotEmpty) {
      await _auth.signOut();
    }
  }
}
