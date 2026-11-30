import 'package:flutter/material.dart';
import 'package:skin_sense/domain/entities/skin_analysis.dart';
import 'package:skin_sense/presentation/theme/app_colors.dart';
import 'package:skin_sense/presentation/theme/app_theme.dart';
import 'package:skin_sense/presentation/widgets/info_chip.dart';
import 'package:skin_sense/presentation/widgets/ratio_bar.dart';

class ProbabilityRow extends StatelessWidget {
  const ProbabilityRow({required this.type, required this.value, required this.dominant});

  final SkinType type;
  final double value;
  final bool dominant;

  @override
  Widget build(BuildContext context) {
    final percent = (value * 100).round();
    return Column(
      children: [
        Row(
          children: [
            Text(type.className, style: appText(dominant ? 16 : 14, weight: dominant ? FontWeight.w800 : FontWeight.w500)),
            if (dominant) ...[
              const SizedBox(width: 8),
              const InfoChip(
                label: 'Dominan',
                background: AppColors.accentTint,
                foreground: AppColors.accentText,
                size: 10,
              ),
            ],
            const Spacer(),
            Text('$percent%', style: appText(dominant ? 17 : 14, weight: dominant ? FontWeight.w800 : FontWeight.w500)),
          ],
        ),
        const SizedBox(height: 8),
        RatioBar(
          value: value,
          label: 'Peluang ${type.className}',
          color: dominant ? AppColors.accentBright : AppColors.accent.withAlpha(120),
        ),
      ],
    );
  }
}
