/// Centralised error sanitiser.
/// NEVER expose raw Supabase / HTTP / database details to the UI.
library app_error;

import 'package:supabase_flutter/supabase_flutter.dart';

class AppError {
  AppError._();

  /// Convert ANY exception into a short, user-friendly sentence.
  static String friendly(Object error) {
    if (error is AuthApiException) return _friendlyAuth(error);
    if (error is StorageException) return _friendlyStorage(error);
    if (error is PostgrestException) return _friendlyDb(error);

    final msg = error.toString().toLowerCase();

    if (_contains(msg, ['socketexception', 'no address', 'network is unreachable',
        'failed host lookup', 'connection refused'])) {
      return 'No internet connection. Please check your network and try again.';
    }
    if (_contains(msg, ['timeoutexception', 'timed out', 'connection timed'])) {
      return 'The request took too long. Please try again.';
    }
    if (_contains(msg, ['handshakeexception', 'certificate'])) {
      return 'A secure connection could not be established. Try again later.';
    }
    if (_contains(msg, ['403', 'forbidden', 'unauthorized', '401'])) {
      return 'You don\'t have permission to do that.';
    }
    if (_contains(msg, ['404', 'not found'])) {
      return 'The requested item was not found.';
    }
    if (_contains(msg, ['429', 'rate limit', 'too many requests'])) {
      return 'Too many requests. Please wait a moment and try again.';
    }
    if (_contains(msg, ['500', '502', '503', 'server error', 'internal error'])) {
      return 'Our servers are having trouble. Please try again later.';
    }
    if (_contains(msg, ['supabase', 'postgrest', 'pgrst', 'relation',
        'column', 'user_profiles', 'shared_notes', 'gemini_keys', 'notes'])) {
      return 'Something went wrong. Please try again.';
    }

    final cleaned = error.toString()
        .replaceAll('Exception: ', '')
        .replaceAll('FormatException: ', '')
        .trim();

    if (cleaned.contains('.dart') || cleaned.length > 150) {
      return 'Something went wrong. Please try again later.';
    }

    return cleaned.isNotEmpty ? cleaned : 'Something went wrong. Please try again.';
  }

  static String _friendlyAuth(AuthApiException e) {
    final code = e.code ?? '';
    final msg = e.message.toLowerCase();
    if (code == 'invalid_credentials' || msg.contains('invalid login')) {
      return 'Wrong email or password. Please try again.';
    }
    if (code == 'email_not_confirmed' || msg.contains('not confirmed')) {
      return 'Please verify your email first. Check your inbox for the confirmation link.';
    }
    if (code == 'user_already_exists' || msg.contains('already registered')) {
      return 'This email is already registered. Please log in instead.';
    }
    if (code == 'weak_password' || msg.contains('weak password')) {
      return 'Password too weak. Please use at least 6 characters.';
    }
    if (code == 'over_email_send_rate_limit' || msg.contains('rate limit')) {
      return 'Too many attempts. Please wait a minute and try again.';
    }
    if (msg.contains('token') || msg.contains('otp') || msg.contains('expired')) {
      return 'The code is invalid or has expired. Please request a new one.';
    }
    return 'Authentication failed. Please try again.';
  }

  static String _friendlyStorage(StorageException e) {
    final msg = e.message.toLowerCase();
    if (msg.contains('too large') || msg.contains('payload')) {
      return 'The file is too large. Please choose a smaller one.';
    }
    if (msg.contains('mime') || msg.contains('type')) {
      return 'This file type is not supported. Please use a JPEG or PNG image.';
    }
    return 'File upload failed. Please try again.';
  }

  static String _friendlyDb(PostgrestException e) {
    final msg = e.message.toLowerCase();
    final code = e.code ?? '';
    if (code == '23505' || msg.contains('duplicate') || msg.contains('unique')) {
      return 'This item already exists.';
    }
    if (code == '23503') return 'This action cannot be completed right now.';
    if (code == '42501' || msg.contains('permission denied')) {
      return 'You don\'t have permission to do that.';
    }
    return 'Something went wrong. Please try again.';
  }

  static bool _contains(String str, List<String> keywords) =>
      keywords.any(str.contains);
}
