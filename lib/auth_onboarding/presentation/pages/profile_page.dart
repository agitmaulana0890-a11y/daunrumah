import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../app_router.dart';
import '../../../../core/auth/auth_session_cubit.dart';
import '../../../../core/constants/api_constants.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/server_url_dialog.dart';
import '../bloc/auth_bloc.dart';
import '../bloc/auth_event.dart';
import '../bloc/auth_state.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  @override
  void initState() {
    super.initState();
    context.read<AuthBloc>().add(const AuthLoadProfileRequested());
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<DaunRumahColors>() ?? DaunRumahColors.light;

    return BlocBuilder<AuthSessionCubit, AuthSessionState>(
      builder: (context, session) {
        return BlocBuilder<AuthBloc, AuthState>(
          builder: (context, authState) {
            final user = authState is AuthAuthenticated ? authState.user : null;
            final displayName = user?.nama ?? session.displayName ?? 'Pengguna DaunRumah';
            final email = user?.email ?? session.email ?? '-';
            final roleLabel = (user?.isNursery ?? session.isNursery)
                ? 'Mitra Kebun Bibit (Nursery)'
                : 'Penghobi Tanaman (Customer)';

            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text('Profil & Pengaturan', style: Theme.of(context).textTheme.headlineMedium),
                const SizedBox(height: 16),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 28,
                          backgroundColor:
                              Theme.of(context).colorScheme.primary.withValues(alpha: 0.16),
                          child: Icon(
                            (user?.isNursery ?? session.isNursery)
                                ? Icons.store_rounded
                                : Icons.person_rounded,
                            color: Theme.of(context).colorScheme.primary,
                            size: 28,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(displayName, style: Theme.of(context).textTheme.titleLarge),
                              const SizedBox(height: 2),
                              Text(email, style: Theme.of(context).textTheme.bodyMedium),
                              const SizedBox(height: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: colors.softSageSurface,
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(color: colors.cardBorder),
                                ),
                                child: Text(
                                  roleLabel,
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                    color: Theme.of(context).colorScheme.primary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (user?.nursery != null) ...[
                  const SizedBox(height: 12),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            user!.nursery!.namaNursery,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${user.nursery!.kota} • ${user.nursery!.noKontak}',
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            user.nursery!.alamatLengkap,
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                if (!(user?.isNursery ?? session.isNursery)) ...[
                  Card(
                    child: Column(
                      children: [
                        ListTile(
                          leading: Icon(Icons.location_on_outlined, color: colors.soilBrown),
                          title: const Text('Lokasi Penempatan di Rumah'),
                          subtitle: const Text('Atur spot cahaya & mode semi-outdoor'),
                          trailing: const Icon(Icons.chevron_right_rounded),
                          onTap: () => context.push(AppRoutes.houseSpots),
                        ),
                        const Divider(height: 1),
                        ListTile(
                          leading: Icon(
                            Icons.menu_book_rounded,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                          title: const Text('Ensiklopedia Spesies Tanaman'),
                          subtitle: const Text('Cari panduan atau generate profil AI'),
                          trailing: const Icon(Icons.chevron_right_rounded),
                          onTap: () => context.push(AppRoutes.speciesCatalog),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
                Card(
                  child: Column(
                    children: [
                      BlocBuilder<ThemeCubit, ThemeMode>(
                        builder: (context, mode) {
                          final isDark = mode == ThemeMode.dark;
                          return SwitchListTile(
                            title: const Text('Mode Gelap (Night Greenhouse)'),
                            subtitle: Text(
                              isDark ? 'Tampilan gelap aktif' : 'Tampilan putih botani aktif',
                            ),
                            secondary: Icon(
                              isDark ? Icons.dark_mode_rounded : Icons.light_mode_rounded,
                            ),
                            value: isDark,
                            onChanged: (_) => context.read<ThemeCubit>().toggleTheme(),
                          );
                        },
                      ),
                      const Divider(height: 1),
                      ListTile(
                        leading: const Icon(Icons.dns_outlined),
                        title: const Text('Alamat Server Backend API'),
                        subtitle: Text(ApiConstants.baseUrl),
                        trailing: const Icon(Icons.edit_outlined),
                        onTap: () async {
                          await showServerUrlDialog(context);
                          if (mounted) setState(() {});
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                OutlinedButton.icon(
                  onPressed: () => context.read<AuthBloc>().add(const AuthLogoutRequested()),
                  icon: Icon(Icons.logout_rounded, color: colors.pestRed),
                  label: Text(
                    'Keluar dari Akun',
                    style: TextStyle(color: colors.pestRed, fontWeight: FontWeight.w700),
                  ),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    side: BorderSide(color: colors.pestRed.withValues(alpha: 0.5)),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }
}
