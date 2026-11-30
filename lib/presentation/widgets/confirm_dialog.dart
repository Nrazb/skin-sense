import 'package:flutter/material.dart';
import 'package:skin_sense/presentation/theme/app_theme.dart';

/// Dialog konfirmasi untuk aksi yang tidak bisa dibatalkan. True bila pengguna setuju.
Future<bool> confirmAction(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title, style: appText(18, weight: FontWeight.w800)),
      content: Text(message, style: appText(14, height: 1.5)),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('Batal')),
        TextButton(onPressed: () => Navigator.of(context).pop(true), child: Text(confirmLabel)),
      ],
    ),
  );
  return result ?? false;
}
