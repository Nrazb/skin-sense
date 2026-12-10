import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:skinsense/core/constants/app_constants.dart';
import 'package:skinsense/core/errors/failures.dart';
import 'package:skinsense/features/history/data/history_local_datasource.dart';
import 'package:skinsense/features/history/data/history_remote_datasource.dart';
import 'package:skinsense/features/history/domain/entities/history_record.dart';

class HistoryState extends Equatable {
  const HistoryState({
    this.records = const [],
    this.loading = false,
    this.loadingMore = false,
    this.hasMore = true,
    this.userId = '',
    this.error,
  });

  final List<HistoryRecord> records;
  final bool loading;
  final bool loadingMore;
  final bool hasMore;
  final String userId;
  final String? error;

  HistoryState copyWith({
    List<HistoryRecord>? records,
    bool? loading,
    bool? loadingMore,
    bool? hasMore,
    String? userId,
    String? error,
    bool clearError = false,
  }) {
    return HistoryState(
      records: records ?? this.records,
      loading: loading ?? this.loading,
      loadingMore: loadingMore ?? this.loadingMore,
      hasMore: hasMore ?? this.hasMore,
      userId: userId ?? this.userId,
      error: clearError ? null : (error ?? this.error),
    );
  }

  @override
  List<Object?> get props => [
    records,
    loading,
    loadingMore,
    hasMore,
    userId,
    error,
  ];
}

class HistoryCubit extends Cubit<HistoryState> {
  HistoryCubit(this._local, {HistoryRemoteDataSource? remote})
    : _remote = remote ?? HistoryRemoteDataSource(),
      super(const HistoryState());

  final HistoryLocalDataSource _local;
  final HistoryRemoteDataSource _remote;

  static const int _pageSize = 20;

  Future<bool> _hasToken() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString(AppConstants.prefsAuthToken);
    return token != null && token.isNotEmpty;
  }

  Future<void> loadForUser(String userId) async {
    final cleanId = userId.trim();
    if (cleanId.isEmpty) {
      emit(const HistoryState(records: [], loading: false, userId: ''));
      return;
    }

    emit(
      state.copyWith(
        loading: true,
        hasMore: true,
        userId: cleanId,
        clearError: true,
      ),
    );

    if (await _hasToken()) {
      try {
        final remoteRecords = await _remote.fetchHistory(
          limit: _pageSize,
          offset: 0,
        );
        emit(
          state.copyWith(
            records: remoteRecords,
            loading: false,
            hasMore: remoteRecords.length >= _pageSize,
            userId: cleanId,
          ),
        );
        return;
      } on Failure catch (f) {
        final localRecords = await _local.getAll(userId: cleanId);
        emit(
          state.copyWith(
            records: localRecords,
            loading: false,
            hasMore: false,
            userId: cleanId,
            error: f.message,
          ),
        );
        return;
      }
    }

    final records = await _local.getAll(userId: cleanId);
    emit(
      state.copyWith(
        records: records,
        loading: false,
        hasMore: false,
        userId: cleanId,
      ),
    );
  }

  Future<void> loadMore() async {
    if (state.loading || state.loadingMore || !state.hasMore) return;
    if (state.userId.isEmpty || !(await _hasToken())) return;

    emit(state.copyWith(loadingMore: true, clearError: true));
    try {
      final nextBatch = await _remote.fetchHistory(
        limit: _pageSize,
        offset: state.records.length,
      );
      emit(
        state.copyWith(
          records: [...state.records, ...nextBatch],
          loadingMore: false,
          hasMore: nextBatch.length >= _pageSize,
        ),
      );
    } on Failure catch (f) {
      emit(state.copyWith(loadingMore: false, error: f.message));
    }
  }

  Future<void> add(HistoryRecord record, {required String userId}) async {
    await _local.insert(record, userId: userId);
    await loadForUser(userId);
  }

  Future<HistoryRecord> getDetail(HistoryRecord record) async {
    final serverId = record.analysis.serverHistoryId;
    if (serverId == null || !(await _hasToken())) {
      return record;
    }

    try {
      final detail = await _remote.fetchDetail(serverId);
      final mergedImagePath = detail.analysis.imagePath.isNotEmpty
          ? detail.analysis.imagePath
          : record.analysis.imagePath;

      return HistoryRecord(
        analysis: detail.analysis.copyWith(imagePath: mergedImagePath),
        profile: detail.profile,
      );
    } on Failure {
      return record;
    }
  }

  Future<void> delete(HistoryRecord record) async {
    final serverId = record.analysis.serverHistoryId;
    if (serverId != null && await _hasToken()) {
      try {
        await _remote.deleteHistory(serverId);
      } on Failure catch (f) {
        emit(state.copyWith(error: f.message));
        return;
      }
    }

    await _local.delete(record.analysis.id);
    emit(
      state.copyWith(
        records: state.records
            .where((r) => r.analysis.id != record.analysis.id)
            .toList(),
        clearError: true,
      ),
    );
  }

  Future<void> clear() async {
    if (state.userId.isNotEmpty) {
      await _local.clear(userId: state.userId);
    }
    emit(state.copyWith(records: const [], hasMore: false, clearError: true));
  }
}
