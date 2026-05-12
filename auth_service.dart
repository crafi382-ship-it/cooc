import 'package:supabase_flutter/supabase_flutter.dart';

import '../utils/app_error.dart';

class AuthService {
  final SupabaseClient _client = Supabase.instance.client;

  User? get currentUser => _client.auth.currentUser;
  String? get currentUserId => _client.auth.currentUser?.id;
  String? get currentUserEmail => _client.auth.currentUser?.email;
  Session? get currentSession => _client.auth.currentSession;
  bool get isLoggedIn => _client.auth.currentSession != null;

  Stream<AuthState> get authStateChanges => _client.auth.onAuthStateChange;

  Future<({bool needsConfirm, String? error})> register(
      String email, String password) async {
    try {
      final res = await _client.auth.signUp(email: email, password: password);
      if (res.user != null && res.session == null) {
        return (needsConfirm: true, error: null);
      }
      if (res.user != null && res.session != null) {
        return (needsConfirm: false, error: null);
      }
      return (needsConfirm: false, error: 'Registration failed. Please try again.');
    } on AuthApiException catch (e) {
      return (needsConfirm: false, error: AppError.friendly(e));
    } catch (_) {
      return (
        needsConfirm: false,
        error: 'Registration failed. Please check your connection and try again.'
      );
    }
  }

  Future<String?> verifySignupOtp(String email, String token) async {
    try {
      await _client.auth.verifyOTP(
        email: email,
        token: token,
        type: OtpType.signup,
      );
      return null;
    } on AuthApiException catch (e) {
      return AppError.friendly(e);
    } catch (_) {
      return 'Verification failed. Please try again.';
    }
  }

  Future<String?> login(String email, String password) async {
    try {
      final res =
          await _client.auth.signInWithPassword(email: email, password: password);
      if (res.user != null) return null;
      return 'Login failed. Please try again.';
    } on AuthApiException catch (e) {
      return AppError.friendly(e);
    } catch (_) {
      return 'Login failed. Please check your connection and try again.';
    }
  }

  Future<String?> sendPasswordResetOtp(String email) async {
    try {
      await _client.auth.resetPasswordForEmail(email);
      return null;
    } on AuthApiException catch (e) {
      return AppError.friendly(e);
    } catch (_) {
      return 'Could not send code. Please check your connection and try again.';
    }
  }

  Future<String?> verifyPasswordResetOtp(String email, String token) async {
    try {
      await _client.auth.verifyOTP(
        email: email,
        token: token,
        type: OtpType.recovery,
      );
      return null;
    } on AuthApiException catch (e) {
      return AppError.friendly(e);
    } catch (_) {
      return 'The code is invalid or has expired. Please request a new one.';
    }
  }

  Future<String?> updatePassword(String newPassword) async {
    try {
      await _client.auth.updateUser(UserAttributes(password: newPassword));
      return null;
    } on AuthApiException catch (e) {
      return AppError.friendly(e);
    } catch (_) {
      return 'Could not update password. Please try again.';
    }
  }

  Future<void> logout() async {
    try {
      await _client.auth.signOut();
    } catch (_) {}
  }
}
