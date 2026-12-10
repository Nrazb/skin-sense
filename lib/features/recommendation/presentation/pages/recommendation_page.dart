import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:skinsense/core/theme/app_theme.dart';
import 'package:skinsense/core/utils/formatters.dart';
import 'package:skinsense/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:skinsense/features/auth/presentation/pages/auth_page.dart';
import 'package:skinsense/features/history/domain/entities/history_record.dart';
import 'package:skinsense/features/history/presentation/cubit/history_cubit.dart';
import 'package:skinsense/features/profile/domain/entities/user_profile.dart';
import 'package:skinsense/features/recommendation/domain/entities/recommendation.dart';
import 'package:skinsense/features/recommendation/domain/usecases/generate_recommendation_usecase.dart';
import 'package:skinsense/features/recommendation/presentation/cubit/recommendation_cubit.dart';
import 'package:skinsense/features/recommendation/presentation/widgets/product_tile.dart';
import 'package:skinsense/features/scan/domain/entities/skin_analysis.dart';
import 'package:skinsense/shared/widgets/disclaimer_banner.dart';
import 'package:skinsense/shared/widgets/section_card.dart';

class RecommendationPage extends StatelessWidget {
  const RecommendationPage({
    super.key,
    required this.analysis,
    required this.profile,
    this.isFromHistory = false,
  });

  final SkinAnalysis analysis;
  final UserProfile profile;
  final bool isFromHistory;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (ctx) => RecommendationCubit(
        useCase: ctx.read<GenerateRecommendationUseCase>(),
      )..generate(analysis, profile),
      child: Scaffold(
        backgroundColor: AppTheme.pearl,
        appBar: AppBar(title: const Text('Rekomendasi Perawatan')),
        body: BlocBuilder<RecommendationCubit, RecommendationState>(
          builder: (context, state) {
            switch (state.status) {
              case RecommendationStatus.loading:
                return const Center(
                  child: CircularProgressIndicator(color: AppTheme.coral),
                );
              case RecommendationStatus.failure:
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(state.message ?? 'Terjadi kesalahan.'),
                  ),
                );
              case RecommendationStatus.success:
                return _Body(
                  analysis: analysis,
                  profile: profile,
                  rec: state.recommendation!,
                  isFromHistory: isFromHistory,
                );
            }
          },
        ),
      ),
    );
  }
}

class _Body extends StatefulWidget {
  const _Body({
    required this.analysis,
    required this.profile,
    required this.rec,
    required this.isFromHistory,
  });

  final SkinAnalysis analysis;
  final UserProfile profile;
  final Recommendation rec;
  final bool isFromHistory;

  @override
  State<_Body> createState() => _BodyState();
}

class _BodyState extends State<_Body> {
  int _tabIndex = 0;
  bool _saved = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _saved = widget.isFromHistory;
  }

  Future<void> _onSaveToHistoryPressed() async {
    if (_saved || _saving) return;

    final authCubit = context.read<AuthCubit>();
    if (!authCubit.state.isAuthenticated) {
      final loggedIn = await AuthPage.promptLogin(
        context,
        subtitle:
            'Masuk atau daftar akun terlebih dahulu untuk menyimpan hasil scan wajah ini ke riwayat pribadimu.',
      );
      if (!loggedIn || !mounted) return;
    }

    final user = context.read<AuthCubit>().state.user;
    if (user == null) return;

    setState(() => _saving = true);
    await context.read<HistoryCubit>().add(
      HistoryRecord(analysis: widget.analysis, profile: widget.profile),
      userId: user.id,
    );

    if (!mounted) return;
    setState(() {
      _saving = false;
      _saved = true;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: AppTheme.emerald,
        behavior: SnackBarBehavior.floating,
        content: Text(
          'Hasil scan berhasil disimpan ke riwayat akun ${user.username}!',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final type = widget.analysis.skinType;
    final rec = widget.rec;
    final selectedCatsText = widget.profile.preferredCategories.join(', ');

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 6, 20, 28),
      children: [
        // Header Ringkasan Hasil
        Container(
          margin: const EdgeInsets.only(bottom: 14),
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [AppTheme.navy, AppTheme.navyMid],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(22),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.coral,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      'Kulit ${type.label}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Text(
                    'Keyakinan ${Formatters.percent(widget.analysis.confidence)}',
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.85),
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    '• Sensitivitas ${widget.profile.sensitivity}/5',
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.8),
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              const Text(
                'Hasil Rekomendasi',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
              if (selectedCatsText.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  'Kategori: $selectedCatsText',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.82),
                    fontSize: 12,
                  ),
                ),
              ],
            ],
          ),
        ),

        // Segmented Toggle: Perawatan vs Peringkat Produk
        Container(
          margin: const EdgeInsets.only(bottom: 14),
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(26),
            border: Border.all(color: AppTheme.border),
          ),
          child: Row(
            children: [
              Expanded(
                child: _SegmentButton(
                  label: 'Perawatan',
                  icon: Icons.spa_outlined,
                  selected: _tabIndex == 0,
                  onTap: () => setState(() => _tabIndex = 0),
                ),
              ),
              Expanded(
                child: _SegmentButton(
                  label: 'Peringkat Produk',
                  icon: Icons.shopping_bag_outlined,
                  selected: _tabIndex == 1,
                  onTap: () => setState(() => _tabIndex = 1),
                ),
              ),
            ],
          ),
        ),

        if (_tabIndex == 0) ...[
          if (rec.treatments.isEmpty)
            const SectionCard(
              child: Text(
                'Belum ada rekomendasi perawatan tersedia.',
                style: TextStyle(fontSize: 12.5, color: AppTheme.slate),
              ),
            )
          else
            for (final treatment in rec.treatments)
              _TreatmentTile(item: treatment),
        ] else ...[
          if (rec.products.isEmpty)
            SectionCard(
              child: Text(
                'Tidak ada produk untuk kategori ($selectedCatsText) yang sesuai filter bahan.',
                style: const TextStyle(fontSize: 12.5, color: AppTheme.slate),
              ),
            )
          else
            for (final item in rec.products) ProductTile(item: item),
        ],

        const SizedBox(height: 8),
        const DisclaimerBanner(),
        const SizedBox(height: 16),

        if (!widget.isFromHistory) ...[
          FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: _saved ? AppTheme.emerald : AppTheme.coral,
            ),
            onPressed: (_saved || _saving) ? null : _onSaveToHistoryPressed,
            icon: _saving
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2,
                    ),
                  )
                : Icon(
                    _saved
                        ? Icons.check_circle_rounded
                        : Icons.bookmark_add_rounded,
                    size: 19,
                  ),
            label: Text(
              _saved ? 'Tersimpan di Riwayat' : 'Simpan Hasil Scan ke Riwayat',
            ),
          ),
          const SizedBox(height: 10),
        ],

        OutlinedButton.icon(
          onPressed: () => Navigator.of(context).popUntil((r) => r.isFirst),
          icon: const Icon(Icons.home_rounded, size: 18),
          label: const Text('Kembali ke Beranda'),
        ),
      ],
    );
  }
}

class _TreatmentTile extends StatelessWidget {
  const _TreatmentTile({required this.item});

  final TreatmentRecommendation item;

  @override
  Widget build(BuildContext context) {
    final isTop = item.rank == 1;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isTop ? AppTheme.navy : AppTheme.border,
          width: isTop ? 1.5 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: AppTheme.navy.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: isTop ? AppTheme.navy : AppTheme.ice,
              borderRadius: BorderRadius.circular(11),
            ),
            alignment: Alignment.center,
            child: Text(
              '#${item.rank}',
              style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 13,
                color: isTop ? Colors.white : AppTheme.navy,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (item.categoryLabel.isNotEmpty)
                  Container(
                    margin: const EdgeInsets.only(bottom: 4),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.ice,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      item.categoryLabel,
                      style: const TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.navy,
                      ),
                    ),
                  ),
                Text(
                  item.name,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                    color: AppTheme.navy,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  item.description,
                  style: const TextStyle(
                    fontSize: 12.5,
                    height: 1.4,
                    color: AppTheme.slate,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: isTop ? AppTheme.coralSoft : AppTheme.ice,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              children: [
                Text(
                  Formatters.percent(item.score),
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: isTop ? AppTheme.coral : AppTheme.navy,
                  ),
                ),
                const Text(
                  'cocok',
                  style: TextStyle(fontSize: 10.5, color: AppTheme.slate),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SegmentButton extends StatelessWidget {
  const _SegmentButton({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 11),
        decoration: BoxDecoration(
          color: selected ? AppTheme.navy : Colors.transparent,
          borderRadius: BorderRadius.circular(22),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 16,
              color: selected ? Colors.white : AppTheme.slate,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: selected ? Colors.white : AppTheme.slate,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
