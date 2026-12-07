import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';
import 'package:skinsense/core/storage/profile_avatar_storage.dart';
import 'package:skinsense/core/theme/app_theme.dart';
import 'package:skinsense/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:skinsense/features/auth/presentation/pages/auth_page.dart';
import 'package:skinsense/features/history/presentation/cubit/history_cubit.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key, this.onNavigateToHistory});

  final VoidCallback? onNavigateToHistory;

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  final ImagePicker _picker = ImagePicker();
  String? _avatarPath;
  String? _loadedOwnerKey;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncAvatarWithCurrentUser();
  }

  String? _currentUserId(AuthState authState) {
    if (!authState.isAuthenticated || authState.user == null) return null;
    final user = authState.user!;
    return '${user.id}_${user.username}';
  }

  Future<void> _syncAvatarWithCurrentUser() async {
    final authState = context.read<AuthCubit>().state;
    final userId = _currentUserId(authState);
    final ownerKey = userId ?? 'guest';

    if (_loadedOwnerKey == ownerKey) return;
    _loadedOwnerKey = ownerKey;

    final path = await ProfileAvatarStorage.getAvatarPath(userId);
    if (!mounted) return;
    setState(() {
      _avatarPath = path;
    });
  }

  Future<void> _pickProfilePhoto(ImageSource source) async {
    try {
      final XFile? picked = await _picker.pickImage(
        source: source,
        maxWidth: 720,
        maxHeight: 720,
        imageQuality: 88,
        preferredCameraDevice: CameraDevice.front,
      );
      if (picked == null || !mounted) return;

      final authState = context.read<AuthCubit>().state;
      final userId = _currentUserId(authState);

      final savedPath = await ProfileAvatarStorage.saveAvatar(
        userId,
        picked.path,
      );
      if (!mounted) return;

      setState(() {
        _avatarPath = savedPath;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: Color(0xFF10B981),
          content: Text('Foto profil berhasil diperbarui.'),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: const Color(0xFFFF5A67),
          content: Text('Gagal mengubah foto profil: $e'),
        ),
      );
    }
  }

  Future<void> _removeProfilePhoto() async {
    final authState = context.read<AuthCubit>().state;
    final userId = _currentUserId(authState);
    await ProfileAvatarStorage.clearAvatar(userId);
    if (!mounted) return;
    setState(() {
      _avatarPath = null;
    });
  }

  void _showChangeAvatarSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 18, 22, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Ubah Foto Profil',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.navy,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Foto profil disimpan khusus untuk akun yang sedang aktif.',
                style: TextStyle(fontSize: 12, color: AppTheme.slate),
              ),
              const SizedBox(height: 16),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const CircleAvatar(
                  backgroundColor: Color(0xFFEAF2FC),
                  child: Icon(
                    Icons.photo_camera_outlined,
                    color: AppTheme.navy,
                  ),
                ),
                title: const Text(
                  'Ambil Foto dari Kamera',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppTheme.navy,
                  ),
                ),
                onTap: () {
                  Navigator.pop(ctx);
                  _pickProfilePhoto(ImageSource.camera);
                },
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const CircleAvatar(
                  backgroundColor: Color(0xFFEAF2FC),
                  child: Icon(
                    Icons.photo_library_outlined,
                    color: AppTheme.navy,
                  ),
                ),
                title: const Text(
                  'Pilih dari Galeri',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppTheme.navy,
                  ),
                ),
                onTap: () {
                  Navigator.pop(ctx);
                  _pickProfilePhoto(ImageSource.gallery);
                },
              ),
              if (_avatarPath != null)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const CircleAvatar(
                    backgroundColor: Color(0xFFFFECEE),
                    child: Icon(
                      Icons.delete_outline_rounded,
                      color: Color(0xFFFF5A67),
                    ),
                  ),
                  title: const Text(
                    'Hapus Foto Profil',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: Color(0xFFFF5A67),
                    ),
                  ),
                  onTap: () {
                    Navigator.pop(ctx);
                    _removeProfilePhoto();
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _openAuthPage() async {
    await Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => const AuthPage()));
    if (!mounted) return;
    _loadedOwnerKey = null;
    await _syncAvatarWithCurrentUser();

    if (!mounted) return;
    final authState = context.read<AuthCubit>().state;
    final activeId = authState.isAuthenticated && authState.user != null
        ? authState.user!.id
        : 'guest';
    await context.read<HistoryCubit>().loadForUser(activeId);
  }

  Future<void> _handleResetOrLogout(bool isAuthenticated) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: Text(
          isAuthenticated ? 'Keluar dari Akun?' : 'Reset Sesi Tamu?',
          style: const TextStyle(
            fontWeight: FontWeight.w800,
            color: AppTheme.navy,
          ),
        ),
        content: Text(
          isAuthenticated
              ? 'Kamu akan keluar dari akun ini dan kembali ke Mode Tamu. Data akunmu tetap tersimpan aman.'
              : 'Semua riwayat scan sementara dan foto profil tamu di perangkat ini akan dihapus.',
          style: const TextStyle(
            fontSize: 13,
            height: 1.45,
            color: AppTheme.slate,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal', style: TextStyle(color: AppTheme.slate)),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFFF6B7A),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(isAuthenticated ? 'Keluar' : 'Reset Data'),
          ),
        ],
      ),
    );

    if (confirm != true || !mounted) return;

    if (isAuthenticated) {
      await context.read<AuthCubit>().logout();
      if (mounted) {
        await context.read<HistoryCubit>().loadForUser('guest');
      }
    } else {
      await ProfileAvatarStorage.clearAvatar(null);
      if (mounted) {
        await context.read<HistoryCubit>().clear();
      }
    }

    if (!mounted) return;
    _loadedOwnerKey = null;
    await _syncAvatarWithCurrentUser();

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        content: Text(
          isAuthenticated
              ? 'Berhasil keluar. Sekarang dalam Mode Tamu.'
              : 'Sesi tamu berhasil direset.',
        ),
      ),
    );
  }

  void _showPrivacyDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: const Text(
          'Privasi & Data',
          style: TextStyle(fontWeight: FontWeight.w800, color: AppTheme.navy),
        ),
        content: const Text(
          '• Foto wajah diproses hanya untuk analisis tipe kulit CNN.\n'
          '• Foto profil dan riwayat setiap akun terisolasi secara terpisah sehingga tidak pernah tercampur antar-pengguna.\n'
          '• Kamu dapat menghapus seluruh riwayat lokal kapan saja.',
          style: TextStyle(fontSize: 13, height: 1.5, color: AppTheme.slate),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text(
              'Mengerti',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: AppTheme.navy,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showAboutDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: const Text(
          'Tentang SkinSense',
          style: TextStyle(fontWeight: FontWeight.w800, color: AppTheme.navy),
        ),
        content: const Text(
          'SkinSense ID v2.4 adalah asisten edukasi dermatologi berbasis AI (Convolutional Neural Network & Fuzzy-SAW) untuk mengenali tipe kulit wajah dan memberikan rekomendasi skincare lokal terkurasi.',
          style: TextStyle(fontSize: 13, height: 1.5, color: AppTheme.slate),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text(
              'Tutup',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: AppTheme.navy,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showMedicalDisclaimerDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: const Text(
          'Disclaimer Medis',
          style: TextStyle(fontWeight: FontWeight.w800, color: AppTheme.navy),
        ),
        content: const Text(
          'Hasil analisis SkinSense bersifat edukatif dan informatif, bukan merupakan diagnosis medis resmi. Untuk keluhan kulit berat atau kondisi dermatologis tertentu, silakan berkonsultasi langsung dengan dokter spesialis kulit (Sp.KK / Sp.DVE).',
          style: TextStyle(fontSize: 13, height: 1.5, color: AppTheme.slate),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text(
              'Saya Paham',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: AppTheme.navy,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<AuthCubit, AuthState>(
      listener: (context, authState) {
        _loadedOwnerKey = null;
        _syncAvatarWithCurrentUser();

        final activeId = authState.isAuthenticated && authState.user != null
            ? authState.user!.id
            : 'guest';
        context.read<HistoryCubit>().loadForUser(activeId);
      },
      child: Builder(
        builder: (context) {
          final authState = context.watch<AuthCubit>().state;
          final historyState = context.watch<HistoryCubit>().state;

          final isAuthenticated = authState.isAuthenticated;
          final displayName = isAuthenticated
              ? authState.user!.username
              : 'Pengguna Tamu';
          final displaySubtitle = isAuthenticated
              ? authState.user!.email
              : 'Belum terhubung ke akun';

          final totalScans = historyState.records.length;
          final savedProductsCount = historyState.records.length * 3;

          return Scaffold(
            backgroundColor: const Color(0xFFF3F7FD),
            body: SafeArea(
              bottom: false,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 115),
                children: [
                  // 1. Header Judul & Status Pill (MODE TAMU / AKUN AKTIF)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Profil & Pengaturan',
                              style: TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w800,
                                color: AppTheme.navy,
                                letterSpacing: -0.4,
                              ),
                            ),
                            SizedBox(height: 4),
                            Text(
                              'Kelola akun, privasi, dan preferensi kulitmu',
                              style: TextStyle(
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
                        padding: const EdgeInsets.symmetric(
                          horizontal: 11,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [
                            BoxShadow(
                              color: AppTheme.navy.withOpacity(0.05),
                              blurRadius: 10,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 7,
                              height: 7,
                              decoration: BoxDecoration(
                                color: isAuthenticated
                                    ? const Color(0xFF10B981)
                                    : const Color(0xFF94A3B8),
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              isAuthenticated ? 'AKUN AKTIF' : 'MODE TAMU',
                              style: const TextStyle(
                                fontSize: 9.5,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.4,
                                color: AppTheme.navy,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // 2. Kartu Profil Utama (Avatar + Ubah Foto + Info Akun + Tombol Masuk)
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(26),
                      boxShadow: [
                        BoxShadow(
                          color: AppTheme.navy.withOpacity(0.05),
                          blurRadius: 18,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            GestureDetector(
                              onTap: _showChangeAvatarSheet,
                              child: Stack(
                                clipBehavior: Clip.none,
                                children: [
                                  Container(
                                    width: 68,
                                    height: 68,
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFEAF2FC),
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: const Color(0xFFDCE5F2),
                                        width: 2,
                                      ),
                                    ),
                                    child: ClipOval(
                                      child: _avatarPath != null
                                          ? Image.file(
                                              File(_avatarPath!),
                                              key: ValueKey(_avatarPath),
                                              fit: BoxFit.cover,
                                              width: 68,
                                              height: 68,
                                            )
                                          : const Icon(
                                              Icons.person_rounded,
                                              size: 36,
                                              color: AppTheme.navy,
                                            ),
                                    ),
                                  ),
                                  Positioned(
                                    right: -2,
                                    bottom: -2,
                                    child: Container(
                                      width: 24,
                                      height: 24,
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFFF6B7A),
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: Colors.white,
                                          width: 2,
                                        ),
                                      ),
                                      child: const Icon(
                                        Icons.photo_camera_outlined,
                                        size: 12,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Flexible(
                                        child: Text(
                                          displayName,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 17.5,
                                            fontWeight: FontWeight.w800,
                                            color: AppTheme.navy,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 5),
                                      Icon(
                                        isAuthenticated
                                            ? Icons.verified_rounded
                                            : Icons.verified_outlined,
                                        size: 17,
                                        color: isAuthenticated
                                            ? const Color(0xFF10B981)
                                            : AppTheme.slate,
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    displaySubtitle,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      color: AppTheme.slate,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),

                        // Kotak Info Sinkronisasi Cloud
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 11,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF3F7FD),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                isAuthenticated
                                    ? Icons.cloud_done_outlined
                                    : Icons.cloud_upload_outlined,
                                size: 20,
                                color: AppTheme.navy,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  isAuthenticated
                                      ? 'Riwayat scan dan profilmu tersinkronisasi aman dengan akun SkinSense.'
                                      : 'Simpan riwayat scan dan produk favoritmu secara permanen di cloud SkinSense.',
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    height: 1.38,
                                    color: AppTheme.slate,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),

                        if (!isAuthenticated) ...[
                          const SizedBox(height: 14),
                          SizedBox(
                            width: double.infinity,
                            height: 48,
                            child: FilledButton.icon(
                              style: FilledButton.styleFrom(
                                backgroundColor: const Color(0xFFFF6B7A),
                                foregroundColor: Colors.white,
                                elevation: 4,
                                shadowColor: const Color(
                                  0xFFFF6B7A,
                                ).withOpacity(0.35),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(24),
                                ),
                              ),
                              onPressed: _openAuthPage,
                              icon: const Icon(Icons.login_rounded, size: 18),
                              label: const Text(
                                'Masuk / Hubungkan Akun',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  // 3. Dua Kartu Statistik (ANALISIS & DISIMPAN)
                  Row(
                    children: [
                      Expanded(
                        child: _ProfileStatCard(
                          icon: Icons.qr_code_scanner_rounded,
                          eyebrow: 'ANALISIS',
                          value: '$totalScans Scan Selesai',
                          onTap: widget.onNavigateToHistory,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _ProfileStatCard(
                          icon: Icons.bookmark_rounded,
                          eyebrow: 'DISIMPAN',
                          value: '$savedProductsCount Skincare',
                          onTap: widget.onNavigateToHistory,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),

                  // 4. Section: PREFERENSI & DATA
                  const Padding(
                    padding: EdgeInsets.only(left: 4, bottom: 8),
                    child: Text(
                      'PREFERENSI & DATA',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.6,
                        color: AppTheme.slate,
                      ),
                    ),
                  ),
                  Container(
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
                    child: Column(
                      children: [
                        _SettingsMenuTile(
                          icon: Icons.verified_user_outlined,
                          title: 'Privasi & Data',
                          subtitle: 'Kelola izin & hapus semua foto saya',
                          onTap: _showPrivacyDialog,
                        ),
                        const Divider(
                          height: 1,
                          indent: 62,
                          endIndent: 16,
                          color: Color(0xFFEEF3FA),
                        ),
                        _SettingsMenuTile(
                          icon: Icons.bookmark_border_rounded,
                          title: 'Produk Tersimpan',
                          subtitle:
                              '$savedProductsCount produk dalam daftar rekomendasi',
                          badgeText: '$savedProductsCount Item',
                          onTap: widget.onNavigateToHistory,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),

                  // 5. Section: INFORMASI & EDUKASI
                  const Padding(
                    padding: EdgeInsets.only(left: 4, bottom: 8),
                    child: Text(
                      'INFORMASI & EDUKASI',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.6,
                        color: AppTheme.slate,
                      ),
                    ),
                  ),
                  Container(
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
                    child: Column(
                      children: [
                        _SettingsMenuTile(
                          icon: Icons.info_outline_rounded,
                          title: 'Tentang SkinSense',
                          subtitle: 'Versi 2.4 • Model AI Dermatologi',
                          onTap: _showAboutDialog,
                        ),
                        const Divider(
                          height: 1,
                          indent: 62,
                          endIndent: 16,
                          color: Color(0xFFEEF3FA),
                        ),
                        _SettingsMenuTile(
                          icon: Icons.check_circle_outline_rounded,
                          title: 'Disclaimer Medis',
                          subtitle: 'Panduan edukasi & bukan pengganti dokter',
                          onTap: _showMedicalDisclaimerDialog,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  // 6. Kartu Reset Sesi Tamu / Keluar Akun
                  InkWell(
                    onTap: () => _handleResetOrLogout(isAuthenticated),
                    borderRadius: BorderRadius.circular(22),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 15,
                      ),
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
                            width: 38,
                            height: 38,
                            decoration: const BoxDecoration(
                              color: Color(0xFFEAF2FC),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              isAuthenticated
                                  ? Icons.logout_rounded
                                  : Icons.exit_to_app_rounded,
                              size: 19,
                              color: AppTheme.navy,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  isAuthenticated
                                      ? 'Keluar dari Akun'
                                      : 'Reset Sesi Tamu',
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w800,
                                    color: AppTheme.navy,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  isAuthenticated
                                      ? 'Kembali ke mode tamu tanpa menghapus akun'
                                      : 'Hapus data sementara di perangkat ini',
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    color: AppTheme.slate,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Icon(
                            Icons.refresh_rounded,
                            size: 20,
                            color: AppTheme.navy,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),

                  // 7. Kotak Pernyataan Keamanan Privasi
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE8EFF9),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: const Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.gpp_maybe_outlined,
                          size: 19,
                          color: AppTheme.navy,
                        ),
                        SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'SkinSense mengedepankan keamanan privasi. Hasil analisis foto tidak pernah disebarluaskan tanpa persetujuan eksplisit Anda.',
                            style: TextStyle(
                              fontSize: 11.5,
                              height: 1.42,
                              color: AppTheme.slate,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  // 8. Footer Versi
                  const Text(
                    'SkinSense ID v2.4 • Terdaftar dan berstandar privasi data\nmedis Indonesia.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 11,
                      height: 1.4,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.navy,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _ProfileStatCard extends StatelessWidget {
  const _ProfileStatCard({
    required this.icon,
    required this.eyebrow,
    required this.value,
    this.onTap,
  });

  final IconData icon;
  final String eyebrow;
  final String value;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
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
            Icon(icon, size: 21, color: AppTheme.navy),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    eyebrow,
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
                    maxLines: 1,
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
      ),
    );
  }
}

class _SettingsMenuTile extends StatelessWidget {
  const _SettingsMenuTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.badgeText,
    this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String? badgeText;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(22),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: const BoxDecoration(
                color: Color(0xFFEAF2FC),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 19, color: AppTheme.navy),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.navy,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 11.5,
                      height: 1.35,
                      color: AppTheme.slate,
                    ),
                  ),
                ],
              ),
            ),
            if (badgeText != null) ...[
              const SizedBox(width: 8),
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
                  badgeText!,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.navy,
                  ),
                ),
              ),
            ],
            const SizedBox(width: 6),
            const Icon(
              Icons.chevron_right_rounded,
              size: 20,
              color: AppTheme.slate,
            ),
          ],
        ),
      ),
    );
  }
}
