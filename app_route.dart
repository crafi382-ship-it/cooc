import 'package:flutter/material.dart';

import 'models/note_model.dart';
import 'screens/admin_screen.dart';
import 'screens/forgot_password_page.dart';
import 'screens/login_page.dart';
import 'screens/notes_editor_screen.dart';
import 'screens/notes_home_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/register_page.dart';
import 'screens/settings_screen.dart';
import 'screens/share_note_screen.dart';
import 'screens/splash_screen.dart';
import 'screens/trash_screen.dart';
import 'screens/view_shared_note_screen.dart';

class AppRouter {
  static const String splash = '/';
  static const String login = '/login';
  static const String register = '/register';
  static const String forgotPassword = '/forgot-password';
  static const String home = '/home';
  static const String noteEditor = '/note-editor';
  static const String trash = '/trash';
  static const String settings = '/settings';
  static const String profile = '/profile';
  static const String admin = '/admin';
  static const String shareNote = '/share-note';
  static const String viewSharedNote = '/view-shared-note';

  static Route<dynamic> generateRoute(RouteSettings routeSettings) {
    switch (routeSettings.name) {
      case login:
        return _slide(const LoginPage());
      case register:
        return _slide(const RegisterPage());
      case forgotPassword:
        return _slide(const ForgotPasswordPage());
      case home:
        return _fade(const NotesHomeScreen());
      case noteEditor:
        final note = routeSettings.arguments is NoteModel
            ? routeSettings.arguments as NoteModel
            : null;
        return _slide(NoteEditorScreen(note: note));
      case trash:
        return _slide(const TrashScreen());
      case settings:
        return _slide(const SettingsScreen());
      case profile:
        return _slide(const ProfileScreen());
      case admin:
        return _slide(const AdminScreen());
      case shareNote:
        final note = routeSettings.arguments as NoteModel;
        return _slide(ShareNoteScreen(note: note));
      case viewSharedNote:
        return _slide(const ViewSharedNoteScreen());
      case splash:
      default:
        return _fade(const SplashScreen());
    }
  }

  static PageRoute _fade(Widget page) => PageRouteBuilder(
        pageBuilder: (_, __, ___) => page,
        transitionsBuilder: (_, animation, __, child) =>
            FadeTransition(opacity: animation, child: child),
        transitionDuration: const Duration(milliseconds: 400),
      );

  static PageRoute _slide(Widget page) => PageRouteBuilder(
        pageBuilder: (_, __, ___) => page,
        transitionsBuilder: (_, animation, __, child) => SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(1.0, 0.0),
            end: Offset.zero,
          ).animate(CurvedAnimation(parent: animation, curve: Curves.easeOutCubic)),
          child: child,
        ),
        transitionDuration: const Duration(milliseconds: 350),
      );
}
