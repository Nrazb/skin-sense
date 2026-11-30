import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:skin_sense/domain/entities/skin_analysis.dart';
import 'package:skin_sense/domain/repositories/skin_repository.dart';
import 'package:skin_sense/presentation/cubit/auth_cubit.dart';

/// State = daftar riwayat milik akun yang sedang masuk (kosong bila tamu).
class HistoryCubit extends Cubit<List<SkinAnalysis>> {
  HistoryCubit(this._repository, AuthCubit auth) : super(const []) {
    _authSub = auth.stream.listen((s) => s.loggedIn ? _load() : emit(const []));
  }

  final SkinRepository _repository;
  late final StreamSubscription<AuthState> _authSub;

  Future<void> _load() async => emit(await _repository.getHistory());

  Future<void> save(SkinAnalysis analysis) async {
    await _repository.saveToHistory(analysis);
    await _load();
  }

  Future<void> delete(String id) async {
    await _repository.deleteFromHistory(id);
    await _load();
  }

  @override
  Future<void> close() {
    _authSub.cancel();
    return super.close();
  }
}
