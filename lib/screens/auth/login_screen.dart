import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../../routes/app_routes.dart';
import '../../theme/app_spacing.dart';
import '../../utils/validators.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_text_field.dart';
import '../../widgets/auth_layout.dart';
import '../../widgets/state_views.dart';

/// Layar masuk untuk Orang Tua, Mahasiswa Pengajar, dan Admin.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    final provider = context.read<AuthProvider>();
    if (provider.isBusy) return;

    if (!(_formKey.currentState?.validate() ?? false)) return;

    final success = await provider.signIn(
      email: _emailController.text,
      password: _passwordController.text,
    );
    if (!mounted || !success) return;

    // Kembali ke gerbang autentikasi; di sana HomeScreen ditampilkan.
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AuthProvider>();
    final error = provider.errorMessage;

    return AuthLayout(
      title: 'Masuk',
      subtitle: 'Lanjutkan mencari pengajar atau mengelola sesi belajar.',
      footer: Text(
        'Dengan masuk, laporan belajar anak hanya bisa dibaca oleh Anda dan '
        'pengajar yang menanganinya.',
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.bodySmall,
      ),
      children: [
        if (!provider.isConfigured) ...[
          InlineMessage(message: provider.setupHint),
          const SizedBox(height: AppSpacing.md),
        ],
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
                controller: _passwordController,
                prefixIcon: Icons.lock_outline,
                obscureText: true,
                textInputAction: TextInputAction.done,
                autofillHints: const [AutofillHints.password],
                validator: Validators.password,
                onFieldSubmitted: (_) => _submit(),
                enabled: !provider.isBusy,
              ),
              const SizedBox(height: AppSpacing.lg),
              AppPrimaryButton(
                label: 'Masuk',
                icon: Icons.login,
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
            Text(
              'Belum punya akun?',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            TextButton(
              onPressed: provider.isBusy
                  ? null
                  : () {
                      context.read<AuthProvider>().clearMessages();
                      Navigator.of(context).pushNamed(AppRoutes.register);
                    },
              child: const Text('Daftar di sini'),
            ),
          ],
        ),
      ],
    );
  }
}
