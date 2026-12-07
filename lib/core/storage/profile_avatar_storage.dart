import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ProfileAvatarStorage {
  static String _keyFor(String? userId) {
    final normalized = (userId == null || userId.trim().isEmpty)
        ? 'guest'
        : 'user_${userId.trim()}';
    return 'skinsense_avatar_path_$normalized';
  }

  /// Mengambil path foto profil khusus untuk userId tertentu (atau 'guest')
  static Future<String?> getAvatarPath(String? userId) async {
    final prefs = await SharedPreferences.getInstance();
    final path = prefs.getString(_keyFor(userId));
    if (path == null || path.isEmpty) return null;

    final file = File(path);
    if (await file.exists()) {
      return path;
    }
    // Jika file fisik sudah terhapus, bersihkan key-nya
    await prefs.remove(_keyFor(userId));
    return null;
  }

  /// Menyalin foto yang dipilih ke folder permanen khusus userId tersebut
  static Future<String> saveAvatar(
    String? userId,
    String sourceFilePath,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final appDir = await getApplicationDocumentsDirectory();
    final avatarsDir = Directory('${appDir.path}/user_avatars');
    if (!await avatarsDir.exists()) {
      await avatarsDir.create(recursive: true);
    }

    final safeId = (userId == null || userId.trim().isEmpty)
        ? 'guest'
        : 'user_${userId.trim()}';

    // Hapus file avatar lama milik user yang sama agar tidak menumpuk
    final oldPath = prefs.getString(_keyFor(userId));
    if (oldPath != null && oldPath.isNotEmpty) {
      final oldFile = File(oldPath);
      if (await oldFile.exists()) {
        await oldFile.delete();
      }
    }

    // Tambahkan timestamp agar Image.file langsung me-refresh cache gambar
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final targetPath = '${avatarsDir.path}/${safeId}_$timestamp.jpg';
    final savedFile = await File(sourceFilePath).copy(targetPath);

    await prefs.setString(_keyFor(userId), savedFile.path);
    return savedFile.path;
  }

  /// Menghapus foto profil khusus milik userId tersebut (misal saat Reset Sesi Tamu)
  static Future<void> clearAvatar(String? userId) async {
    final prefs = await SharedPreferences.getInstance();
    final path = prefs.getString(_keyFor(userId));
    if (path != null && path.isNotEmpty) {
      final file = File(path);
      if (await file.exists()) {
        await file.delete();
      }
    }
    await prefs.remove(_keyFor(userId));
  }
}
