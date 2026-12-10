import 'package:equatable/equatable.dart';
import 'package:skinsense/shared/models/skin_type.dart';

enum AnalysisSource {
  server('Server AI'),
  onDevice('On-Device');

  const AnalysisSource(this.label);
  final String label;
}

class SkinAnalysis extends Equatable {
  const SkinAnalysis({
    required this.id,
    required this.imagePath,
    required this.skinType,
    required this.confidence,
    required this.probabilities,
    DateTime? createdAt,
    DateTime? analyzedAt,
    this.source = AnalysisSource.server,
    this.serverPayload,
    this.serverHistoryId,
    this.imageUrl,
  }) : createdAt = createdAt ?? analyzedAt ?? const _EpochDateTime();

  final String id;
  final String imagePath;
  final SkinType skinType;
  final double confidence;
  final Map<SkinType, double> probabilities;
  final DateTime createdAt;
  final AnalysisSource source;
  final Map<String, dynamic>? serverPayload;
  final int? serverHistoryId;
  final String? imageUrl;

  /// Alias agar kompatibel dengan pemanggilan `analysis.analyzedAt`
  DateTime get analyzedAt => createdAt;

  Map<String, dynamic> toJson() => {
    'id': id,
    'imagePath': imagePath,
    'skinType': skinType.name,
    'confidence': confidence,
    'probabilities': {
      for (final entry in probabilities.entries) entry.key.name: entry.value,
    },
    'createdAt': createdAt.toIso8601String(),
    'source': source.name,
    if (serverPayload != null) 'serverPayload': serverPayload,
    if (serverHistoryId != null) 'serverHistoryId': serverHistoryId,
    if (imageUrl != null) 'imageUrl': imageUrl,
  };

  factory SkinAnalysis.fromJson(Map<String, dynamic> json) {
    final rawType = (json['skinType'] ?? json['skin_type'] ?? 'normal')
        .toString();
    final skinType = SkinType.fromName(rawType) ?? SkinType.normal;

    final rawProbs = json['probabilities'] as Map?;
    final Map<SkinType, double> probs = {
      for (final t in SkinType.values)
        t: (rawProbs?[t.name] as num?)?.toDouble() ?? 0.0,
    };

    final rawSource = (json['source'] ?? 'server').toString();
    final source = AnalysisSource.values.firstWhere(
      (s) => s.name == rawSource,
      orElse: () => AnalysisSource.server,
    );

    final rawDate = (json['createdAt'] ?? json['analyzedAt'])?.toString();
    final createdAt = rawDate != null
        ? (DateTime.tryParse(rawDate) ?? DateTime.now())
        : DateTime.now();

    return SkinAnalysis(
      id: (json['id'] ?? '').toString(),
      imagePath: (json['imagePath'] ?? json['image_path'] ?? '').toString(),
      skinType: skinType,
      confidence: (json['confidence'] as num?)?.toDouble() ?? 0.0,
      probabilities: probs,
      createdAt: createdAt,
      source: source,
      serverPayload: json['serverPayload'] is Map
          ? Map<String, dynamic>.from(json['serverPayload'] as Map)
          : null,
      serverHistoryId: (json['serverHistoryId'] as num?)?.toInt(),
      imageUrl: json['imageUrl']?.toString(),
    );
  }

  SkinAnalysis copyWith({
    String? id,
    String? imagePath,
    SkinType? skinType,
    double? confidence,
    Map<SkinType, double>? probabilities,
    DateTime? createdAt,
    DateTime? analyzedAt,
    AnalysisSource? source,
    Map<String, dynamic>? serverPayload,
    int? serverHistoryId,
    String? imageUrl,
  }) {
    return SkinAnalysis(
      id: id ?? this.id,
      imagePath: imagePath ?? this.imagePath,
      skinType: skinType ?? this.skinType,
      confidence: confidence ?? this.confidence,
      probabilities: probabilities ?? this.probabilities,
      createdAt: createdAt ?? analyzedAt ?? this.createdAt,
      source: source ?? this.source,
      serverPayload: serverPayload ?? this.serverPayload,
      serverHistoryId: serverHistoryId ?? this.serverHistoryId,
      imageUrl: imageUrl ?? this.imageUrl,
    );
  }

  @override
  List<Object?> get props => [
    id,
    imagePath,
    skinType,
    confidence,
    probabilities,
    createdAt,
    source,
    serverPayload,
    serverHistoryId,
    imageUrl,
  ];
}

class _EpochDateTime implements DateTime {
  const _EpochDateTime();

  DateTime get _dt => DateTime.fromMillisecondsSinceEpoch(0);

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      Function.apply(_dt.noSuchMethod, [invocation]);

  @override
  String toString() => _dt.toIso8601String();
}
