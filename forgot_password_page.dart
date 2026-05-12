import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../app_route.dart';
import '../app_theme.dart';
import '../widgets/auth_widgets.dart';

enum _Step { enterEmail, enterOtp, setPassword }

class ForgotPasswordPage extends StatefulWidget {
  const ForgotPasswordPage({super.key});

  @override
  State<ForgotPasswordPage> createState() => _ForgotPasswordPageState();
}

class _ForgotPasswordPageState extends State<ForgotPasswordPage> {
  final _client = Supabase.instance.client;
  _Step _step = _Step.enterEmail;
  bool _isLoading = false;

  final _emailCtrl = TextEditingController();
  final _emailFormKey = GlobalKey<FormState>();
  String _email = '';

  final List<TextEditingController> _otpCtrls =
      List.generate(6, (_) => TextEditingController());
  final List<FocusNode> _otpFocuses = List.generate(6, (_) => FocusNode());

  final _newPassCtrl = TextEditingController();
  final _confirmPassCtrl = TextEditingController();
  final _passFormKey = GlobalKey<FormState>();

  @override
  void dispose() {
    _emailCtrl.dispose();
    for (final c in _otpCtrls) c.dispose();
    for (final f in _otpFocuses) f.dispose();
    _newPassCtrl.dispose();
    _confirmPassCtrl.dispose();
    super.dispose();
  }

  Future<void> _sendOtp() async {
    if (!_emailFormKey.currentState!.validate()) return;
    setState(() => _isLoading = true);
    try {
      _email = _emailCtrl.text.trim();
      await _client.auth.resetPasswordForEmail(_email);
      if (mounted) {
        setState(() => _step = _Step.enterOtp);
        _snack('6-digit code sent to $_email', color: Colors.green);
      }
    } catch (_) {
      if (mounted) {
        _snack('Could not send code. Please check your email and try again.',
            color: Colors.red.shade700);
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _verifyOtp() async {
    final otp = _otpCtrls.map((c) => c.text.trim()).join();
    if (otp.length < 6) {
      _snack('Please enter the complete 6-digit code.', color: Colors.red.shade700);
      return;
    }
    setState(() => _isLoading = true);
    try {
      await _client.auth.verifyOTP(
          email: _email, token: otp, type: OtpType.recovery);
      if (mounted) setState(() => _step = _Step.setPassword);
    } catch (_) {
      if (mounted) {
        _snack('The code is invalid or has expired. Please request a new one.',
            color: Colors.red.shade700);
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _setPassword() async {
    if (!_passFormKey.currentState!.validate()) return;
    setState(() => _isLoading = true);
    try {
      await _client.auth
          .updateUser(UserAttributes(password: _newPassCtrl.text));
      if (mounted) {
        _snack('Password updated! Please log in.', color: Colors.green);
        await Future.delayed(const Duration(milliseconds: 800));
        if (mounted) {
          Navigator.of(context)
              .pushNamedAndRemoveUntil(AppRouter.login, (_) => false);
        }
      }
    } catch (_) {
      if (mounted) {
        _snack('Could not update password. Please try again.',
            color: Colors.red.shade700);
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _resend() async {
    setState(() => _isLoading = true);
    try {
      await _client.auth.resetPasswordForEmail(_email);
      if (mounted) {
        for (final c in _otpCtrls) c.clear();
        _otpFocuses.first.requestFocus();
        _snack('New code sent!', color: Colors.green);
      }
    } catch (_) {
      if (mounted) {
        _snack('Could not resend code. Please try again.',
            color: Colors.red.shade700);
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _snack(String msg, {Color? color}) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg, style: GoogleFonts.poppins(fontSize: 13)),
      backgroundColor: color,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      margin: const EdgeInsets.all(16),
      duration: const Duration(seconds: 4),
    ));
  }

  void _goBack() {
    if (_step == _Step.enterEmail) {
      Navigator.pop(context);
    } else if (_step == _Step.enterOtp) {
      setState(() => _step = _Step.enterEmail);
    } else {
      setState(() => _step = _Step.enterOtp);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: IconButton(
                  onPressed: _goBack,
                  icon: const Icon(Icons.arrow_back_ios_rounded),
                  padding: EdgeInsets.zero,
                ),
              ),
              const SizedBox(height: 16),
              _StepIndicator(current: _step.index),
              const SizedBox(height: 36),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 320),
                transitionBuilder: (child, anim) => FadeTransition(
                  opacity: anim,
                  child: SlideTransition(
                    position: Tween<Offset>(
                            begin: const Offset(0.08, 0), end: Offset.zero)
                        .animate(CurvedAnimation(
                            parent: anim, curve: Curves.easeOutCubic)),
                    child: child,
                  ),
                ),
                child: _step == _Step.enterEmail
                    ? _EmailStep(
                        key: const ValueKey('email'),
                        formKey: _emailFormKey,
                        controller: _emailCtrl,
                        isLoading: _isLoading,
                        onSubmit: _sendOtp,
                      )
                    : _step == _Step.enterOtp
                        ? _OtpStep(
                            key: const ValueKey('otp'),
                            email: _email,
                            controllers: _otpCtrls,
                            focuses: _otpFocuses,
                            isLoading: _isLoading,
                            onVerify: _verifyOtp,
                            onResend: _resend,
                          )
                        : _PasswordStep(
                            key: const ValueKey('password'),
                            formKey: _passFormKey,
                            newCtrl: _newPassCtrl,
                            confirmCtrl: _confirmPassCtrl,
                            isLoading: _isLoading,
                            onSubmit: _setPassword,
                          ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StepIndicator extends StatelessWidget {
  final int current;
  const _StepIndicator({required this.current});
  static const _labels = ['Email', 'Verify Code', 'New Password'];

  @override
  Widget build(BuildContext context) {
    return Row(
      children: List.generate(3, (i) {
        final done = i < current;
        final active = i == current;
        return Expanded(
          child: Row(
            children: [
              Column(
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: done || active
                          ? AppTheme.accentColor
                          : Colors.grey.withValues(alpha: 0.18),
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: done
                          ? const Icon(Icons.check_rounded,
                              size: 17, color: Colors.white)
                          : Text('${i + 1}',
                              style: GoogleFonts.poppins(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: active ? Colors.white : Colors.grey)),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(_labels[i],
                      style: GoogleFonts.poppins(
                          fontSize: 10,
                          fontWeight: active ? FontWeight.w700 : FontWeight.w400,
                          color: active ? AppTheme.accentColor : Colors.grey)),
                ],
              ),
              if (i < 2)
                Expanded(
                  child: Container(
                    height: 2,
                    margin: const EdgeInsets.only(bottom: 18),
                    color: i < current
                        ? AppTheme.accentColor
                        : Colors.grey.withValues(alpha: 0.18),
                  ),
                ),
            ],
          ),
        );
      }),
    );
  }
}

class _EmailStep extends StatelessWidget {
  final GlobalKey<FormState> formKey;
  final TextEditingController controller;
  final bool isLoading;
  final VoidCallback onSubmit;

  const _EmailStep({
    super.key,
    required this.formKey,
    required this.controller,
    required this.isLoading,
    required this.onSubmit,
  });

  @override
  Widget build(BuildContext context) {
    return Form(
      key: formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const AuthHeader(
            title: 'Forgot Password?',
            subtitle: "Enter your email and we'll send a 6-digit code",
          ),
          const SizedBox(height: 36),
          AuthTextField(
            controller: controller,
            label: 'Email address',
            prefixIcon: Icons.email_outlined,
            keyboardType: TextInputType.emailAddress,
            validator: (v) =>
                (v == null || !v.contains('@')) ? 'Enter a valid email' : null,
          ),
          const SizedBox(height: 28),
          LoadingButton(
              isLoading: isLoading, onPressed: onSubmit, label: 'Send Code'),
        ],
      ),
    );
  }
}

class _OtpStep extends StatelessWidget {
  final String email;
  final List<TextEditingController> controllers;
  final List<FocusNode> focuses;
  final bool isLoading;
  final VoidCallback onVerify;
  final VoidCallback onResend;

  const _OtpStep({
    super.key,
    required this.email,
    required this.controllers,
    required this.focuses,
    required this.isLoading,
    required this.onVerify,
    required this.onResend,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const AuthHeader(title: 'Enter the Code', subtitle: ''),
        Center(
          child: RichText(
            textAlign: TextAlign.center,
            text: TextSpan(
              style: GoogleFonts.poppins(fontSize: 13, color: Colors.grey),
              children: [
                const TextSpan(text: 'We sent a 6-digit code to\n'),
                TextSpan(
                  text: email,
                  style: GoogleFonts.poppins(
                      color: AppTheme.accentColor, fontWeight: FontWeight.w700),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 36),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: List.generate(
              6,
              (i) => _OtpBox(
                    controller: controllers[i],
                    focusNode: focuses[i],
                    isDark: isDark,
                    onChanged: (v) {
                      if (v.isNotEmpty && i < 5) focuses[i + 1].requestFocus();
                      if (v.isEmpty && i > 0) focuses[i - 1].requestFocus();
                    },
                  )),
        ),
        const SizedBox(height: 32),
        LoadingButton(
            isLoading: isLoading, onPressed: onVerify, label: 'Verify Code'),
        const SizedBox(height: 16),
        Center(
          child: TextButton(
            onPressed: onResend,
            child: Text("Didn't receive it? Resend",
                style: GoogleFonts.poppins(
                    color: AppTheme.accentColor,
                    fontWeight: FontWeight.w600,
                    fontSize: 13)),
          ),
        ),
      ],
    );
  }
}

class _PasswordStep extends StatelessWidget {
  final GlobalKey<FormState> formKey;
  final TextEditingController newCtrl;
  final TextEditingController confirmCtrl;
  final bool isLoading;
  final VoidCallback onSubmit;

  const _PasswordStep({
    super.key,
    required this.formKey,
    required this.newCtrl,
    required this.confirmCtrl,
    required this.isLoading,
    required this.onSubmit,
  });

  @override
  Widget build(BuildContext context) {
    return Form(
      key: formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const AuthHeader(
              title: 'Set New Password',
              subtitle: 'Choose a strong password for your account'),
          const SizedBox(height: 36),
          AuthTextField(
            controller: newCtrl,
            label: 'New Password',
            prefixIcon: Icons.lock_outline_rounded,
            isPassword: true,
            validator: (v) =>
                (v == null || v.length < 6) ? 'Minimum 6 characters' : null,
          ),
          const SizedBox(height: 16),
          AuthTextField(
            controller: confirmCtrl,
            label: 'Confirm Password',
            prefixIcon: Icons.lock_outline_rounded,
            isPassword: true,
            validator: (v) =>
                v != newCtrl.text ? 'Passwords do not match' : null,
          ),
          const SizedBox(height: 28),
          LoadingButton(
              isLoading: isLoading,
              onPressed: onSubmit,
              label: 'Update Password'),
        ],
      ),
    );
  }
}

class _OtpBox extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode focusNode;
  final bool isDark;
  final ValueChanged<String> onChanged;

  const _OtpBox({
    required this.controller,
    required this.focusNode,
    required this.isDark,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 46,
      height: 58,
      child: TextField(
        controller: controller,
        focusNode: focusNode,
        textAlign: TextAlign.center,
        keyboardType: TextInputType.number,
        maxLength: 1,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        style: GoogleFonts.poppins(fontSize: 22, fontWeight: FontWeight.w800),
        decoration: InputDecoration(
          counterText: '',
          filled: true,
          fillColor: isDark
              ? const Color(0xFF1E1E2E)
              : Colors.grey.withValues(alpha: 0.08),
          border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide.none),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide:
                BorderSide(color: Colors.grey.withValues(alpha: 0.2), width: 1.5),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: AppTheme.accentColor, width: 2),
          ),
          contentPadding: EdgeInsets.zero,
        ),
        onChanged: onChanged,
      ),
    );
  }
}
