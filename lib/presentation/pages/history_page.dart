import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:skin_sense/domain/entities/skin_analysis.dart';
import 'package:skin_sense/presentation/cubit/auth_cubit.dart';
import 'package:skin_sense/presentation/cubit/history_cubit.dart';
import 'package:skin_sense/presentation/cubit/navigation_cubit.dart';
import 'package:skin_sense/presentation/pages/auth_page.dart';
import 'package:skin_sense/presentation/pages/history_detail_page.dart';
import 'package:skin_sense/presentation/theme/app_colors.dart';
import 'package:skin_sense/presentation/theme/app_theme.dart';
import 'package:skin_sense/presentation/utils/format.dart';
import 'package:skin_sense/presentation/widgets/app_bars.dart';
import 'package:skin_sense/presentation/widgets/circle_icon_button.dart';
import 'package:skin_sense/presentation/widgets/coming_soon.dart';
import 'package:skin_sense/presentation/widgets/confirm_dialog.dart';
import 'package:skin_sense/presentation/widgets/info_chip.dart';
import 'package:skin_sense/presentation/widgets/ratio_bar.dart';
import 'package:skin_sense/presentation/widgets/soft_card.dart';

class HistoryPage extends StatelessWidget {
  const HistoryPage({super.key});

  @override
  Widget build(BuildContext context) {
    final loggedIn = context.watch<AuthCubit>().state.loggedIn;
    final items = context.watch<HistoryCubit>().state;

    final Widget body;
    if (!loggedIn) {
      body = _Message(
        icon: Icons.lock_outline_rounded,
        title: 'Masuk untuk melihat riwayat',
        message: 'Riwayat scan tersimpan di akunmu. Masuk atau daftar untuk menyimpan hasil analisis.',
        actionLabel: 'Masuk / Daftar',
        onAction: () => Navigator.of(context).push(AuthPage.route()),
      );
    } else if (items.isEmpty) {
      body = _Message(
        icon: Icons.history_rounded,
        title: 'Belum ada riwayat scan',
        message: 'Lakukan scan wajah lalu simpan hasilnya agar muncul di sini.',
        actionLabel: 'Scan Sekarang',
        onAction: () => context.read<NavigationCubit>().select(AppTab.scan),
      );
    } else {
      body = _HistoryList(items: items);
    }

    return Column(
      children: [
        const BrandHeader(title: 'Riwayat'),
        Expanded(child: body),
      ],
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({
    required this.icon,
    required this.title,
    required this.message,
    required this.actionLabel,
    required this.onAction,
  });

  final IconData icon;
  final String title;
  final String message;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(32, 0, 32, kNavClearance),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: const BoxDecoration(color: AppColors.tint, shape: BoxShape.circle),
              child: Icon(icon, size: 30),
            ),
            const SizedBox(height: 16),
            Text(title, style: appText(18, weight: FontWeight.w800), textAlign: TextAlign.center),
            const SizedBox(height: 8),
            Text(message, style: appText(14, color: AppColors.textMuted, height: 1.5), textAlign: TextAlign.center),
            const SizedBox(height: 16),
            OutlinedButton(
              onPressed: onAction,
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(48, 48),
                side: const BorderSide(color: AppColors.navy),
                shape: const StadiumBorder(),
              ),
              child: Text(actionLabel),
            ),
          ],
        ),
      ),
    );
  }
}

class _HistoryList extends StatelessWidget {
  const _HistoryList({required this.items});

  final List<SkinAnalysis> items;

  IconData _typeIcon(SkinType type) => switch (type) {
        SkinType.oily => Icons.water_drop_rounded,
        SkinType.normal => Icons.eco_outlined,
        SkinType.dry => Icons.grain_rounded,
        SkinType.combination => Icons.contrast_rounded,
      };

  Future<void> _delete(BuildContext context, SkinAnalysis a) async {
    final ok = await confirmAction(
      context,
      title: 'Hapus riwayat ini?',
      message: 'Hasil ${a.dominantType.displayName} akan dihapus dari akunmu.',
      confirmLabel: 'Hapus',
    );
    if (!ok || !context.mounted) return;
    await context.read<HistoryCubit>().delete(a.id);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Riwayat dihapus.')));
  }

  @override
  Widget build(BuildContext context) {
    final average = (items.fold<double>(0, (sum, a) => sum + a.confidence) / items.length * 100).round();
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, kNavClearance),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Riwayat Scan', style: appText(28, weight: FontWeight.w800, height: 1.15)),
                    Text(
                      'Catatan perkembangan tipe kulit dan rekomendasi',
                      style: appText(13, color: AppColors.textMuted),
                    ),
                  ],
                ),
              ),
              CircleIconButton(
                icon: Icons.tune_rounded,
                label: 'Filter riwayat',
                onPressed: () => showComingSoon(context, 'Filter riwayat'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(28),
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [AppColors.navyLift, AppColors.navy],
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    InfoChip(
                      label: 'ARSIP AKTIF',
                      dotColor: Colors.white,
                      background: Colors.white.withAlpha(30),
                      foreground: Colors.white,
                      size: 11,
                    ),
                    const Spacer(),
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(color: Colors.white.withAlpha(30), borderRadius: BorderRadius.circular(16)),
                      child: const Icon(Icons.inventory_2_outlined, color: Colors.white),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  '${items.length} Hasil Analisis Tersimpan',
                  style: appText(24, weight: FontWeight.w800, color: Colors.white, height: 1.2),
                ),
                const SizedBox(height: 8),
                Text(
                  'Pantau kestabilan kondisi kulitmu secara berkala untuk penyesuaian rutinitas yang presisi.',
                  style: appText(14, color: Colors.white.withAlpha(225), height: 1.45),
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(color: Colors.white.withAlpha(26), borderRadius: BorderRadius.circular(18)),
                  child: Row(
                    children: [
                      const Icon(Icons.analytics_outlined, size: 18, color: Colors.white),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Rata-rata Keyakinan',
                          style: appText(12, weight: FontWeight.w700, color: Colors.white),
                        ),
                      ),
                      Text('$average%', style: appText(15, weight: FontWeight.w800, color: Colors.white)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          for (final a in items)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: SoftCard(
                radius: 22,
                padding: EdgeInsets.zero,
                child: InkWell(
                  borderRadius: BorderRadius.circular(22),
                  onTap: () => Navigator.of(context).push(HistoryDetailPage.route(a)),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 12, 4, 12),
                    child: Row(
                      children: [
                        Stack(
                          clipBehavior: Clip.none,
                          children: [
                            // [FOTO] placeholder sampai foto scan tersimpan.
                            Container(
                              width: 60,
                              height: 68,
                              decoration: BoxDecoration(color: AppColors.tint, borderRadius: BorderRadius.circular(30)),
                              child: const Icon(Icons.person_outline_rounded, color: AppColors.textMuted),
                            ),
                            Positioned(
                              right: -4,
                              bottom: -4,
                              child: Container(
                                width: 24,
                                height: 24,
                                decoration: BoxDecoration(
                                  color: AppColors.navy,
                                  shape: BoxShape.circle,
                                  border: Border.all(color: Colors.white, width: 2),
                                ),
                                child: Icon(_typeIcon(a.dominantType), size: 12, color: Colors.white),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      a.dominantType.displayName,
                                      style: appText(17, weight: FontWeight.w800),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  if (isNewScan(a.capturedAt)) ...[
                                    const SizedBox(width: 8),
                                    const InfoChip(
                                      label: 'Baru',
                                      background: AppColors.accentTint,
                                      foreground: AppColors.navy,
                                      size: 10,
                                    ),
                                  ],
                                ],
                              ),
                              const SizedBox(height: 2),
                              Text(formatScanTime(a.capturedAt), style: appText(12, color: AppColors.textMuted)),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  Expanded(child: RatioBar(value: a.confidence, label: 'Keyakinan', height: 6)),
                                  const SizedBox(width: 10),
                                  Text(
                                    'Keyakinan ${(a.confidence * 100).round()}%',
                                    style: appText(12, weight: FontWeight.w700),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'Hapus riwayat',
                          onPressed: () => _delete(context, a),
                          icon: const Icon(Icons.delete_outline_rounded),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          const SizedBox(height: 4),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: AppColors.tint, borderRadius: BorderRadius.circular(22)),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: const BoxDecoration(color: AppColors.navy, shape: BoxShape.circle),
                  child: const Icon(Icons.lightbulb_outline_rounded, size: 20, color: Colors.white),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Tips Analisis Rutin', style: appText(14, weight: FontWeight.w800)),
                      const SizedBox(height: 2),
                      Text(
                        'Lakukan pemindaian wajah di pagi hari setelah mencuci muka dan sebelum memakai skincare untuk akurasi tertinggi.',
                        style: appText(12, color: AppColors.textMuted, height: 1.45),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
