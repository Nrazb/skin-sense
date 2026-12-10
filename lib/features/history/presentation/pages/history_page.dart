import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:skinsense/core/theme/app_theme.dart';
import 'package:skinsense/core/utils/formatters.dart';
import 'package:skinsense/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:skinsense/features/auth/presentation/pages/auth_page.dart';
import 'package:skinsense/features/history/domain/entities/history_record.dart';
import 'package:skinsense/features/history/presentation/cubit/history_cubit.dart';
import 'package:skinsense/features/recommendation/presentation/pages/recommendation_page.dart';

class HistoryPage extends StatefulWidget {
  const HistoryPage({super.key, this.onScanTap});

  final VoidCallback? onScanTap;

  @override
  State<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends State<HistoryPage> {
  final _scrollCtrl = ScrollController();
  bool _openingDetail = false;

  @override
  void initState() {
    super.initState();
    _scrollCtrl.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollCtrl.removeListener(_onScroll);
    _scrollCtrl.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollCtrl.hasClients) return;
    final threshold = _scrollCtrl.position.maxScrollExtent - 200;
    if (_scrollCtrl.position.pixels >= threshold) {
      context.read<HistoryCubit>().loadMore();
    }
  }

  Future<void> _openDetail(HistoryRecord record) async {
    if (_openingDetail) return;
    setState(() => _openingDetail = true);

    final detailed = await context.read<HistoryCubit>().getDetail(record);
    if (!mounted) return;
    setState(() => _openingDetail = false);

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => RecommendationPage(
          analysis: detailed.analysis,
          profile: detailed.profile,
          isFromHistory: true,
        ),
      ),
    );
  }

  Future<void> _confirmDelete(HistoryRecord record) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Riwayat?'),
        content: const Text(
          'Hasil analisis dan rekomendasi ini akan dihapus secara permanen dari akun Anda.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppTheme.coral),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      await context.read<HistoryCubit>().delete(record);
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = context.watch<AuthCubit>().state;

    return Scaffold(
      backgroundColor: AppTheme.pearl,
      appBar: AppBar(
        title: const Text('Riwayat Analisis'),
        actions: [
          if (authState.isAuthenticated)
            IconButton(
              tooltip: 'Muat Ulang',
              onPressed: () =>
                  context.read<HistoryCubit>().loadForUser(authState.user!.id),
              icon: const Icon(Icons.refresh_rounded),
            ),
        ],
      ),
      body: !authState.isAuthenticated
          ? _GuestPrompt(
              onLogin: () => AuthPage.promptLogin(
                context,
                subtitle:
                    'Masuk ke akun SkinSense untuk melihat seluruh riwayat analisis wajah yang tersimpan di server.',
              ),
            )
          : BlocConsumer<HistoryCubit, HistoryState>(
              listener: (context, state) {
                if (state.error != null && state.error!.isNotEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      backgroundColor: AppTheme.coral,
                      behavior: SnackBarBehavior.floating,
                      content: Text(state.error!),
                    ),
                  );
                }
              },
              builder: (context, state) {
                if (state.loading && state.records.isEmpty) {
                  return const Center(
                    child: CircularProgressIndicator(color: AppTheme.coral),
                  );
                }

                if (state.records.isEmpty) {
                  return RefreshIndicator(
                    color: AppTheme.coral,
                    onRefresh: () => context.read<HistoryCubit>().loadForUser(
                      authState.user!.id,
                    ),
                    child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.all(24),
                      children: const [
                        SizedBox(height: 90),
                        Icon(
                          Icons.history_toggle_off_rounded,
                          size: 56,
                          color: AppTheme.slate,
                        ),
                        SizedBox(height: 14),
                        Text(
                          'Belum Ada Riwayat Scan',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.navy,
                          ),
                        ),
                        SizedBox(height: 6),
                        Text(
                          'Lakukan pemindaian wajah untuk melihat riwayat jenis kulit dan rekomendasi perawatanmu di sini.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 13,
                            height: 1.4,
                            color: AppTheme.slate,
                          ),
                        ),
                      ],
                    ),
                  );
                }

                return Stack(
                  children: [
                    RefreshIndicator(
                      color: AppTheme.coral,
                      onRefresh: () => context.read<HistoryCubit>().loadForUser(
                        authState.user!.id,
                      ),
                      child: ListView.builder(
                        controller: _scrollCtrl,
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
                        itemCount:
                            state.records.length + (state.loadingMore ? 1 : 0),
                        itemBuilder: (context, index) {
                          if (index >= state.records.length) {
                            return const Padding(
                              padding: EdgeInsets.symmetric(vertical: 16),
                              child: Center(
                                child: CircularProgressIndicator(
                                  color: AppTheme.coral,
                                  strokeWidth: 2.2,
                                ),
                              ),
                            );
                          }

                          final record = state.records[index];
                          return _HistoryTile(
                            record: record,
                            onTap: () => _openDetail(record),
                            onDelete: () => _confirmDelete(record),
                          );
                        },
                      ),
                    ),
                    if (_openingDetail)
                      Container(
                        color: Colors.black26,
                        child: const Center(
                          child: CircularProgressIndicator(
                            color: AppTheme.coral,
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
    );
  }
}

class _HistoryTile extends StatelessWidget {
  const _HistoryTile({
    required this.record,
    required this.onTap,
    required this.onDelete,
  });

  final HistoryRecord record;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  Widget _buildThumbnail() {
    final path = record.analysis.imagePath;
    final url = record.analysis.imageUrl;

    if (path.isNotEmpty && File(path).existsSync()) {
      return Image.file(File(path), width: 56, height: 56, fit: BoxFit.cover);
    }

    if (url != null && url.isNotEmpty) {
      return Image.network(
        url,
        width: 56,
        height: 56,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => _fallbackIcon(),
      );
    }

    return _fallbackIcon();
  }

  Widget _fallbackIcon() {
    return Container(
      width: 56,
      height: 56,
      color: AppTheme.ice,
      child: const Icon(
        Icons.face_retouching_natural_rounded,
        color: AppTheme.navy,
        size: 26,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final analysis = record.analysis;
    final type = analysis.skinType;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppTheme.border),
        boxShadow: [
          BoxShadow(
            color: AppTheme.navy.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: _buildThumbnail(),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: AppTheme.coralSoft,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            'Kulit ${type.label}',
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.coral,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          Formatters.percent(analysis.confidence),
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.navy,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      Formatters.dateTime(analysis.analyzedAt),
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppTheme.slate,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Hapus',
                onPressed: onDelete,
                icon: const Icon(
                  Icons.delete_outline_rounded,
                  color: AppTheme.slate,
                  size: 20,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GuestPrompt extends StatelessWidget {
  const _GuestPrompt({required this.onLogin});

  final VoidCallback onLogin;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: const BoxDecoration(
                color: AppTheme.ice,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.lock_person_outlined,
                size: 40,
                color: AppTheme.navy,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Masuk untuk Melihat Riwayat',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: AppTheme.navy,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Riwayat analisis kulit tersimpan di akun Anda dan dapat diakses kapan saja.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                height: 1.4,
                color: AppTheme.slate,
              ),
            ),
            const SizedBox(height: 18),
            FilledButton.icon(
              onPressed: onLogin,
              icon: const Icon(Icons.login_rounded, size: 18),
              label: const Text('Masuk atau Daftar'),
            ),
          ],
        ),
      ),
    );
  }
}
