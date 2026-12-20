import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../app_router.dart';
import '../../../../core/theme/app_theme.dart';
import '../bloc/auth_bloc.dart';
import '../bloc/auth_event.dart';
import '../bloc/auth_state.dart';

class OnboardingChoicePage extends StatefulWidget {
  const OnboardingChoicePage({super.key});

  @override
  State<OnboardingChoicePage> createState() => _OnboardingChoicePageState();
}

class _OnboardingChoicePageState extends State<OnboardingChoicePage> {
  bool _showPathAForm = false;
  int _step = 0;

  String _tingkatCahaya = 'cahaya_tidak_langsung';
  bool _isSemiOutdoor = false;
  String _frekuensiSiram = 'Setiap 3-5 hari sekali';
  bool _isPetSafe = true;

  void _submitAiMatcher() {
    context.read<AuthBloc>().add(
          AuthMatchRoomRequested(
            tingkatCahaya: _tingkatCahaya,
            isSemiOutdoor: _isSemiOutdoor,
            isPetSafe: _isPetSafe,
            catatan: 'Preferensi frekuensi siram pengguna: $_frekuensiSiram',
          ),
        );
  }

  void _choosePathB() {
    context.read<AuthBloc>().add(const AuthCompleteOnboardingRequested());
    context.go(AppRoutes.customerGarden);
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<DaunRumahColors>() ?? DaunRumahColors.light;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Mulai Perjalanan Tanamanmu'),
      ),
      body: BlocConsumer<AuthBloc, AuthState>(
        listener: (context, state) {
          if (state is AuthError) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(state.message), backgroundColor: colors.pestRed),
            );
          } else if (state is AuthRoomMatched) {
            context.go(
              '${AppRoutes.customerMarketplace}?light=${state.selectedLight}&petSafe=${state.selectedPetSafe}',
              extra: state.recommendation,
            );
          }
        },
        builder: (context, state) {
          final isLoading = state is AuthLoading;

          return SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Bagaimana kamu ingin memulai hari ini?',
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Pilih jalur yang sesuai—kamu selalu bisa mengubahnya nanti.',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 20),

                  // Jalur A: Cari & Beli Bibit yang Cocok
                  _PathCard(
                    title: 'Jalur A: Cari & Beli Bibit yang Cocok',
                    subtitle:
                        'Jawab 3 pertanyaan singkat agar Gemini AI mencarikan bibit yang pas dengan ruanganmu di mitra nursery.',
                    icon: Icons.auto_awesome_rounded,
                    accentColor: Theme.of(context).colorScheme.primary,
                    isExpanded: _showPathAForm,
                    onTap: () => setState(() => _showPathAForm = !_showPathAForm),
                    expandedChild: _buildThreeStepForm(isLoading, colors),
                  ),

                  const SizedBox(height: 16),

                  // Jalur B: Langsung Rawat Tanaman di Rumah
                  _PathCard(
                    title: 'Jalur B: Langsung Rawat Tanaman di Rumah',
                    subtitle:
                        'Sudah punya tanaman? Langsung masuk ke Beranda Perawatan dan catat tanaman pertamamu.',
                    icon: Icons.yard_rounded,
                    accentColor: colors.soilBrown,
                    isExpanded: false,
                    onTap: isLoading ? null : _choosePathB,
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildThreeStepForm(bool isLoading, DaunRumahColors colors) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Divider(height: 24),
        Row(
          children: List.generate(3, (index) {
            final active = index <= _step;
            return Expanded(
              child: Container(
                height: 5,
                margin: EdgeInsets.only(right: index < 2 ? 6 : 0),
                decoration: BoxDecoration(
                  color: active
                      ? Theme.of(context).colorScheme.primary
                      : colors.cardBorder,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            );
          }),
        ),
        const SizedBox(height: 16),
        if (_step == 0) ...[
          Text(
            'Langkah 1/3: Pencahayaan Ruangan',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 10),
          _OptionTile(
            title: 'Teduh (Minim Cahaya)',
            subtitle: 'Ruang kerja dalam rumah / jauh dari jendela',
            selected: _tingkatCahaya == 'teduh',
            onTap: () => setState(() => _tingkatCahaya = 'teduh'),
          ),
          _OptionTile(
            title: 'Cahaya Tidak Langsung (Terang)',
            subtitle: 'Dekat jendela ber-gorden tipis atau teras teduh',
            selected: _tingkatCahaya == 'cahaya_tidak_langsung',
            onTap: () => setState(() => _tingkatCahaya = 'cahaya_tidak_langsung'),
          ),
          _OptionTile(
            title: 'Matahari Penuh',
            subtitle: 'Balkon terbuka / halaman terkena sinar langsung',
            selected: _tingkatCahaya == 'matahari_penuh',
            onTap: () => setState(() => _tingkatCahaya = 'matahari_penuh'),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Area Semi-Outdoor (Teras/Balkon)'),
            subtitle: const Text('Aktifkan untuk penyesuaian jadwal hujan'),
            value: _isSemiOutdoor,
            onChanged: (val) => setState(() => _isSemiOutdoor = val),
          ),
        ] else if (_step == 1) ...[
          Text(
            'Langkah 2/3: Waktu Luang Menyiram',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 10),
          _OptionTile(
            title: 'Setiap 2–3 hari sekali',
            subtitle: 'Cocok untuk tanaman tropis berdaun rimbun',
            selected: _frekuensiSiram == 'Setiap 2-3 hari sekali',
            onTap: () => setState(() => _frekuensiSiram = 'Setiap 2-3 hari sekali'),
          ),
          _OptionTile(
            title: 'Setiap 3–5 hari sekali',
            subtitle: 'Perawatan seimbang untuk ruang kerja/tamu',
            selected: _frekuensiSiram == 'Setiap 3-5 hari sekali',
            onTap: () => setState(() => _frekuensiSiram = 'Setiap 3-5 hari sekali'),
          ),
          _OptionTile(
            title: 'Seminggu sekali atau lebih jarang',
            subtitle: 'Cocok untuk yang sibuk (sukulen, lidah mertua, ZZ plant)',
            selected: _frekuensiSiram == 'Seminggu sekali atau lebih jarang',
            onTap: () => setState(() => _frekuensiSiram = 'Seminggu sekali atau lebih jarang'),
          ),
        ] else ...[
          Text(
            'Langkah 3/3: Keamanan Hewan Peliharaan',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 10),
          _OptionTile(
            title: 'Ya, Wajib Aman untuk Kucing/Anjing (Pet-Safe)',
            subtitle: 'Saring spesies yang tidak beracun bila tergigit',
            selected: _isPetSafe,
            onTap: () => setState(() => _isPetSafe = true),
          ),
          _OptionTile(
            title: 'Tidak Ada Hewan Peliharaan di Rumah',
            subtitle: 'Tampilkan seluruh spesies termasuk keluarga Aroid',
            selected: !_isPetSafe,
            onTap: () => setState(() => _isPetSafe = false),
          ),
        ],
        const SizedBox(height: 14),
        Row(
          children: [
            if (_step > 0)
              OutlinedButton(
                onPressed: isLoading ? null : () => setState(() => _step -= 1),
                child: const Text('Kembali'),
              ),
            const Spacer(),
            ElevatedButton.icon(
              onPressed: isLoading
                  ? null
                  : () {
                      if (_step < 2) {
                        setState(() => _step += 1);
                      } else {
                        _submitAiMatcher();
                      }
                    },
              icon: isLoading
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : Icon(_step < 2 ? Icons.arrow_forward_rounded : Icons.auto_awesome_rounded),
              label: Text(_step < 2 ? 'Lanjut' : 'Carikan Bibit dengan AI'),
            ),
          ],
        ),
      ],
    );
  }
}

class _PathCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color accentColor;
  final bool isExpanded;
  final VoidCallback? onTap;
  final Widget? expandedChild;

  const _PathCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.accentColor,
    required this.isExpanded,
    this.onTap,
    this.expandedChild,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: accentColor.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(icon, color: accentColor, size: 26),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title, style: Theme.of(context).textTheme.titleMedium),
                        const SizedBox(height: 4),
                        Text(subtitle, style: Theme.of(context).textTheme.bodyMedium),
                      ],
                    ),
                  ),
                  Icon(
                    expandedChild != null
                        ? (isExpanded
                            ? Icons.keyboard_arrow_up_rounded
                            : Icons.keyboard_arrow_down_rounded)
                        : Icons.chevron_right_rounded,
                  ),
                ],
              ),
              if (isExpanded && expandedChild != null) expandedChild!,
            ],
          ),
        ),
      ),
    );
  }
}

class _OptionTile extends StatelessWidget {
  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  const _OptionTile({
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    final colors = Theme.of(context).extension<DaunRumahColors>() ?? DaunRumahColors.light;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: selected ? primary.withValues(alpha: 0.1) : colors.softSageSurface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: selected ? primary : colors.cardBorder,
          width: selected ? 1.6 : 1,
        ),
      ),
      child: ListTile(
        onTap: onTap,
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
        subtitle: Text(subtitle, style: const TextStyle(fontSize: 12)),
        trailing: Icon(
          selected ? Icons.check_circle_rounded : Icons.circle_outlined,
          color: selected ? primary : null,
        ),
      ),
    );
  }
}
