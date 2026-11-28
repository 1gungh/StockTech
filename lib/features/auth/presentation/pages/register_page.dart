import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../shared/widgets/primary_button.dart';

import '../providers/auth_providers.dart';
import '../widgets/auth_divider.dart';
import '../widgets/auth_header.dart';
import '../widgets/auth_text_field.dart';

class RegisterPage extends ConsumerStatefulWidget {
  const RegisterPage({super.key});

  @override
  ConsumerState<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends ConsumerState<RegisterPage> {
  final _formKey = GlobalKey<FormState>();

  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  bool _acceptTerms = false;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  String? _validateName(String? value) {
    final name = value?.trim() ?? '';

    if (name.isEmpty) {
      return 'Nama lengkap wajib diisi.';
    }

    if (name.length < 2) {
      return 'Nama minimal 2 karakter.';
    }

    return null;
  }

  String? _validateEmail(String? value) {
    final email = value?.trim() ?? '';

    if (email.isEmpty) {
      return 'Email wajib diisi.';
    }

    final pattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

    if (!pattern.hasMatch(email)) {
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

  String? _validateConfirmPassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Konfirmasi kata sandi wajib diisi.';
    }

    if (value != _passwordController.text) {
      return 'Kata sandi tidak cocok.';
    }

    return null;
  }

  Future<void> _handleRegister() async {
    FocusScope.of(context).unfocus();

    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (!_acceptTerms) {
      _showMessage('Silakan setujui syarat dan ketentuan.');
      return;
    }

    final success = await ref
        .read(authControllerProvider.notifier)
        .register(
          displayName: _nameController.text.trim(),
          email: _emailController.text.trim(),
          password: _passwordController.text,
        );

    if (!mounted) return;

    if (success) {
      context.go(AppRoutes.home);
      return;
    }

    final message = ref.read(authControllerProvider).errorMessage;

    if (message != null) {
      _showMessage(message);
    }
  }

  Future<void> _handleGoogleRegister() async {
    if (!_acceptTerms) {
      _showMessage('Silakan setujui syarat dan ketentuan.');
      return;
    }

    final success = await ref
        .read(authControllerProvider.notifier)
        .signInWithGoogle();

    if (!mounted) return;

    if (success) {
      context.go(AppRoutes.home);
      return;
    }

    final message = ref.read(authControllerProvider).errorMessage;

    if (message != null) {
      _showMessage(message);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
      );
  }

  void _goToLogin() {
    context.go(AppRoutes.login);
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authControllerProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.xl,
            AppSpacing.xxl,
            AppSpacing.xl,
            AppSpacing.xxl,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const AuthHeader(),

              const SizedBox(height: 48),

              _buildIntroduction(),

              const SizedBox(height: 24),

              _buildRegisterForm(),

              const SizedBox(height: 20),

              _buildTermsAndConditions(),

              const SizedBox(height: 18),

              PrimaryButton(
                label: 'Buat akun',
                isLoading: authState.isLoading,
                onPressed: _handleRegister,
              ),

              const SizedBox(height: 20),

              const AuthDivider(),

              const SizedBox(height: 20),

              _buildGoogleButton(isLoading: authState.isLoading),

              const SizedBox(height: 18),

              _buildLoginLink(),

              const SizedBox(height: 20),

              _buildSecurityNotice(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildIntroduction() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Buat akun StockTech',
          style: AppTypography.heading1.copyWith(fontSize: 26),
        ),
        const SizedBox(height: 12),
        Text(
          'Daftar untuk mulai menganalisis saham '
          'dan membangun strategi investasimu.',
          style: AppTypography.subtitle.copyWith(fontSize: 14),
        ),
      ],
    );
  }

  Widget _buildRegisterForm() {
    return Form(
      key: _formKey,
      child: Column(
        children: [
          AuthTextField(
            label: 'Nama lengkap',
            hint: 'Nama lengkap kamu',
            controller: _nameController,
            prefixIcon: Icons.person_outline,
            keyboardType: TextInputType.name,
            validator: _validateName,
          ),

          const SizedBox(height: 16),

          AuthTextField(
            label: 'Email',
            hint: 'nama@email.com',
            controller: _emailController,
            prefixIcon: Icons.mail_outline,
            keyboardType: TextInputType.emailAddress,
            validator: _validateEmail,
          ),

          const SizedBox(height: 16),

          AuthTextField(
            label: 'Kata sandi',
            hint: 'Minimal 8 karakter',
            controller: _passwordController,
            prefixIcon: Icons.lock_outline,
            obscureText: _obscurePassword,
            validator: _validatePassword,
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
              ),
            ),
          ),

          const SizedBox(height: 16),

          AuthTextField(
            label: 'Konfirmasi kata sandi',
            hint: 'Masukkan kembali kata sandi',
            controller: _confirmPasswordController,
            prefixIcon: Icons.lock_outline,
            obscureText: _obscureConfirmPassword,
            textInputAction: TextInputAction.done,
            validator: _validateConfirmPassword,
            suffixIcon: IconButton(
              onPressed: () {
                setState(() {
                  _obscureConfirmPassword = !_obscureConfirmPassword;
                });
              },
              icon: Icon(
                _obscureConfirmPassword
                    ? Icons.visibility_outlined
                    : Icons.visibility_off_outlined,
                color: AppColors.textMuted,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTermsAndConditions() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 24,
          height: 24,
          child: Checkbox(
            value: _acceptTerms,
            onChanged: (value) {
              setState(() {
                _acceptTerms = value ?? false;
              });
            },
            activeColor: AppColors.primary,
            side: const BorderSide(color: AppColors.textMuted),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(top: 3),
            child: Text(
              'Saya menyetujui syarat penggunaan dan '
              'kebijakan privasi StockTech.',
              style: AppTypography.caption.copyWith(height: 1.5),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildGoogleButton({required bool isLoading}) {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: OutlinedButton(
        onPressed: isLoading ? null : _handleGoogleRegister,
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

  Widget _buildLoginLink() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text('Sudah punya akun?', style: AppTypography.subtitle),
        TextButton(
          onPressed: _goToLogin,
          child: const Text(
            'Masuk',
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
              'Lindungi akunmu. Jangan pernah membagikan '
              'kata sandi, PIN, atau kode OTP kepada orang lain.',
              style: AppTypography.caption.copyWith(height: 1.5),
            ),
          ),
        ],
      ),
    );
  }
}
