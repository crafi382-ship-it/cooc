import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../app_route.dart';
import '../app_theme.dart';
import '../services/auth_service.dart';
import '../widgets/auth_widgets.dart';

enum _Step { form, otp }

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _auth = AuthService();
  _Step _step = _Step.form;

  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _isLoading = false;
  String _email = '';

  final List<TextEditingController> _otpCtrls =
      List.generate(6, (_) => TextEditingController());
  final List<FocusNode> _otpNodes = List.generate(6, (_) => FocusNode());

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passCtrl.dispose();
    _confirmCtrl.dispose();
    for (final c in _otpCtrls) c.dispose();
    for (final f in _otpNodes) f.dispose();
    super.dispose();
  }

  Future<void> _register() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);
    _email = _emailCtrl.text.trim();
    final result = await _auth.register(_email, _passCtrl.text);
    if (!mounted) return;
    setState(() => _isLoading = false);
    if (result.error != null) {
      _snack(result.error!, isError: true);
      return;
    }
    if (result.needsConfirm) {
      setState(() => _step = _Step.otp);
      _snack('6-digit code sent to $_email', isError: false);
    } else {
      Navigator.pushReplacementNamed(context, AppRouter.home);
    }
  }

  Future<void> _verifyOtp() async {
    final otp = _otpCtrls.map((c) => c.text.trim()).join();
    if (otp.length < 6) {
      _snack('Enter the complete 6-digit code.', isError: true);
      return;
    }
    setState(() => _isLoading = true);
    final error = await _auth.verifySignupOtp(_email, otp);
    if (!mounted) return;
    setState(() => _isLoading = false);
    if (error != null) {
      _snack(error, isError: true);
      return;
    }
    Navigator.pushReplacementNamed(context, AppRouter.home);
  }

  Future<void> _resend() async {
    setState(() => _isLoading = true);
    final result = await _auth.register(_email, _passCtrl.text);
    if (!mounted) return;
    setState(() => _isLoading = false);
    if (result.needsConfirm) {
      for (final c in _otpCtrls) c.clear();
      _otpNodes.first.requestFocus();
      _snack('New code sent!', isError: false);
    } else if (result.error != null) {
      _snack(result.error!, isError: true);
    }
  }

  void _snack(String msg, {required bool isError}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg, style: GoogleFonts.poppins(fontSize: 13)),
      backgroundColor: isError ? Colors.red.shade700 : Colors.green,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      margin: const EdgeInsets.all(16),
      duration: const Duration(seconds: 5),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 350),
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
            child: _step == _Step.form ? _buildForm() : _buildOtp(),
          ),
        ),
      ),
    );
  }

  Widget _buildForm() {
    return Form(
      key: _formKey,
      child: Column(
        key: const ValueKey('form'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 40),
          const AuthHeader(
            title: 'Create Account',
            subtitle: 'Start organizing your thoughts today',
          ),
          const SizedBox(height: 40),
          AuthTextField(
            controller: _emailCtrl,
            label: 'Email',
            prefixIcon: Icons.email_outlined,
            keyboardType: TextInputType.emailAddress,
            validator: (v) =>
                (v == null || !v.contains('@')) ? 'Enter a valid email' : null,
          ),
          const SizedBox(height: 16),
          AuthTextField(
            controller: _passCtrl,
            label: 'Password',
            prefixIcon: Icons.lock_outline_rounded,
            isPassword: true,
            validator: (v) =>
                (v == null || v.length < 6) ? 'Minimum 6 characters' : null,
          ),
          const SizedBox(height: 16),
          AuthTextField(
            controller: _confirmCtrl,
            label: 'Confirm Password',
            prefixIcon: Icons.lock_outline_rounded,
            isPassword: true,
            validator: (v) =>
                v != _passCtrl.text ? 'Passwords do not match' : null,
          ),
          const SizedBox(height: 32),
          LoadingButton(
              isLoading: _isLoading,
              onPressed: _register,
              label: 'Create Account'),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text('Already have an account? ',
                  style: GoogleFonts.poppins(fontSize: 14, color: Colors.grey)),
              GestureDetector(
                onTap: () => Navigator.pop(context),
                child: Text('Login',
                    style: GoogleFonts.poppins(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.accentColor)),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildOtp() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Column(
      key: const ValueKey('otp'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 20),
        IconButton(
          onPressed: () => setState(() => _step = _Step.form),
          icon: const Icon(Icons.arrow_back_ios_rounded),
          alignment: Alignment.centerLeft,
          padding: EdgeInsets.zero,
        ),
        const SizedBox(height: 24),
        const AuthHeader(title: 'Verify Your Email', subtitle: ''),
        Center(
          child: RichText(
            textAlign: TextAlign.center,
            text: TextSpan(
              style: GoogleFonts.poppins(fontSize: 13, color: Colors.grey),
              children: [
                const TextSpan(text: 'Enter the 6-digit code sent to\n'),
                TextSpan(
                  text: _email,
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
                    controller: _otpCtrls[i],
                    focusNode: _otpNodes[i],
                    isDark: isDark,
                    onChanged: (v) {
                      if (v.isNotEmpty && i < 5) _otpNodes[i + 1].requestFocus();
                      if (v.isEmpty && i > 0) _otpNodes[i - 1].requestFocus();
                      if (i == 5 &&
                          v.isNotEmpty &&
                          _otpCtrls.every((c) => c.text.isNotEmpty)) {
                        _verifyOtp();
                      }
                    },
                  )),
        ),
        const SizedBox(height: 32),
        LoadingButton(
            isLoading: _isLoading,
            onPressed: _verifyOtp,
            label: 'Verify & Continue'),
        const SizedBox(height: 16),
        Center(
          child: TextButton(
            onPressed: _resend,
            child: Text("Didn't receive it? Resend code",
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
            borderSide: BorderSide.none,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide(
                color: Colors.grey.withValues(alpha: 0.2), width: 1.5),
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
