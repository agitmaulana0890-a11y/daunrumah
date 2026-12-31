import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/cities.dart';
import '../../domain/entities/user_entity.dart';
import '../bloc/auth_bloc.dart';

/// Form pendaftaran multi-role. [withCredentials]=false dipakai untuk melengkapi profil (Google).
class RegisterForm extends StatefulWidget {
  final bool withCredentials;
  final String initialName, initialEmail;
  const RegisterForm(
      {super.key, this.withCredentials = true, this.initialName = '', this.initialEmail = ''});

  @override
  State<RegisterForm> createState() => _RegisterFormState();
}

class _RegisterFormState extends State<RegisterForm> {
  final _key = GlobalKey<FormState>();
  late final _nama = TextEditingController(text: widget.initialName);
  late final _email = TextEditingController(text: widget.initialEmail);
  final _pass = TextEditingController();
  final _nursery = TextEditingController();
  final _alamat = TextEditingController();
  final _kontak = TextEditingController();
  String _role = 'customer';
  City _city = kCities.first;

  @override
  void dispose() {
    for (final c in [_nama, _email, _pass, _nursery, _alamat, _kontak]) {
      c.dispose();
    }
    super.dispose();
  }

  String? _req(String? v) => (v == null || v.trim().isEmpty) ? 'Wajib diisi' : null;

  void _submit() {
    if (!_key.currentState!.validate()) return;
    context.read<AuthBloc>().add(AuthRegisterRequested(RegisterParams(
          nama: _nama.text.trim(),
          email: _email.text.trim(),
          password: widget.withCredentials ? _pass.text : null,
          role: _role,
          kota: _city.name,
          latitude: _city.lat,
          longitude: _city.lng,
          namaNursery: _nursery.text.trim(),
          alamatLengkap: _alamat.text.trim(),
          noKontak: _kontak.text.trim(),
        )));
  }

  @override
  Widget build(BuildContext context) {
    final loading = context.watch<AuthBloc>().state is AuthLoading;
    return Form(
      key: _key,
      child: Column(children: [
        SegmentedButton<String>(
          segments: const [
            ButtonSegment(value: 'customer', icon: Icon(Icons.local_florist), label: Text('Penghobi')),
            ButtonSegment(value: 'nursery', icon: Icon(Icons.storefront), label: Text('Mitra Nursery')),
          ],
          selected: {_role},
          onSelectionChanged: (s) => setState(() => _role = s.first),
        ),
        const SizedBox(height: 16),
        TextFormField(controller: _nama, decoration: const InputDecoration(labelText: 'Nama lengkap'), validator: _req),
        const SizedBox(height: 12),
        if (widget.withCredentials) ...[
          TextFormField(
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            decoration: const InputDecoration(labelText: 'Email'),
            validator: (v) => (v == null || !v.contains('@')) ? 'Email tidak valid' : null,
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _pass,
            obscureText: true,
            decoration: const InputDecoration(labelText: 'Kata sandi (min. 6 karakter)'),
            validator: (v) => (v == null || v.length < 6) ? 'Minimal 6 karakter' : null,
          ),
          const SizedBox(height: 12),
        ],
        DropdownButtonFormField<City>(
          value: _city,
          decoration: const InputDecoration(labelText: 'Kota (untuk cuaca & katalog)'),
          items: kCities.map((c) => DropdownMenuItem(value: c, child: Text(c.name))).toList(),
          onChanged: (c) => setState(() => _city = c!),
        ),
        if (_role == 'nursery') ...[
          const SizedBox(height: 12),
          TextFormField(controller: _nursery, decoration: const InputDecoration(labelText: 'Nama nursery'), validator: _req),
          const SizedBox(height: 12),
          TextFormField(controller: _alamat, decoration: const InputDecoration(labelText: 'Alamat lengkap'), validator: _req),
          const SizedBox(height: 12),
          TextFormField(controller: _kontak, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'No. kontak'), validator: _req),
        ],
        const SizedBox(height: 20),
        FilledButton(
          onPressed: loading ? null : _submit,
          child: loading
              ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2))
              : const Text('Daftar'),
        ),
      ]),
    );
  }
}
