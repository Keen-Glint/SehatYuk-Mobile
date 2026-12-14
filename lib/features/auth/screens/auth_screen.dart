import 'package:flutter/material.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/brand_logo.dart';
import '../../../core/widgets/status_badge.dart';
import '../models/auth_user.dart';
import '../state/auth_controller.dart';

enum AuthMode { login, register }

class AuthScreen extends StatefulWidget {
  const AuthScreen({
    super.key,
    required this.authController,
    this.initialMode = AuthMode.login,
    this.onAuthenticated,
  });

  final AuthController authController;
  final AuthMode initialMode;
  final VoidCallback? onAuthenticated;

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final GlobalKey<FormState> _loginFormKey = GlobalKey<FormState>();
  final GlobalKey<FormState> _registerFormKey = GlobalKey<FormState>();

  final TextEditingController _loginEmailController = TextEditingController();
  final TextEditingController _loginPasswordController = TextEditingController();

  final TextEditingController _registerNameController = TextEditingController();
  final TextEditingController _registerEmailController = TextEditingController();
  final TextEditingController _registerPasswordController =
      TextEditingController();
  final TextEditingController _registerConfirmController =
      TextEditingController();

  late AuthMode _mode;
  bool _obscureLoginPassword = true;
  bool _obscureRegisterPassword = true;
  bool _obscureRegisterConfirm = true;

  String? _formError;
  String? _successMessage;
  Map<String, List<String>> _fieldErrors = const <String, List<String>>{};

  @override
  void initState() {
    super.initState();
    _mode = widget.initialMode;
  }

  @override
  void dispose() {
    _loginEmailController.dispose();
    _loginPasswordController.dispose();
    _registerNameController.dispose();
    _registerEmailController.dispose();
    _registerPasswordController.dispose();
    _registerConfirmController.dispose();
    super.dispose();
  }

  void _switchMode(AuthMode nextMode) {
    setState(() {
      _mode = nextMode;
      _formError = null;
      _successMessage = null;
      _fieldErrors = const <String, List<String>>{};
    });
  }

  Future<void> _submitLogin() async {
    if (!(_loginFormKey.currentState?.validate() ?? false)) {
      return;
    }

    setState(() {
      _formError = null;
      _successMessage = null;
      _fieldErrors = const <String, List<String>>{};
    });

    try {
      await widget.authController.login(
        email: _loginEmailController.text,
        password: _loginPasswordController.text,
      );
      if (!mounted) return;
      widget.onAuthenticated?.call();
      if (Navigator.of(context).canPop()) {
        Navigator.of(context).pop(true);
      }
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _formError = error.message;
        _fieldErrors = error.fieldErrors;
      });
    }
  }

  Future<void> _submitRegister() async {
    if (!(_registerFormKey.currentState?.validate() ?? false)) {
      return;
    }

    setState(() {
      _formError = null;
      _successMessage = null;
      _fieldErrors = const <String, List<String>>{};
    });

    try {
      final String registeredEmail = _registerEmailController.text.trim();
      await widget.authController.register(
        name: _registerNameController.text,
        email: registeredEmail,
        password: _registerPasswordController.text,
        passwordConfirmation: _registerConfirmController.text,
      );

      if (!mounted) return;
      _registerNameController.clear();
      _registerEmailController.clear();
      _registerPasswordController.clear();
      _registerConfirmController.clear();

      // FR-01 & AC-01: Setelah daftar wajib diarahkan ke mode Login dengan email terisi.
      _loginEmailController.text = registeredEmail;
      _loginPasswordController.clear();

      setState(() {
        _mode = AuthMode.login;
        _formError = null;
        _fieldErrors = const <String, List<String>>{};
        _successMessage =
            'Akun berhasil didaftarkan! Silakan masuk menggunakan email dan kata sandi Anda.';
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _formError = error.message;
        _fieldErrors = error.fieldErrors;
      });
    }
  }

  String? _serverFieldError(String field) {
    final List<String>? list = _fieldErrors[field];
    if (list == null || list.isEmpty) return null;
    return list.first;
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.authController,
      builder: (BuildContext context, _) {
        final AuthUser? user = widget.authController.user;
        final bool isSubmitting = widget.authController.isSubmitting;

        return Scaffold(
          appBar: AppBar(
            title: const BrandLogo(showSubtitle: false),
            bottom: const PreferredSize(
              preferredSize: Size.fromHeight(1),
              child: Divider(height: 1),
            ),
          ),
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 460),
                  child: user != null
                      ? _buildAuthenticatedCard(user, isSubmitting)
                      : _buildAuthFormCard(isSubmitting),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildAuthenticatedCard(AuthUser user, bool isSubmitting) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                CircleAvatar(
                  radius: 22,
                  backgroundColor: AppColors.primarySoft,
                  child: Text(
                    user.name.isNotEmpty ? user.name[0].toUpperCase() : 'U',
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        user.name,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        user.email,
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                StatusBadge(
                  label: user.isAdmin ? 'Admin' : 'Pengguna',
                  tone: user.isAdmin ? BadgeTone.primary : BadgeTone.emerald,
                ),
              ],
            ),
            if (user.profile != null) ...<Widget>[
              const SizedBox(height: 16),
              const Divider(),
              const SizedBox(height: 14),
              const Text(
                'Target Harian Default',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: <Widget>[
                  StatusBadge(
                    label: 'Air ${user.profile!.targetAirMl} ml',
                    tone: BadgeTone.primary,
                  ),
                  StatusBadge(
                    label: 'Tidur ${user.profile!.targetTidurJam} jam',
                    tone: BadgeTone.neutral,
                  ),
                  StatusBadge(
                    label:
                        'Budget ${formatRupiah(user.profile!.budgetHarianDefault)}',
                    tone: BadgeTone.emerald,
                  ),
                ],
              ),
            ],
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: isSubmitting
                    ? null
                    : () async {
                        await widget.authController.logout();
                      },
                icon: const Icon(Icons.logout_rounded, size: 18),
                label: Text(isSubmitting ? 'Memproses...' : 'Keluar dari Akun'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAuthFormCard(bool isSubmitting) {
    final bool isLogin = _mode == AuthMode.login;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            const Align(
              alignment: Alignment.centerLeft,
              child: StatusBadge(
                label: 'Akses Akun SehatYuk',
                tone: BadgeTone.primary,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              isLogin ? 'Masuk ke Akun SehatYuk' : 'Daftar Akun Baru',
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              isLogin
                  ? 'Sinkronkan stok bahan, catatan harian, dan pantauan kebiasaan sehatmu lintas Web & Mobile.'
                  : 'Buat akun untuk mulai memantau stok, rekomendasi 3-Tier, dan ritme sehat harianmu.',
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
                height: 1.45,
              ),
            ),
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: AppColors.surfaceMuted,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: _ModeTabButton(
                      label: 'Masuk',
                      selected: isLogin,
                      onTap: () => _switchMode(AuthMode.login),
                    ),
                  ),
                  Expanded(
                    child: _ModeTabButton(
                      label: 'Daftar',
                      selected: !isLogin,
                      onTap: () => _switchMode(AuthMode.register),
                    ),
                  ),
                ],
              ),
            ),
            if (_successMessage != null) ...<Widget>[
              const SizedBox(height: 14),
              _InlineBanner(
                message: _successMessage!,
                background: AppColors.emeraldBg,
                border: AppColors.emeraldBorder,
                textColor: AppColors.emeraldText,
                icon: Icons.check_circle_outline_rounded,
              ),
            ],
            if (_formError != null) ...<Widget>[
              const SizedBox(height: 14),
              _InlineBanner(
                message: _formError!,
                background: AppColors.roseBg,
                border: AppColors.roseBorder,
                textColor: AppColors.roseText,
                icon: Icons.error_outline_rounded,
              ),
            ],
            const SizedBox(height: 18),
            if (isLogin)
              _buildLoginForm(isSubmitting)
            else
              _buildRegisterForm(isSubmitting),
          ],
        ),
      ),
    );
  }

  Widget _buildLoginForm(bool isSubmitting) {
    return Form(
      key: _loginFormKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          TextFormField(
            key: const Key('login_email_field'),
            controller: _loginEmailController,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            decoration: InputDecoration(
              labelText: 'Email',
              hintText: 'nama@email.com',
              errorText: _serverFieldError('email'),
            ),
            validator: (String? value) {
              final String trimmed = value?.trim() ?? '';
              if (trimmed.isEmpty) {
                return 'Email wajib diisi.';
              }
              if (!trimmed.contains('@')) {
                return 'Format email belum valid.';
              }
              return null;
            },
          ),
          const SizedBox(height: 14),
          TextFormField(
            key: const Key('login_password_field'),
            controller: _loginPasswordController,
            obscureText: _obscureLoginPassword,
            textInputAction: TextInputAction.done,
            onFieldSubmitted: (_) => _submitLogin(),
            decoration: InputDecoration(
              labelText: 'Kata Sandi',
              hintText: 'Masukkan kata sandi',
              errorText: _serverFieldError('password'),
              suffixIcon: IconButton(
                constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
                tooltip: _obscureLoginPassword
                    ? 'Lihat kata sandi'
                    : 'Sembunyikan kata sandi',
                onPressed: () {
                  setState(() {
                    _obscureLoginPassword = !_obscureLoginPassword;
                  });
                },
                icon: Icon(
                  _obscureLoginPassword
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                ),
              ),
            ),
            validator: (String? value) {
              if (value == null || value.isEmpty) {
                return 'Kata sandi wajib diisi.';
              }
              return null;
            },
          ),
          const SizedBox(height: 18),
          ElevatedButton(
            key: const Key('login_submit_button'),
            onPressed: isSubmitting ? null : _submitLogin,
            child: Text(isSubmitting ? 'Memproses...' : 'Masuk'),
          ),
        ],
      ),
    );
  }

  Widget _buildRegisterForm(bool isSubmitting) {
    return Form(
      key: _registerFormKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          TextFormField(
            key: const Key('register_name_field'),
            controller: _registerNameController,
            textInputAction: TextInputAction.next,
            decoration: InputDecoration(
              labelText: 'Nama Lengkap',
              hintText: 'Masukkan nama lengkap',
              errorText: _serverFieldError('name'),
            ),
            validator: (String? value) {
              if (value == null || value.trim().isEmpty) {
                return 'Nama lengkap wajib diisi.';
              }
              return null;
            },
          ),
          const SizedBox(height: 14),
          TextFormField(
            key: const Key('register_email_field'),
            controller: _registerEmailController,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            decoration: InputDecoration(
              labelText: 'Email',
              hintText: 'nama@email.com',
              errorText: _serverFieldError('email'),
            ),
            validator: (String? value) {
              final String trimmed = value?.trim() ?? '';
              if (trimmed.isEmpty) {
                return 'Email wajib diisi.';
              }
              if (!trimmed.contains('@')) {
                return 'Format email belum valid.';
              }
              return null;
            },
          ),
          const SizedBox(height: 14),
          TextFormField(
            key: const Key('register_password_field'),
            controller: _registerPasswordController,
            obscureText: _obscureRegisterPassword,
            textInputAction: TextInputAction.next,
            decoration: InputDecoration(
              labelText: 'Kata Sandi',
              hintText: 'Minimal 8 karakter',
              errorText: _serverFieldError('password'),
              suffixIcon: IconButton(
                constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
                tooltip: _obscureRegisterPassword
                    ? 'Lihat kata sandi'
                    : 'Sembunyikan kata sandi',
                onPressed: () {
                  setState(() {
                    _obscureRegisterPassword = !_obscureRegisterPassword;
                  });
                },
                icon: Icon(
                  _obscureRegisterPassword
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                ),
              ),
            ),
            validator: (String? value) {
              if (value == null || value.length < 8) {
                return 'Kata sandi minimal 8 karakter.';
              }
              return null;
            },
          ),
          const SizedBox(height: 14),
          TextFormField(
            key: const Key('register_confirm_field'),
            controller: _registerConfirmController,
            obscureText: _obscureRegisterConfirm,
            textInputAction: TextInputAction.done,
            onFieldSubmitted: (_) => _submitRegister(),
            decoration: InputDecoration(
              labelText: 'Konfirmasi Kata Sandi',
              hintText: 'Ulangi kata sandi',
              errorText: _serverFieldError('password_confirmation'),
              suffixIcon: IconButton(
                constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
                tooltip: _obscureRegisterConfirm
                    ? 'Lihat kata sandi'
                    : 'Sembunyikan kata sandi',
                onPressed: () {
                  setState(() {
                    _obscureRegisterConfirm = !_obscureRegisterConfirm;
                  });
                },
                icon: Icon(
                  _obscureRegisterConfirm
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                ),
              ),
            ),
            validator: (String? value) {
              if (value != _registerPasswordController.text) {
                return 'Konfirmasi kata sandi tidak cocok.';
              }
              return null;
            },
          ),
          const SizedBox(height: 18),
          ElevatedButton(
            key: const Key('register_submit_button'),
            onPressed: isSubmitting ? null : _submitRegister,
            child: Text(isSubmitting ? 'Mendaftarkan...' : 'Daftar Akun'),
          ),
        ],
      ),
    );
  }
}

class _ModeTabButton extends StatelessWidget {
  const _ModeTabButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        constraints: const BoxConstraints(minHeight: 44),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? AppColors.surface : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          border: selected ? Border.all(color: AppColors.border) : null,
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: selected ? AppColors.primary : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }
}

class _InlineBanner extends StatelessWidget {
  const _InlineBanner({
    required this.message,
    required this.background,
    required this.border,
    required this.textColor,
    required this.icon,
  });

  final String message;
  final Color background;
  final Color border;
  final Color textColor;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(icon, size: 18, color: textColor),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                fontSize: 13,
                color: textColor,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
