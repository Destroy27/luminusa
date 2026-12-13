import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/user_role.dart';
import '../../providers/auth_provider.dart';
import '../../theme/app_spacing.dart';
import '../../utils/validators.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_text_field.dart';
import '../../widgets/auth_layout.dart';
import '../../widgets/role_selector.dart';
import '../../widgets/state_views.dart';

/// Layar pendaftaran akun baru dengan pilihan peran.
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();

  UserRole _role = UserRole.orangTua;

  /// Pesan sukses saat Supabase meminta konfirmasi email.
  String? _confirmationMessage;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    final provider = context.read<AuthProvider>();
    if (provider.isBusy) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final success = await provider.signUp(
      fullName: _nameController.text,
      email: _emailController.text,
      password: _passwordController.text,
      role: _role,
    );
    if (!mounted) return;

    if (!success) return;

    if (provider.noticeMessage != null) {
      // Email konfirmasi diminta: tetap di layar ini dengan pesan jelas.
      setState(() {
        _confirmationMessage = provider.noticeMessage;
      });
      provider.clearMessages();
      return;
    }

    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  void _backToLogin() {
    context.read<AuthProvider>().clearMessages();
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AuthProvider>();
    final error = provider.errorMessage;
    final confirmation = _confirmationMessage;
    final theme = Theme.of(context);

    return AuthLayout(
      title: 'Buat akun',
      subtitle: 'Satu akun untuk mencari pengajar atau menawarkan jasa mengajar.',
      footer: Text(
        'Peran Orang Tua dipakai untuk mencari pengajar. Peran Mahasiswa '
        'Pengajar perlu verifikasi KTM sebelum profil tampil di pencarian.',
        textAlign: TextAlign.center,
        style: theme.textTheme.bodySmall,
      ),
      children: [
        if (!provider.isConfigured) ...[
          InlineMessage(message: provider.setupHint),
          const SizedBox(height: AppSpacing.md),
        ],
        if (confirmation != null) ...[
          InlineMessage(
            message: confirmation,
            kind: MessageKind.success,
          ),
          const SizedBox(height: AppSpacing.md),
          OutlinedButton(
            onPressed: _backToLogin,
            child: const Text('Kembali ke halaman masuk'),
          ),
        ] else ...[
          if (error != null) ...[
            InlineMessage(
              message: error,
              kind: MessageKind.error,
              onDismiss: provider.clearMessages,
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppTextField(
                  label: 'Nama lengkap',
                  hint: 'Nama sesuai KTP atau KTM',
                  controller: _nameController,
                  prefixIcon: Icons.person_outline,
                  textInputAction: TextInputAction.next,
                  textCapitalization: TextCapitalization.words,
                  autofillHints: const [AutofillHints.name],
                  validator: Validators.fullName,
                  enabled: !provider.isBusy,
                ),
                const SizedBox(height: AppSpacing.md),
                AppTextField(
                  label: 'Email',
                  hint: 'nama@email.com',
                  controller: _emailController,
                  prefixIcon: Icons.mail_outline,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.email],
                  validator: Validators.email,
                  enabled: !provider.isBusy,
                ),
                const SizedBox(height: AppSpacing.md),
                AppTextField(
                  label: 'Kata sandi',
                  hint: 'Minimal ${Validators.minPasswordLength} karakter',
                  controller: _passwordController,
                  prefixIcon: Icons.lock_outline,
                  obscureText: true,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.newPassword],
                  validator: Validators.password,
                  enabled: !provider.isBusy,
                ),
                const SizedBox(height: AppSpacing.md),
                AppTextField(
                  label: 'Ulangi kata sandi',
                  controller: _confirmController,
                  prefixIcon: Icons.lock_reset_outlined,
                  obscureText: true,
                  textInputAction: TextInputAction.done,
                  validator: (value) =>
                      Validators.confirmPassword(value, _passwordController.text),
                  onFieldSubmitted: (_) => _submit(),
                  enabled: !provider.isBusy,
                ),
                const SizedBox(height: AppSpacing.lg),
                RoleSelector(
                  selected: _role,
                  onChanged: provider.isBusy
                      ? (_) {}
                      : (role) => setState(() => _role = role),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Akun admin dibuat oleh tim, tidak lewat pendaftaran.',
                  style: theme.textTheme.bodySmall,
                ),
                const SizedBox(height: AppSpacing.lg),
                AppPrimaryButton(
                  label: 'Daftar',
                  icon: Icons.person_add_alt_1,
                  isLoading: provider.isBusy,
                  onPressed: _submit,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text('Sudah punya akun?', style: theme.textTheme.bodySmall),
              TextButton(
                onPressed: provider.isBusy ? null : _backToLogin,
                child: const Text('Masuk'),
              ),
            ],
          ),
        ],
      ],
    );
  }
}
