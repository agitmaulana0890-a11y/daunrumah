import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/utils/responsive.dart';
import '../bloc/auth_bloc.dart';
import '../widgets/register_form.dart';

/// Layar 1: Login & Registrasi Multi-Role (single entry).
class AuthPage extends StatefulWidget {
  const AuthPage({super.key});
  @override
  State<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends State<AuthPage> with SingleTickerProviderStateMixin {
  late final _tab = TabController(length: 2, vsync: this);
  final _email = TextEditingController();
  final _pass = TextEditingController();

  @override
  void dispose() {
    _tab.dispose();
    _email.dispose();
    _pass.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return BlocListener<AuthBloc, AuthState>(
      listener: (context, s) {
        if (s is Unauthenticated && s.message != null) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s.message!)));
        }
      },
      child: Scaffold(
        body: SafeArea(
          child: ResponsiveCenter(
            maxWidth: 480,
            child: ListView(padding: const EdgeInsets.all(24), children: [
              const SizedBox(height: 24),
              Icon(Icons.eco_rounded, size: 64, color: cs.primary),
              const SizedBox(height: 8),
              Text('DaunRumah',
                  textAlign: TextAlign.center, style: Theme.of(context).textTheme.headlineMedium),
              Text('Rawat tanaman, temukan bibit terbaik',
                  textAlign: TextAlign.center, style: TextStyle(color: cs.onSurfaceVariant)),
              const SizedBox(height: 24),
              TabBar(controller: _tab, tabs: const [Tab(text: 'Masuk'), Tab(text: 'Daftar')]),
              const SizedBox(height: 20),
              AnimatedBuilder(
                animation: _tab,
                builder: (_, __) => AnimatedSwitcher(
                  duration: const Duration(milliseconds: 250),
                  child: _tab.index == 0 ? _loginForm(context) : const RegisterForm(),
                ),
              ),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _loginForm(BuildContext context) {
    final loading = context.watch<AuthBloc>().state is AuthLoading;
    return Column(key: const ValueKey('login'), children: [
      TextField(
          controller: _email,
          keyboardType: TextInputType.emailAddress,
          decoration: const InputDecoration(labelText: 'Email', prefixIcon: Icon(Icons.mail_outline))),
      const SizedBox(height: 12),
      TextField(
          controller: _pass,
          obscureText: true,
          decoration: const InputDecoration(labelText: 'Kata sandi', prefixIcon: Icon(Icons.lock_outline))),
      const SizedBox(height: 20),
      FilledButton(
        onPressed: loading
            ? null
            : () => context.read<AuthBloc>().add(AuthLoginRequested(_email.text, _pass.text)),
        child: loading
            ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2))
            : const Text('Masuk'),
      ),
      const SizedBox(height: 12),
      OutlinedButton.icon(
        style: OutlinedButton.styleFrom(
            minimumSize: const Size.fromHeight(50),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
        onPressed: loading ? null : () => context.read<AuthBloc>().add(AuthGoogleRequested()),
        icon: const Icon(Icons.g_mobiledata, size: 30),
        label: const Text('Lanjutkan dengan Google'),
      ),
    ]);
  }
}

/// Melengkapi profil bagi akun Google baru (pilih peran).
class CompleteProfilePage extends StatelessWidget {
  const CompleteProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AuthBloc>().state;
    final name = s is AuthNeedsProfile ? s.name : '';
    final email = s is AuthNeedsProfile ? s.email : '';
    return Scaffold(
      appBar: AppBar(
        title: const Text('Lengkapi Profil'),
        actions: [
          TextButton(
              onPressed: () => context.read<AuthBloc>().add(AuthLogoutRequested()),
              child: const Text('Batal'))
        ],
      ),
      body: ResponsiveCenter(
        maxWidth: 480,
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [RegisterForm(withCredentials: false, initialName: name, initialEmail: email)],
        ),
      ),
    );
  }
}
