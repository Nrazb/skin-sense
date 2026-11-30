import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:skin_sense/domain/entities/skin_analysis.dart';
import 'package:skin_sense/presentation/cubit/history_cubit.dart';
import 'package:skin_sense/presentation/theme/app_colors.dart';
import 'package:skin_sense/presentation/theme/app_theme.dart';
import 'package:skin_sense/presentation/utils/format.dart';
import 'package:skin_sense/presentation/widgets/app_bars.dart';
import 'package:skin_sense/presentation/widgets/confirm_dialog.dart';
import 'package:skin_sense/presentation/widgets/info_chip.dart';
import 'package:skin_sense/presentation/widgets/probability_row.dart';
import 'package:skin_sense/presentation/widgets/ratio_bar.dart';
import 'package:skin_sense/presentation/widgets/sky_background.dart';
import 'package:skin_sense/presentation/widgets/soft_card.dart';

class HistoryDetailPage extends StatelessWidget {
  const HistoryDetailPage({super.key, required this.analysis});

  final SkinAnalysis analysis;

  static Route<void> route(SkinAnalysis analysis) =>
      MaterialPageRoute(builder: (_) => HistoryDetailPage(analysis: analysis));

  Future<void> _delete(BuildContext context) async {
    final ok = await confirmAction(
      context,
      title: 'Hapus riwayat ini?',
      message: 'Hasil ${analysis.dominantType.displayName} akan dihapus dari akunmu.',
      confirmLabel: 'Hapus',
    );
    if (!ok || !context.mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    await context.read<HistoryCubit>().delete(analysis.id);
    if (!context.mounted) return;
    Navigator.of(context).pop();
    messenger.showSnackBar(const SnackBar(content: Text('Riwayat dihapus.')));
  }

  @override
  Widget build(BuildContext context) {
    final a = analysis;
    return SkyBackground(
      child: Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              const ResultTopBar(title: 'Hasil Analisis'),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _Hero(analysis: a),
                      const SizedBox(height: 16),
                      SoftCard(
                        radius: 24,
                        padding: const EdgeInsets.all(18),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                const Icon(Icons.bar_chart_rounded, size: 20),
                                const SizedBox(width: 8),
                                Expanded(child: Text('Probabilitas Tiap Kelas', style: appText(16, weight: FontWeight.w800))),
                                const InfoChip(label: 'CNN Model', size: 10),
                              ],
                            ),
                            const SizedBox(height: 16),
                            for (final entry in a.ranked) ...[
                              ProbabilityRow(type: entry.key, value: entry.value, dominant: entry.key == a.dominantType),
                              const SizedBox(height: 14),
                            ],
                            const Divider(color: AppColors.line),
                            const SizedBox(height: 8),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Icon(Icons.info_outline_rounded, size: 16, color: AppColors.textMuted),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    'Analisis berdasarkan model CNN pada area T-Zone dan U-Zone wajah.',
                                    style: appText(12, color: AppColors.textMuted, height: 1.4),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      _Routines(analysis: a),
                      const SizedBox(height: 16),
                      _Products(products: a.products),
                      const SizedBox(height: 20),
                      OutlinedButton.icon(
                        onPressed: () => _delete(context),
                        icon: const Icon(Icons.delete_outline_rounded),
                        label: const Text('Hapus Riwayat'),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(56),
                          foregroundColor: AppColors.navy,
                          side: const BorderSide(color: AppColors.navy, width: 1.4),
                          shape: const StadiumBorder(),
                          textStyle: appText(15, weight: FontWeight.w800),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.person_outline_rounded, size: 14, color: AppColors.textMuted),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              'Riwayat ini tersimpan di akun yang sedang masuk.',
                              style: appText(12, color: AppColors.textMuted),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero({required this.analysis});

  final SkinAnalysis analysis;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.navyLift, AppColors.navy],
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  // [FOTO] placeholder sampai foto scan tersimpan.
                  Container(
                    width: 64,
                    height: 76,
                    decoration: BoxDecoration(color: Colors.white.withAlpha(30), borderRadius: BorderRadius.circular(32)),
                    child: const Icon(Icons.person_outline_rounded, color: Colors.white),
                  ),
                  Positioned(
                    right: -4,
                    bottom: -2,
                    child: Container(
                      width: 24,
                      height: 24,
                      decoration: BoxDecoration(
                        color: AppColors.accent,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 2),
                      ),
                      child: const Icon(Icons.check_rounded, size: 13, color: Colors.white),
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 18),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    InfoChip(
                      label: 'HASIL ANALISIS DERMATOLOGI',
                      dotColor: AppColors.accent,
                      background: Colors.white.withAlpha(30),
                      foreground: Colors.white,
                      size: 10,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      analysis.dominantType.displayName,
                      style: appText(26, weight: FontWeight.w800, color: Colors.white, height: 1.1),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${formatScanTime(analysis.capturedAt)} • ID: #${analysis.id}',
                      style: appText(12, color: Colors.white.withAlpha(215)),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Divider(color: Colors.white.withAlpha(40)),
          const SizedBox(height: 6),
          Row(
            children: [
              const Icon(Icons.psychology_alt_outlined, size: 18, color: Colors.white),
              const SizedBox(width: 8),
              Expanded(child: Text('Estimasi Model AI', style: appText(13, weight: FontWeight.w600, color: Colors.white))),
              InfoChip(
                label: 'Keyakinan ${(analysis.confidence * 100).round()}%',
                background: Colors.white.withAlpha(30),
                foreground: Colors.white,
                size: 12,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Routines extends StatelessWidget {
  const _Routines({required this.analysis});

  final SkinAnalysis analysis;

  Widget _badge(int number) => Container(
        width: 22,
        height: 22,
        alignment: Alignment.center,
        decoration: const BoxDecoration(color: AppColors.navy, shape: BoxShape.circle),
        child: Text('$number', style: appText(11, weight: FontWeight.w800, color: Colors.white)),
      );

  Widget _morningChip(List<RoutineStep> steps, int i) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        decoration: BoxDecoration(color: AppColors.tint, borderRadius: BorderRadius.circular(14)),
        child: Row(
          children: [
            _badge(i + 1),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                steps[i].title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: appText(12, weight: FontWeight.w600),
              ),
            ),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    final morning = analysis.morningRoutine;
    final night = analysis.nightRoutine;
    return SoftCard(
      radius: 24,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.event_note_outlined, size: 20),
              const SizedBox(width: 8),
              Text('Rutinitas Perawatan Tersimpan', style: appText(16, weight: FontWeight.w800)),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              const Icon(Icons.wb_sunny_outlined, size: 18),
              const SizedBox(width: 8),
              Expanded(child: Text('Rutinitas Pagi', style: appText(14, weight: FontWeight.w700))),
              InfoChip(label: '${morning.length} Langkah', size: 10),
            ],
          ),
          const SizedBox(height: 10),
          for (var r = 0; r < morning.length; r += 2)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: [
                  Expanded(child: _morningChip(morning, r)),
                  const SizedBox(width: 8),
                  Expanded(child: r + 1 < morning.length ? _morningChip(morning, r + 1) : const SizedBox()),
                ],
              ),
            ),
          const SizedBox(height: 18),
          Row(
            children: [
              const Icon(Icons.nightlight_outlined, size: 18),
              const SizedBox(width: 8),
              Expanded(child: Text('Rutinitas Malam', style: appText(14, weight: FontWeight.w700))),
              InfoChip(label: '${night.length} Langkah', size: 10),
            ],
          ),
          const SizedBox(height: 10),
          for (var i = 0; i < night.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                decoration: BoxDecoration(color: AppColors.tint, borderRadius: BorderRadius.circular(14)),
                child: Row(
                  children: [
                    _badge(i + 1),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        night[i].title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: appText(12, weight: FontWeight.w600),
                      ),
                    ),
                    const SizedBox(width: 8),
                    if (night[i].frequency != null)
                      InfoChip(
                        label: night[i].frequency!,
                        background: AppColors.accentTint,
                        foreground: AppColors.navy,
                        size: 10,
                      )
                    else if (night[i].tag != null)
                      Text(night[i].tag!, style: appText(11, weight: FontWeight.w700, color: AppColors.textMuted)),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _Products extends StatelessWidget {
  const _Products({required this.products});

  final List<ProductRecommendation> products;

  @override
  Widget build(BuildContext context) {
    return SoftCard(
      radius: 24,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.verified_user_outlined, size: 20),
              const SizedBox(width: 8),
              Expanded(child: Text('Produk Rekomendasi Terpilih', style: appText(16, weight: FontWeight.w800))),
              Text('${products.length} Formula Cocok', style: appText(11, weight: FontWeight.w700, color: AppColors.textMuted)),
            ],
          ),
          const SizedBox(height: 16),
          for (var i = 0; i < products.length; i++)
            Padding(
              padding: EdgeInsets.only(bottom: i == products.length - 1 ? 0 : 16),
              child: Row(
                children: [
                  // [FOTO] placeholder kemasan produk.
                  Stack(
                    children: [
                      Container(
                        width: 64,
                        height: 64,
                        decoration: BoxDecoration(color: AppColors.tint, borderRadius: BorderRadius.circular(14)),
                        child: const Icon(Icons.science_outlined, color: AppColors.textMuted),
                      ),
                      Positioned(
                        top: 4,
                        left: 4,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(color: AppColors.navy, borderRadius: BorderRadius.circular(8)),
                          child: Text('#${i + 1}', style: appText(10, weight: FontWeight.w800, color: Colors.white)),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(child: Text(products[i].name, style: appText(15, weight: FontWeight.w800))),
                            Icon(
                              products[i].isSaved ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
                              size: 22,
                              color: AppColors.accent,
                              semanticLabel: products[i].isSaved ? 'Tersimpan' : 'Belum disimpan',
                            ),
                          ],
                        ),
                        Text(formatRupiah(products[i].priceRupiah), style: appText(13, color: AppColors.textMuted)),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(child: RatioBar(value: products[i].matchPercent / 100, label: 'Kecocokan', height: 6)),
                            const SizedBox(width: 10),
                            Text('Match ${products[i].matchPercent}%', style: appText(11, weight: FontWeight.w800)),
                          ],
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
