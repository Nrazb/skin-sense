import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:skinsense/features/history/data/history_local_datasource.dart';
import 'package:skinsense/features/history/domain/entities/history_record.dart';

class HistoryState extends Equatable {
  const HistoryState({
    this.records = const [],
    this.loading = true,
    this.activeUserId = '',
  });

  final List<HistoryRecord> records;
  final bool loading;
  final String activeUserId;

  @override
  List<Object?> get props => [records, loading, activeUserId];
}

class HistoryCubit extends Cubit<HistoryState> {
  HistoryCubit(this._dataSource) : super(const HistoryState());

  final HistoryLocalDataSource _dataSource;

  Future<void> loadForUser(String userId) async {
    if (userId.isEmpty) {
      emit(const HistoryState(records: [], loading: false, activeUserId: ''));
      return;
    }
    emit(HistoryState(records: state.records, loading: true, activeUserId: userId));
    try {
      final list = await _dataSource.getAll(userId: userId);
      emit(HistoryState(records: list, loading: false, activeUserId: userId));
    } catch (_) {
      emit(HistoryState(records: const [], loading: false, activeUserId: userId));
    }
  }

  Future<void> add(HistoryRecord record, {required String userId}) async {
    if (userId.isEmpty) return;
    await _dataSource.insert(record, userId: userId);
    await loadForUser(userId);
  }

  Future<void> remove(String id) async {
    await _dataSource.delete(id);
    await loadForUser(state.activeUserId);
  }

  Future<void> clear() async {
    if (state.activeUserId.isEmpty) return;
    await _dataSource.clear(userId: state.activeUserId);
    await loadForUser(state.activeUserId);
  }
}
