import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/entities/user_entity.dart';
import '../bloc/auth_bloc.dart';
import '../bloc/auth_event.dart';
import '../bloc/auth_state.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _formKey = GlobalKey<FormState>();
  final _namaController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _kotaController = TextEditingController();

  // Nursery-specific controllers
  final _nurseryNameController = TextEditingController();
  final _nurseryCityController = TextEditingController();
  final _nurseryAddressController = TextEditingController();
  final _nurseryPhoneController = TextEditingController();

  String _selectedRole = 'customer';
  bool _obscurePassword = true;

  @override
  void dispose() {
    _namaController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _kotaController.dispose();
    _nurseryNameController.dispose();
    _nurseryCityController.dispose();
    _nurseryAddressController.dispose();
    _nurseryPhoneController.dispose();
    super.dispose();
  }

  NurseryRegistrationParams? _buildNurseryParams() {
    if (_selectedRole != 'nursery') return null;
    return NurseryRegistrationParams(
      namaNursery: _nurseryNameController.text.trim(),
      kota: _nurseryCityController.text.trim(),
      alamatLengkap: _nurseryAddressController.text.trim(),
      noKontak: _nurseryPhoneController.text.trim(),
    );
  }

  void _submitRegister() {
    if (!_formKey.currentState!.validate()) return;
    context.read<AuthBloc>().add(
          AuthRegisterRequested(
            nama: _namaController.text.trim(),
            email: _emailController.text.trim(),
            password: _passwordController.text,
            role: _selectedRole,
            kota: _kotaController.text.trim().isEmpty ? null : _kotaController.text.trim(),
            nursery: _buildNurseryParams(),
          ),
        );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<DaunRumahColors>() ?? DaunRumahColors.light;

    return Scaffold(
      appBar: AppBar(title: const Text('Daftar Akun DaunRumah')),
      body: BlocConsumer<AuthBloc, AuthState>(
        listener: (context, state) {
          if (state is AuthError) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(state.message), backgroundColor: colors.pestRed),
            );
          }
        },
        builder: (context, state) {
          final isLoading = state is AuthLoading;

          return SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Pilih Peran Kamu',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: _RoleChoiceCard(
                            title: 'Penghobi Tanaman',
                            subtitle: 'Rawat koleksi & beli bibit',
                            icon: Icons.yard_rounded,
                            selected: _selectedRole == 'customer',
                            onTap: () => setState(() => _selectedRole = 'customer'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _RoleChoiceCard(
                            title: 'Mitra Kebun Bibit',
                            subtitle: 'Jual bibit & kelola order',
                            icon: Icons.storefront_rounded,
                            selected: _selectedRole == 'nursery',
                            onTap: () => setState(() => _selectedRole = 'nursery'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              'Informasi Akun',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            const SizedBox(height: 14),
                            TextFormField(
                              controller: _namaController,
                              decoration: const InputDecoration(
                                labelText: 'Nama Lengkap',
                                prefixIcon: Icon(Icons.person_outline_rounded),
                              ),
                              validator: (v) =>
                                  (v == null || v.trim().isEmpty) ? 'Nama wajib diisi' : null,
                            ),
                            const SizedBox(height: 12),
                            TextFormField(
                              controller: _emailController,
                              keyboardType: TextInputType.emailAddress,
                              decoration: const InputDecoration(
                                labelText: 'Email',
                                prefixIcon: Icon(Icons.email_outlined),
                              ),
                              validator: (v) => (v == null || !v.contains('@'))
                                  ? 'Email tidak valid'
                                  : null,
                            ),
                            const SizedBox(height: 12),
                            TextFormField(
                              controller: _passwordController,
                              obscureText: _obscurePassword,
                              decoration: InputDecoration(
                                labelText: 'Kata Sandi',
                                prefixIcon: const Icon(Icons.lock_outline_rounded),
                                suffixIcon: IconButton(
                                  icon: Icon(
                                    _obscurePassword
                                        ? Icons.visibility_outlined
                                        : Icons.visibility_off_outlined,
                                  ),
                                  onPressed: () =>
                                      setState(() => _obscurePassword = !_obscurePassword),
                                ),
                              ),
                              validator: (v) => (v == null || v.length < 6)
                                  ? 'Minimal 6 karakter'
                                  : null,
                            ),
                            const SizedBox(height: 12),
                            TextFormField(
                              controller: _kotaController,
                              decoration: const InputDecoration(
                                labelText: 'Kota Domisili (opsional)',
                                prefixIcon: Icon(Icons.location_city_outlined),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    AnimatedSize(
                      duration: const Duration(milliseconds: 260),
                      curve: Curves.easeInOut,
                      child: _selectedRole == 'nursery'
                          ? Padding(
                              padding: const EdgeInsets.only(top: 16),
                              child: Card(
                                child: Padding(
                                  padding: const EdgeInsets.all(18),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.stretch,
                                    children: [
                                      Row(
                                        children: [
                                          Icon(
                                            Icons.store_rounded,
                                            color: colors.soilBrown,
                                          ),
                                          const SizedBox(width: 8),
                                          Text(
                                            'Profil Mitra Kebun Bibit (Nursery)',
                                            style: Theme.of(context).textTheme.titleMedium,
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 14),
                                      TextFormField(
                                        controller: _nurseryNameController,
                                        decoration: const InputDecoration(
                                          labelText: 'Nama Nursery / Kebun',
                                          prefixIcon: Icon(Icons.badge_outlined),
                                        ),
                                        validator: (v) => _selectedRole == 'nursery' &&
                                                (v == null || v.trim().isEmpty)
                                            ? 'Nama nursery wajib diisi'
                                            : null,
                                      ),
                                      const SizedBox(height: 12),
                                      TextFormField(
                                        controller: _nurseryCityController,
                                        decoration: const InputDecoration(
                                          labelText: 'Kota Nursery',
                                          prefixIcon: Icon(Icons.location_on_outlined),
                                        ),
                                        validator: (v) => _selectedRole == 'nursery' &&
                                                (v == null || v.trim().isEmpty)
                                            ? 'Kota nursery wajib diisi'
                                            : null,
                                      ),
                                      const SizedBox(height: 12),
                                      TextFormField(
                                        controller: _nurseryAddressController,
                                        maxLines: 2,
                                        decoration: const InputDecoration(
                                          labelText: 'Alamat Lengkap Pengambilan Bibit',
                                          prefixIcon: Icon(Icons.home_work_outlined),
                                        ),
                                        validator: (v) => _selectedRole == 'nursery' &&
                                                (v == null || v.trim().isEmpty)
                                            ? 'Alamat lengkap wajib diisi'
                                            : null,
                                      ),
                                      const SizedBox(height: 12),
                                      TextFormField(
                                        controller: _nurseryPhoneController,
                                        keyboardType: TextInputType.phone,
                                        decoration: const InputDecoration(
                                          labelText: 'Nomor Kontak / WhatsApp',
                                          prefixIcon: Icon(Icons.phone_outlined),
                                        ),
                                        validator: (v) => _selectedRole == 'nursery' &&
                                                (v == null || v.trim().isEmpty)
                                            ? 'Nomor kontak wajib diisi'
                                            : null,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            )
                          : const SizedBox.shrink(),
                    ),
                    const SizedBox(height: 22),
                    ElevatedButton(
                      onPressed: isLoading ? null : _submitRegister,
                      child: isLoading
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(strokeWidth: 2.2, color: Colors.white),
                            )
                          : Text(
                              _selectedRole == 'nursery'
                                  ? 'Daftar sebagai Mitra Nursery'
                                  : 'Daftar sebagai Penghobi',
                            ),
                    ),
                    const SizedBox(height: 10),
                    TextButton(
                      onPressed: isLoading ? null : () => context.pop(),
                      child: const Text('Sudah punya akun? Masuk di sini'),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _RoleChoiceCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _RoleChoiceCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<DaunRumahColors>() ?? DaunRumahColors.light;
    final primary = Theme.of(context).colorScheme.primary;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: selected ? primary.withValues(alpha: 0.12) : Theme.of(context).cardTheme.color,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: selected ? primary : colors.cardBorder,
            width: selected ? 1.8 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: selected ? primary : colors.soilBrown, size: 28),
            const SizedBox(height: 10),
            Text(
              title,
              style: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 13.5,
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: 11.5),
            ),
          ],
        ),
      ),
    );
  }
}
