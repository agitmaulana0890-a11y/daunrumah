import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../../../../core/error/exceptions.dart';
import '../../../../core/network/dio_client.dart';
import '../../domain/entities/user_entity.dart';
import '../models/user_model.dart';

class AuthRemoteDataSource {
  final FirebaseAuth auth;
  final GoogleSignIn google;
  final Dio dio;
  AuthRemoteDataSource(this.auth, this.google, this.dio);

  bool get hasSession => auth.currentUser != null;

  /// Mencocokkan ID Token Firebase ke tabel users MySQL -> memperoleh role.
  Future<UserModel> loginBackend() async {
    final r = await dio.post('/auth/login');
    _registerFcm();
    return UserModel.fromJson(r.payloadMap);
  }

  Future<UserModel> signInEmail(String email, String password) async {
    await auth.signInWithEmailAndPassword(email: email.trim(), password: password);
    return loginBackend();
  }

  Future<UserModel> signInGoogle() async {
    final acc = await google.signIn();
    if (acc == null) throw ServerException('Login Google dibatalkan');
    final a = await acc.authentication;
    await auth.signInWithCredential(
        GoogleAuthProvider.credential(accessToken: a.accessToken, idToken: a.idToken));
    return loginBackend();
  }

  Future<UserModel> register(RegisterParams p) async {
    if (p.password != null) {
      await auth.createUserWithEmailAndPassword(email: p.email.trim(), password: p.password!);
    }
    final r = await dio.post('/auth/register', data: {
      'nama': p.nama,
      'role': p.role,
      'kota': p.kota,
      'latitude': p.latitude,
      'longitude': p.longitude,
      if (p.role == 'nursery') ...{
        'nama_nursery': p.namaNursery,
        'alamat_lengkap': p.alamatLengkap,
        'no_kontak': p.noKontak,
      },
    });
    _registerFcm();
    return UserModel.fromJson(r.payloadMap);
  }

  Future<void> signOut() async {
    try { await google.signOut(); } catch (_) {}
    await auth.signOut();
  }

  Future<void> _registerFcm() async {
    try {
      await FirebaseMessaging.instance.requestPermission();
      final token = await FirebaseMessaging.instance.getToken();
      if (token != null) await dio.put('/auth/fcm-token', data: {'fcm_token': token});
    } catch (_) {/* notifikasi opsional */}
  }
}
