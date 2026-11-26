import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../shared/widgets/primary_button.dart';
import '../widgets/auth_divider.dart';
import '../widgets/auth_header.dart';
import '../widgets/auth_text_field.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();

  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _obscurePassword = true;
  bool _rememberMe = true;
  final bool _isSubmitting = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  String? _validateEmail(String? value) {
    final email = value?.trim() ?? '';

    if (email.isEmpty) {
      return 'Email wajib diisi.';
    }

    final emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

    if (!emailPattern.hasMatch(email)) {
      return 'Masukkan alamat email yang valid.';
    }

    return null;
  }

  String? _validatePassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Kata sandi wajib diisi.';
    }

    if (value.length < 8) {
      return 'Kata sandi minimal 8 karakter.';
    }

    return null;
  }

  Future<void> _handleLogin() async {
    FocusScope.of(context).unfocus();

    if (!_formKey.currentState!.validate()) {
      return;
    }

    // Authentication backend belum diintegrasikan.
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Layanan login belum terhubung ke server.')),
    );
  }

  void _showForgotPassword() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Fitur pemulihan kata sandi belum tersedia.'),
      ),
    );
  }

  void _handleGoogleLogin() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Google Sign-In belum diintegrasikan.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.xl,
                AppSpacing.xxl,
                AppSpacing.xl,
                AppSpacing.xxl,
              ),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: constraints.maxHeight - 48,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const AuthHeader(),

                    const SizedBox(height: 76),

                    _buildIntroduction(),

                    const SizedBox(height: 18),

                    _buildLoginForm(),

                    const SizedBox(height: 12),

                    _buildLoginOptions(),

                    const SizedBox(height: 16),

                    _buildLoginButton(),

                    const SizedBox(height: 20),

                    const AuthDivider(),

                    const SizedBox(height: 20),

                    _buildGoogleButton(),

                    const SizedBox(height: 16),

                    _buildRegisterLink(),

                    const SizedBox(height: 18),

                    _buildSecurityNotice(),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildIntroduction() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Masuk ke StockTech',
          style: AppTypography.heading1.copyWith(fontSize: 26),
        ),
        const SizedBox(height: 14),
        Text(
          'Lanjutkan analisis dan pantau watchlist-mu.',
          style: AppTypography.subtitle.copyWith(fontSize: 14),
        ),
      ],
    );
  }

  Widget _buildLoginForm() {
    return Form(
      key: _formKey,
      child: Column(
        children: [
          AuthTextField(
            label: 'Email',
            hint: 'nama@email.com',
            controller: _emailController,
            prefixIcon: Icons.mail_outline,
            keyboardType: TextInputType.emailAddress,
            validator: _validateEmail,
          ),

          const SizedBox(height: 18),

          AuthTextField(
            label: 'Kata sandi',
            hint: '••••••••',
            controller: _passwordController,
            prefixIcon: Icons.lock_outline,
            obscureText: _obscurePassword,
            textInputAction: TextInputAction.done,
            validator: _validatePassword,
            onSubmitted: (_) => _handleLogin(),
            suffixIcon: IconButton(
              onPressed: () {
                setState(() {
                  _obscurePassword = !_obscurePassword;
                });
              },
              icon: Icon(
                _obscurePassword
                    ? Icons.visibility_outlined
                    : Icons.visibility_off_outlined,
                color: AppColors.textMuted,
                size: 20,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLoginOptions() {
    return Row(
      children: [
        Switch.adaptive(
          value: _rememberMe,
          onChanged: (value) {
            setState(() {
              _rememberMe = value;
            });
          },
          activeTrackColor: AppColors.primary,
          inactiveTrackColor: AppColors.surfaceSecondary,
          inactiveThumbColor: AppColors.textMuted,
        ),

        Text('Ingat saya', style: AppTypography.bodySmall),

        const Spacer(),

        TextButton(
          onPressed: _showForgotPassword,
          child: const Text(
            'Lupa kata sandi?',
            style: TextStyle(
              color: AppColors.primaryLight,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildLoginButton() {
    return PrimaryButton(
      label: 'Masuk',
      isLoading: _isSubmitting,
      onPressed: _handleLogin,
    );
  }

  Widget _buildGoogleButton() {
    return SizedBox(
      width: double.infinity,
      height: 53,
      child: OutlinedButton(
        onPressed: _handleGoogleLogin,
        style: OutlinedButton.styleFrom(
          backgroundColor: AppColors.surface,
          foregroundColor: AppColors.textPrimary,
          side: const BorderSide(color: AppColors.border),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
        ),
        child: const Text(
          'Google',
          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }

  Widget _buildRegisterLink() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text('Belum punya akun?', style: AppTypography.subtitle),
        TextButton(
          onPressed: () {
            context.go(AppRoutes.register);
          },
          child: const Text(
            'Daftar',
            style: TextStyle(
              color: AppColors.primaryLight,
              fontWeight: FontWeight.w700,
              fontSize: 13,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSecurityNotice() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.verified_user_outlined,
            color: Color(0xFF13D8C2),
            size: 19,
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Text(
              'Jaga keamanan akunmu. StockTech tidak '
              'pernah meminta PIN atau kode OTP.',
              style: AppTypography.caption.copyWith(height: 1.5),
            ),
          ),
        ],
      ),
    );
  }
}
