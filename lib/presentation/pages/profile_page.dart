import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:skin_sense/presentation/cubit/auth_cubit.dart';
import 'package:skin_sense/presentation/cubit/history_cubit.dart';
import 'package:skin_sense/presentation/cubit/navigation_cubit.dart';
import 'package:skin_sense/presentation/pages/auth_page.dart';
import 'package:skin_sense/presentation/theme/app_colors.dart';
import 'package:skin_sense/presentation/theme/app_theme.dart';
import 'package:skin_sense/presentation/widgets/app_bars.dart';
import 'package:skin_sense/presentation/widgets/coming_soon.dart';
import 'package:skin_sense/presentation/widgets/confirm_dialog.dart';
import 'package:skin_sense/presentation/widgets/info_chip.dart';
import 'package:skin_sense/presentation/widgets/primary_button.dart';
import 'package:skin_sense/presentation/widgets/soft_card.dart';
import 'package:skin_sense/presentation/widgets/stat_tile.dart';

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  void _info(BuildContext context, String title, String message) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title, style: appText(18, weight: FontWeight.w800)),
        content: Text(message, style: appText(14, height: 1.5)),
        actions: [TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Mengerti'))],
      ),
    );
  }

  Future<void> _endSession(BuildContext context, bool loggedIn) async {
    final ok = await confirmAction(
      context,
      title: loggedIn ? 'Keluar dari akun?' : 'Reset sesi tamu?',
      message: loggedIn
          ? 'Riwayat tetap tersimpan di akunmu dan bisa dibuka lagi setelah masuk.'
          : 'Data sementara di perangkat ini akan dihapus.',
      confirmLabel: loggedIn ? 'Keluar' : 'Reset',
    );
    if (!ok || !context.mounted) return;
    context.read<AuthCubit>().logout();
    context.read<NavigationCubit>().select(AppTab.home);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(loggedIn ? 'Kamu sudah keluar.' : 'Sesi tamu direset.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthCubit>().state;
    final history = context.watch<HistoryCubit>().state;
    final savedProducts = history.fold<int>(0, (n, a) => n + a.products.where((p) => p.isSaved).length);
    final loggedIn = auth.loggedIn;

    return Column(
      children: [
        const BrandHeader(title: 'Profil'),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, kNavClearance),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(child: Text('Profil & Pengaturan', style: appText(26, weight: FontWeight.w800, height: 1.15))),
                    const SizedBox(width: 8),
                    InfoChip(
                      label: loggedIn ? 'AKUN AKTIF' : 'MODE TAMU',
                      dotColor: loggedIn ? AppColors.accent : AppColors.textMuted,
                      background: Colors.white,
                      size: 10,
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text('Kelola akun, privasi, dan preferensi kulitmu', style: appText(14, color: AppColors.textMuted)),
                const SizedBox(height: 16),
                SoftCard(
                  lifted: true,
                  radius: 28,
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          // [FOTO] placeholder; foto profil belum bisa diubah.
                          Container(
                            width: 64,
                            height: 64,
                            decoration: const BoxDecoration(color: AppColors.tint, shape: BoxShape.circle),
                            child: const Icon(Icons.person_outline_rounded, size: 30, color: AppColors.textMuted),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  loggedIn ? auth.email!.split('@').first : 'Pengguna Tamu',
                                  style: appText(20, weight: FontWeight.w800),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                Text(
                                  loggedIn ? auth.email! : 'Belum terhubung ke akun',
                                  style: appText(12, color: AppColors.textMuted),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      if (!loggedIn) ...[
                        const SizedBox(height: 16),
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(color: AppColors.tint, borderRadius: BorderRadius.circular(16)),
                          child: Row(
                            children: [
                              const Icon(Icons.cloud_sync_outlined, size: 20),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  'Masuk untuk menyimpan riwayat scan dan produk favoritmu.',
                                  style: appText(13, height: 1.4),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        PrimaryButton(
                          label: 'Masuk / Hubungkan Akun',
                          leading: Icons.login_rounded,
                          onPressed: () => Navigator.of(context).push(AuthPage.route()),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: StatTile(icon: Icons.crop_free_rounded, label: 'ANALISIS', value: '${history.length} Scan Tersimpan'),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: StatTile(icon: Icons.bookmark_rounded, label: 'DISIMPAN', value: '$savedProducts Skincare'),
                    ),
                  ],
                ),
                const SizedBox(height: 22),
                const _SectionLabel('PREFERENSI & DATA'),
                SoftCard(
                  radius: 24,
                  padding: EdgeInsets.zero,
                  child: Column(
                    children: [
                      _SettingsRow(
                        icon: Icons.privacy_tip_outlined,
                        title: 'Privasi & Data',
                        subtitle: 'Kelola izin & hapus semua foto saya',
                        onTap: () => showComingSoon(context, 'Pengaturan privasi'),
                      ),
                      const Divider(height: 1, indent: 72, color: AppColors.line),
                      _SettingsRow(
                        icon: Icons.bookmarks_outlined,
                        title: 'Produk Tersimpan',
                        subtitle: '$savedProducts produk dalam daftar keinginan',
                        trailing: InfoChip(label: '$savedProducts Item', size: 10),
                        onTap: () => showComingSoon(context, 'Daftar produk tersimpan'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 22),
                const _SectionLabel('INFORMASI & EDUKASI'),
                SoftCard(
                  radius: 24,
                  padding: EdgeInsets.zero,
                  child: Column(
                    children: [
                      _SettingsRow(
                        icon: Icons.info_outline_rounded,
                        title: 'Tentang SkinSense',
                        subtitle: 'Versi 0.1.0 • Model AI Dermatologi',
                        onTap: () => _info(
                          context,
                          'Tentang SkinSense',
                          'SkinSense ID versi 0.1.0. Aplikasi edukasi tipe kulit dengan klasifikasi CNN dan rekomendasi perawatan.',
                        ),
                      ),
                      const Divider(height: 1, indent: 72, color: AppColors.line),
                      _SettingsRow(
                        icon: Icons.medical_information_outlined,
                        title: 'Disclaimer Medis',
                        subtitle: 'Panduan edukasi & bukan pengganti dokter',
                        onTap: () => _info(
                          context,
                          'Disclaimer Medis',
                          'Informasi dan hasil analisis di SkinSense ID bersifat edukatif dan bukan pengganti diagnosis atau saran dokter spesialis kulit.',
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 22),
                SoftCard(
                  radius: 24,
                  padding: EdgeInsets.zero,
                  child: _SettingsRow(
                    icon: Icons.logout_rounded,
                    title: loggedIn ? 'Keluar' : 'Reset Sesi Tamu',
                    subtitle: loggedIn ? 'Akhiri sesi akunmu di perangkat ini' : 'Hapus data sementara di perangkat ini',
                    trailing: const Icon(Icons.restart_alt_rounded),
                    onTap: () => _endSession(context, loggedIn),
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(color: AppColors.tint, borderRadius: BorderRadius.circular(22)),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.health_and_safety_outlined, size: 20),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'SkinSense mengedepankan keamanan privasi. Hasil analisis foto tidak pernah disebarluaskan tanpa persetujuan eksplisit Anda.',
                          style: appText(13, height: 1.5),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                Center(
                  child: Text(
                    'SkinSense ID v0.1.0 • Informasi bersifat edukatif, bukan diagnosis medis.',
                    textAlign: TextAlign.center,
                    style: appText(11, weight: FontWeight.w600, color: AppColors.textMuted, height: 1.5),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 0, 0, 10),
      child: Text(text, style: appText(11, weight: FontWeight.w700, color: AppColors.textMuted, spacing: 0.6)),
    );
  }
}

class _SettingsRow extends StatelessWidget {
  const _SettingsRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.trailing,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(24),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: const BoxDecoration(color: AppColors.tint, shape: BoxShape.circle),
              child: Icon(icon, size: 22),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: appText(15, weight: FontWeight.w800)),
                  Text(
                    subtitle,
                    style: appText(12, color: AppColors.textMuted),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            trailing ?? const Icon(Icons.chevron_right_rounded),
            if (trailing is InfoChip) const Icon(Icons.chevron_right_rounded),
          ],
        ),
      ),
    );
  }
}
