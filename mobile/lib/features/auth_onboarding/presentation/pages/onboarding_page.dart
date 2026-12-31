import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/utils/responsive.dart';
import '../bloc/auth_bloc.dart';

/// Layar 2: Post-Login Onboarding Choice (Jalur A / Jalur B).
class OnboardingPage extends StatelessWidget {
  const OnboardingPage({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.read<AuthBloc>().state;
    final name = auth is Authenticated ? auth.user.nama.split(' ').first : '';
    return Scaffold(
      body: SafeArea(
        child: ResponsiveCenter(
          maxWidth: 520,
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const SizedBox(height: 16),
              Text('Halo, $name 👋', style: Theme.of(context).textTheme.headlineMedium),
              const SizedBox(height: 6),
              const Text('Mau mulai dari mana?'),
              const SizedBox(height: 28),
              _ChoiceCard(
                icon: Icons.storefront,
                title: 'Cari & Beli Bibit yang Cocok',
                subtitle: 'Jawab 3 pertanyaan singkat, kami carikan bibit dari mitra nursery.',
                onTap: () => _quiz(context),
              ),
              const SizedBox(height: 16),
              _ChoiceCard(
                icon: Icons.water_drop,
                title: 'Langsung Rawat Tanaman Saya',
                subtitle: 'Daftarkan tanaman yang sudah ada via kamera AI atau input manual.',
                onTap: () {
                  context.read<AuthBloc>().add(AuthOnboardingDone());
                  context.go('/home');
                },
              ),
            ]),
          ),
        ),
      ),
    );
  }

  Future<void> _quiz(BuildContext context) async {
    final result = await showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      isScrollControlled: true,
      builder: (_) => const _QuizSheet(),
    );
    if (result != null && context.mounted) {
      context.read<AuthBloc>().add(AuthOnboardingDone());
      context.go('/market', extra: result);
    }
  }
}

class _ChoiceCard extends StatelessWidget {
  final IconData icon;
  final String title, subtitle;
  final VoidCallback onTap;
  const _ChoiceCard({required this.icon, required this.title, required this.subtitle, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Row(children: [
            CircleAvatar(radius: 28, backgroundColor: cs.primary.withValues(alpha: .12), child: Icon(icon, color: cs.primary, size: 28)),
            const SizedBox(width: 16),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title, style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 4),
                Text(subtitle, style: TextStyle(color: cs.onSurfaceVariant)),
              ]),
            ),
            const Icon(Icons.chevron_right),
          ]),
        ),
      ),
    );
  }
}

class _QuizSheet extends StatefulWidget {
  const _QuizSheet();
  @override
  State<_QuizSheet> createState() => _QuizSheetState();
}

class _QuizSheetState extends State<_QuizSheet> {
  String _light = 'cahaya_tidak_langsung';
  String _water = 'sedang';
  bool _pet = false;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(24, 24, 24, MediaQuery.of(context).viewInsets.bottom + 24),
      child: SingleChildScrollView(
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Kenali ruanganmu', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 16),
          const Text('Pencahayaan ruangan'),
          const SizedBox(height: 8),
          Wrap(spacing: 8, children: [
            for (final e in AppConstants.lightLevels.entries)
              ChoiceChip(label: Text(e.value), selected: _light == e.key, onSelected: (_) => setState(() => _light = e.key)),
          ]),
          const SizedBox(height: 16),
          const Text('Waktu luang untuk menyiram'),
          const SizedBox(height: 8),
          Wrap(spacing: 8, children: [
            for (final e in {'sering': 'Hampir tiap hari', 'sedang': 'Beberapa kali seminggu', 'jarang': 'Seminggu sekali'}.entries)
              ChoiceChip(label: Text(e.value), selected: _water == e.key, onSelected: (_) => setState(() => _water = e.key)),
          ]),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Harus aman untuk hewan peliharaan'),
            value: _pet,
            onChanged: (v) => setState(() => _pet = v),
          ),
          const SizedBox(height: 8),
          FilledButton(
            onPressed: () => Navigator.pop(context, {'cahaya': _light, 'waktu_siram': _water, 'pet_safe': _pet}),
            child: const Text('Lihat Bibit yang Cocok'),
          ),
        ]),
      ),
    );
  }
}
