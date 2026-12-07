import 'package:flutter/material.dart';
import 'package:skinsense/core/theme/app_theme.dart';

class OnboardingPage extends StatefulWidget {
  const OnboardingPage({super.key, required this.onDone});

  final VoidCallback onDone;

  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage> {
  final PageController _pageController = PageController();
  int _currentIndex = 0;

  static const Color _bgColor = Color(0xFFEAF2FC);

  static const List<_OnboardingSlideData> _slides = [
    _OnboardingSlideData(
      imageAsset: 'assets/images/onboarding-1-kenali-kulit.png',
      title: 'Kenali Tipe Kulitmu',
      subtitle:
          'Foto wajahmu, biarkan AI menganalisis tipe kulitmu secara presisi dan objektif.',
      buttonLabel: 'Lanjut',
    ),
    _OnboardingSlideData(
      imageAsset: 'assets/images/onboarding-2-rutinitas.png',
      title: 'Rekomendasi yang\nPersonal',
      subtitle: 'Dapatkan rutinitas pagi dan malam sesuai kebutuhan kulitmu.',
      buttonLabel: 'Lanjut',
    ),
    _OnboardingSlideData(
      imageAsset: 'assets/images/onboarding-3-riwayat.png',
      title: 'Pantau Kulitmu dari\nWaktu ke Waktu',
      subtitle:
          'Setiap hasil scan tersimpan otomatis, jadi kamu bisa melihat perubahan kulitmu.',
      buttonLabel: 'Mulai scan',
    ),
  ];

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _nextPage() {
    if (_currentIndex < _slides.length - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
      );
    } else {
      widget.onDone();
    }
  }

  @override
  Widget build(BuildContext context) {
    final activeSlide = _slides[_currentIndex];

    return Scaffold(
      backgroundColor: _bgColor,
      body: SafeArea(
        child: Column(
          children: [
            // Header Top Bar
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  const Text(
                    'Skin Scan Intro',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.navy,
                    ),
                  ),
                  Align(
                    alignment: Alignment.centerRight,
                    child: GestureDetector(
                      onTap: widget.onDone,
                      behavior: HitTestBehavior.opaque,
                      child: const Padding(
                        padding: EdgeInsets.symmetric(
                          vertical: 6,
                          horizontal: 4,
                        ),
                        child: Text(
                          'Lewati',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.slate,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Konten Slide
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                itemCount: _slides.length,
                onPageChanged: (index) => setState(() => _currentIndex = index),
                itemBuilder: (context, index) {
                  final slide = _slides[index];
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        SizedBox(
                          height: 255,
                          width: double.infinity,
                          child: Image.asset(
                            slide.imageAsset,
                            fit: BoxFit.contain,
                            // Menyatukan area putih gambar ke-3 dengan warna latar biru lembut
                            color: index == 2 ? _bgColor : null,
                            colorBlendMode: index == 2
                                ? BlendMode.multiply
                                : null,
                            errorBuilder: (_, __, ___) => const Icon(
                              Icons.face_retouching_natural_rounded,
                              size: 72,
                              color: AppTheme.navy,
                            ),
                          ),
                        ),

                        const SizedBox(height: 16),

                        // Judul Besar
                        Text(
                          slide.title,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 25,
                            fontWeight: FontWeight.w800,
                            height: 1.22,
                            color: AppTheme.navy,
                            letterSpacing: -0.4,
                          ),
                        ),

                        const SizedBox(height: 10),

                        // Subjudul Deskripsi
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          child: Text(
                            slide.subtitle,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 13.5,
                              height: 1.48,
                              color: AppTheme.slate,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),

            // Indikator Halaman
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(_slides.length, (index) {
                final isActive = index == _currentIndex;
                return AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  margin: const EdgeInsets.symmetric(horizontal: 3.5),
                  width: isActive ? 20 : 6,
                  height: 6,
                  decoration: BoxDecoration(
                    color: isActive ? AppTheme.navy : const Color(0xFFCBD5E1),
                    borderRadius: BorderRadius.circular(6),
                  ),
                );
              }),
            ),

            const SizedBox(height: 16),

            // Tombol CTA Utama
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
              child: SizedBox(
                width: double.infinity,
                height: 52,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFFFF6B7A),
                    foregroundColor: Colors.white,
                    elevation: 4,
                    shadowColor: const Color(0xFFFF6B7A).withOpacity(0.35),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(26),
                    ),
                  ),
                  onPressed: _nextPage,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        activeSlide.buttonLabel,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Icon(Icons.arrow_forward_rounded, size: 18),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OnboardingSlideData {
  const _OnboardingSlideData({
    required this.imageAsset,
    required this.title,
    required this.subtitle,
    required this.buttonLabel,
  });

  final String imageAsset;
  final String title;
  final String subtitle;
  final String buttonLabel;
}
