import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:skinsense/core/theme/app_theme.dart';
import 'package:skinsense/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:skinsense/shared/models/skin_type.dart';

class HomePage extends StatelessWidget {
  const HomePage({
    super.key,
    required this.onScanTap,
    this.onHistoryTap,
    this.onProfileTap,
  });

  final VoidCallback onScanTap;
  final VoidCallback? onHistoryTap;
  final VoidCallback? onProfileTap;

  @override
  Widget build(BuildContext context) {
    final authState = context.watch<AuthCubit>().state;
    final greeting = authState.isAuthenticated
        ? 'Halo, ${authState.user!.username}!'
        : 'Halo! Yuk kenali kulitmu';

    return Scaffold(
      backgroundColor: const Color(0xFFF3F7FD),
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 110),
          children: [
            // 1. Top Header
            Row(
              children: [
                Container(
                  width: 7,
                  height: 7,
                  decoration: const BoxDecoration(
                    color: AppTheme.coral,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 7),
                const Text(
                  'SELAMAT DATANG DI SKINSENSE',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.6,
                    color: AppTheme.slate,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 5),
            Text(
              greeting,
              style: const TextStyle(
                fontSize: 23,
                fontWeight: FontWeight.w800,
                color: AppTheme.navy,
                letterSpacing: -0.4,
              ),
            ),
            const SizedBox(height: 16),

            // 2. Hero Navy Card
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF142D63), Color(0xFF1A3A7A)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(26),
                boxShadow: [
                  BoxShadow(
                    color: AppTheme.navy.withOpacity(0.22),
                    blurRadius: 20,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.auto_awesome,
                          color: Color(0xFF93C5FD),
                          size: 13,
                        ),
                        SizedBox(width: 6),
                        Text(
                          'Edukasi Tipe Kulit AI',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Analisis Kondisi Wajah\nSecara Akurat & Personal',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      height: 1.25,
                      letterSpacing: -0.2,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Ambil 1 foto wajah untuk klasifikasi tipe kulit CNN dan rekomendasi produk lokal terkurasi.',
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.78),
                      fontSize: 12.5,
                      height: 1.45,
                    ),
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      Expanded(
                        child: SizedBox(
                          height: 48,
                          child: FilledButton.icon(
                            style: FilledButton.styleFrom(
                              backgroundColor: const Color(0xFFFF6B7A),
                              foregroundColor: Colors.white,
                              elevation: 4,
                              shadowColor: const Color(
                                0xFFFF6B7A,
                              ).withOpacity(0.45),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(24),
                              ),
                            ),
                            onPressed: onScanTap,
                            icon: const Icon(
                              Icons.photo_camera_outlined,
                              size: 18,
                            ),
                            label: const Text(
                              'Scan Sekarang',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      InkWell(
                        onTap: onScanTap,
                        borderRadius: BorderRadius.circular(16),
                        child: Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.12),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: const Icon(
                            Icons.qr_code_scanner_rounded,
                            color: Colors.white,
                            size: 21,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // 3. Two Metric Cards Row
            Row(
              children: [
                Expanded(
                  child: _MetricChipCard(
                    icon: Icons.check_circle_outline_rounded,
                    eyebrow: 'MODEL CNN',
                    value: '98.4% Akurasi',
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _MetricChipCard(
                    icon: authState.isAuthenticated
                        ? Icons.verified_user_outlined
                        : Icons.lock_open_rounded,
                    eyebrow: authState.isAuthenticated
                        ? 'AKUN AKTIF'
                        : 'AKSES TAMU',
                    value: authState.isAuthenticated
                        ? authState.user!.username
                        : 'Tanpa Login',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // 4. Tips Foto yang Baik Card
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: AppTheme.navy.withOpacity(0.04),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      Container(
                        width: 34,
                        height: 34,
                        decoration: const BoxDecoration(
                          color: Color(0xFFEAF2FC),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.lightbulb_outline_rounded,
                          size: 18,
                          color: AppTheme.navy,
                        ),
                      ),
                      const SizedBox(width: 10),
                      const Expanded(
                        child: Text(
                          'Tips Foto yang Baik',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.navy,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFEAF2FC),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Text(
                          '3 Langkah',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.navy,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  const _TipInnerCard(
                    icon: Icons.wb_sunny_outlined,
                    title: 'Cahaya Cukup',
                    description:
                        'Hindari bayangan tajam atau backlight agar kontur jelas.',
                  ),
                  const SizedBox(height: 10),
                  const _TipInnerCard(
                    icon: Icons.highlight_off_rounded,
                    title: 'Tanpa Makeup',
                    description:
                        'Agar tekstur dan pori kulit wajah terbaca dengan akurat.',
                  ),
                  const SizedBox(height: 10),
                  const _TipInnerCard(
                    icon: Icons.layers_clear_outlined,
                    title: 'Tanpa Filter',
                    description:
                        'Pertahankan warna alami dan saturasi asli kulit wajah.',
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // 5. Panduan Tipe Kulit (Horizontal Scroll)
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'EKSPLORASI DERMATOLOGI',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.6,
                          color: AppTheme.slate,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Panduan Tipe Kulit',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.navy,
                        ),
                      ),
                    ],
                  ),
                ),
                const Row(
                  children: [
                    Text(
                      'Geser',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFFFF6B7A),
                      ),
                    ),
                    SizedBox(width: 3),
                    Icon(
                      Icons.arrow_forward_rounded,
                      size: 14,
                      color: Color(0xFFFF6B7A),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 12),

            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              clipBehavior: Clip.none,
              child: const IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _SkinGuideCard(
                      type: SkinType.normal,
                      icon: Icons.sentiment_satisfied_alt_rounded,
                      badge: 'Seimbang',
                      description:
                          'Keseimbangan minyak & hidrasi ideal, pori halus dan tekstur kenyal tanpa sensasi berminyak.',
                      focusText: 'Fokus: Proteksi',
                    ),
                    SizedBox(width: 12),
                    _SkinGuideCard(
                      type: SkinType.oily,
                      icon: Icons.water_drop_outlined,
                      badge: 'Sebum Aktif',
                      description:
                          'Produksi sebum berlebih, wajah tampak mengilap dengan pori terlihat lebih besar.',
                      focusText: 'Fokus: Kontrol Sebum',
                    ),
                    SizedBox(width: 12),
                    _SkinGuideCard(
                      type: SkinType.dry,
                      icon: Icons.spa_outlined,
                      badge: 'Butuh Hidrasi',
                      description:
                          'Kelembapan alami rendah sehingga kulit terasa kencang, kasar, atau mudah mengelupas.',
                      focusText: 'Fokus: Hidrasi Ekstra',
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // 6. Skincare Terstandar Medis Banner Card
            InkWell(
              onTap: onScanTap,
              borderRadius: BorderRadius.circular(22),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(22),
                  boxShadow: [
                    BoxShadow(
                      color: AppTheme.navy.withOpacity(0.04),
                      blurRadius: 14,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFFE8D1B5), Color(0xFFD5B692)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: const Icon(
                        Icons.verified_outlined,
                        color: Colors.white,
                        size: 26,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 6,
                                height: 6,
                                decoration: const BoxDecoration(
                                  color: AppTheme.coral,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 5),
                              const Flexible(
                                child: Text(
                                  'LOKAL CURATION • BPOM Certified',
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 0.4,
                                    color: AppTheme.slate,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 3),
                          const Text(
                            'Skincare Terstandar Medis',
                            style: TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.navy,
                            ),
                          ),
                          const SizedBox(height: 2),
                          const Text(
                            'Bahan aktif disesuaikan otomatis pasca scan.',
                            style: TextStyle(
                              fontSize: 11.5,
                              color: AppTheme.slate,
                              height: 1.35,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 6),
                    const Icon(
                      Icons.chevron_right_rounded,
                      color: AppTheme.navy,
                      size: 22,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),

            // 7. Educational Medical Disclaimer Footer
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: const Color(0xFFE8EFF9),
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Row(
                children: [
                  Icon(
                    Icons.info_outline_rounded,
                    size: 16,
                    color: AppTheme.slate,
                  ),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Informasi bersifat edukatif, bukan diagnosis medis',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: AppTheme.slate,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MetricChipCard extends StatelessWidget {
  const _MetricChipCard({
    required this.icon,
    required this.eyebrow,
    required this.value,
  });

  final IconData icon;
  final String eyebrow;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: AppTheme.navy.withOpacity(0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Icon(icon, size: 22, color: AppTheme.navy),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  eyebrow,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.4,
                    color: AppTheme.slate,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.navy,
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

class _TipInnerCard extends StatelessWidget {
  const _TipInnerCard({
    required this.icon,
    required this.title,
    required this.description,
  });

  final IconData icon;
  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: const Color(0xFFF3F7FD),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: const BoxDecoration(
              color: Color(0xFFE3ECF9),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 18, color: AppTheme.navy),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.navy,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  description,
                  style: const TextStyle(
                    fontSize: 11.5,
                    height: 1.38,
                    color: AppTheme.slate,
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

class _SkinGuideCard extends StatelessWidget {
  const _SkinGuideCard({
    required this.type,
    required this.icon,
    required this.badge,
    required this.description,
    required this.focusText,
  });

  final SkinType type;
  final IconData icon;
  final String badge;
  final String description;
  final String focusText;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 235,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: AppTheme.navy.withOpacity(0.04),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Icon(icon, size: 22, color: AppTheme.navy),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEAF2FC),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      badge,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.navy,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                type.label,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.navy,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                description,
                style: const TextStyle(
                  fontSize: 12,
                  height: 1.45,
                  color: AppTheme.slate,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  focusText,
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.slate,
                  ),
                ),
              ),
              const Icon(
                Icons.check_circle_outline_rounded,
                size: 16,
                color: AppTheme.navy,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
