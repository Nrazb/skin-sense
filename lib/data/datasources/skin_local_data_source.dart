import 'package:skin_sense/domain/entities/skin_analysis.dart';

/// Data hardcode sementara.
/// TODO: ganti dengan skin_remote_data_source.dart (HTTP/Dio) atau inferensi model.
class SkinLocalDataSource {
  SkinLocalDataSource();

  List<SkinAnalysis>? _history;

  Future<SkinAnalysis> getLatestAnalysis() async {
    await Future<void>.delayed(const Duration(milliseconds: 600));
    final now = DateTime.now();
    return _sample(
      id: 'SKN-${now.millisecondsSinceEpoch % 10000}',
      capturedAt: now,
      probabilities: const {SkinType.oily: 0.62, SkinType.normal: 0.20, SkinType.dry: 0.18},
    );
  }

  /// Riwayat milik akun contoh; baru terisi setelah pengguna masuk.
  List<SkinAnalysis> getHistory() {
    final list = [...(_history ??= _seedHistory())]..sort((a, b) => b.capturedAt.compareTo(a.capturedAt));
    return list;
  }

  void save(SkinAnalysis analysis) {
    final list = _history ??= _seedHistory();
    list.removeWhere((a) => a.id == analysis.id);
    list.add(analysis);
  }

  void delete(String id) => (_history ??= _seedHistory()).removeWhere((a) => a.id == id);

  List<SkinAnalysis> _seedHistory() {
    final now = DateTime.now();
    return [
      _sample(
        id: 'SKN-8842',
        capturedAt: DateTime(now.year, now.month, now.day, 14, 20),
        probabilities: const {SkinType.oily: 0.62, SkinType.normal: 0.20, SkinType.dry: 0.18},
        firstProductSaved: true,
      ),
      _sample(
        id: 'SKN-7310',
        capturedAt: DateTime(2024, 10, 12, 9, 15),
        probabilities: const {SkinType.combination: 0.78, SkinType.oily: 0.12, SkinType.dry: 0.10},
        firstProductSaved: true,
      ),
      _sample(
        id: 'SKN-6205',
        capturedAt: DateTime(2024, 9, 28, 16, 45),
        probabilities: const {SkinType.normal: 0.85, SkinType.oily: 0.09, SkinType.dry: 0.06},
        firstProductSaved: true,
      ),
      _sample(
        id: 'SKN-5127',
        capturedAt: DateTime(2024, 9, 10, 11, 0),
        probabilities: const {SkinType.oily: 0.70, SkinType.normal: 0.18, SkinType.dry: 0.12},
        firstProductSaved: true,
      ),
    ];
  }

  /// Isi rutinitas dan produk sama untuk semua contoh; hanya tipe dan peluang yang berbeda.
  SkinAnalysis _sample({
    required String id,
    required DateTime capturedAt,
    required Map<SkinType, double> probabilities,
    bool firstProductSaved = false,
  }) {
    final dominant = probabilities.entries.reduce((a, b) => a.value >= b.value ? a : b).key;
    return SkinAnalysis(
      id: id,
      capturedAt: capturedAt,
      scanWidthPx: 1280,
      dominantType: dominant,
      probabilities: probabilities,
      needs: const SkinNeedProfile(oilControl: 53, hydration: 30, smoothness: 90),
      priorityNote: 'Prioritas Regulasi Sebum & Pori Bersih',
      meaning:
          'Kelenjar sebasea aktif menghasilkan sebum berlebih. Kondisi ini membuat kulit lebih rentan terhadap pori tersumbat dan kilap berlebih, namun memiliki keunggulan alami yaitu cenderung lebih lambat mengalami garis halus penuaan.',
      specialNote:
          'Karakteristik kulit kombinasi akan tercermin lebih spesifik pada profil kebutuhan Anda di tahap rekomendasi rutinitas.',
      morningRoutine: const [
        RoutineStep(
          title: 'Gentle Gel Cleanser',
          description: 'Pembersih lembut tanpa SLS untuk menjaga kelembapan alami',
        ),
        RoutineStep(
          title: 'Niacinamide Serum 5%',
          description: 'Meredakan produksi sebum berlebih & mencerahkan warna kulit',
        ),
        RoutineStep(
          title: 'Oil-Free Gel Moisturizer',
          description: 'Hidrasi ringan berbasis air tanpa memicu pori tersumbat',
        ),
        RoutineStep(
          title: 'Sunscreen SPF 50 PA++++',
          description: 'Perlindungan UV dengan hasil matte non-greasy tahan lama',
        ),
      ],
      nightRoutine: const [
        RoutineStep(
          title: 'Micellar Water / Cleansing Oil',
          description: 'Double cleansing mengangkat residu tabir surya dan polutan',
          tag: 'Tiap Malam',
        ),
        RoutineStep(
          title: 'BHA / Salicylic Acid 1-2% Exfoliant',
          description: 'Eksfoliasi penetrasi ke dalam pori untuk mencegah timbulnya komedo',
          frequency: '2x Seminggu',
        ),
        RoutineStep(
          title: 'Calming Barrier Moisturizer',
          description: 'Memperbaiki dan memperkuat skin barrier selama waktu istirahat',
          tag: 'Pemulihan',
        ),
      ],
      recommendedIngredients: const ['Niacinamide', 'Hyaluronic Acid', 'Zinc PCA', 'Centella Asiatica'],
      avoidedIngredients: const ['Alkohol Denat', 'Parfum Sintetis', 'Minyak Mineral Berat'],
      products: [
        ProductRecommendation(name: 'Ceramide Soothing Gel', priceRupiah: 89000, matchPercent: 87, isSaved: firstProductSaved),
        const ProductRecommendation(name: 'Hydra Calming Toner', priceRupiah: 125000, matchPercent: 84),
        const ProductRecommendation(name: 'BHA Clarifying Serum', priceRupiah: 110000, matchPercent: 80),
      ],
    );
  }
}
