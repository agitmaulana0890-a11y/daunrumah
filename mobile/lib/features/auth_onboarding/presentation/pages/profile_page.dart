import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/database/offline_sync_service.dart';
import '../../../../core/theme/theme_cubit.dart';
import '../../../../core/utils/responsive.dart';
import '../../../../injection_container.dart';
import '../bloc/auth_bloc.dart';

/// Layar 18 (bagian profil): Light/Dark Mode, status antrean SQLite, Logout.
class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthBloc>().state;
    final user = auth is Authenticated ? auth.user : null;
    final sync = sl<OfflineSyncService>();
    return Scaffold(
      appBar: AppBar(title: const Text('Profil')),
      body: ResponsiveCenter(
        maxWidth: 600,
        child: ListView(padding: const EdgeInsets.all(16), children: [
          Card(
            child: ListTile(
              leading: CircleAvatar(child: Text((user?.nama.isNotEmpty ?? false) ? user!.nama[0].toUpperCase() : '?')),
              title: Text(user?.nama ?? '-'),
              subtitle: Text('${user?.email ?? ''}\n${user?.isNursery == true ? 'Mitra Nursery' : 'Penghobi Tanaman'} • ${user?.kota ?? '-'}'),
              isThreeLine: true,
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: BlocBuilder<ThemeCubit, ThemeMode>(
              builder: (context, mode) => SwitchListTile(
                secondary: const Icon(Icons.dark_mode_outlined),
                title: const Text('Mode Gelap'),
                value: mode == ThemeMode.dark,
                onChanged: context.read<ThemeCubit>().setDark,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: StreamBuilder<int>(
              stream: sync.pendingCount,
              builder: (context, snap) {
                final n = snap.data ?? 0;
                return ListTile(
                  leading: Icon(n == 0 ? Icons.cloud_done_outlined : Icons.cloud_sync_outlined),
                  title: const Text('Sinkronisasi offline (SQLite)'),
                  subtitle: Text(n == 0 ? 'Semua data tersinkron' : '$n item menunggu diunggah'),
                  trailing: TextButton(onPressed: sync.sync, child: const Text('Sinkronkan')),
                );
              },
            ),
          ),
          const SizedBox(height: 24),
          OutlinedButton.icon(
            onPressed: () => context.read<AuthBloc>().add(AuthLogoutRequested()),
            icon: const Icon(Icons.logout),
            label: const Text('Keluar'),
          ),
        ]),
      ),
    );
  }
}
