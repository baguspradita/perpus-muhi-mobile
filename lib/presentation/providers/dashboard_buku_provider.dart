import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/dependency_injection/injection_container.dart';
import '../../domain/entities/buku_entity.dart';
import '../../domain/usecases/buku_usecases.dart';

class DashboardBukuState {
  final bool isLoading;
  final List<BukuEntity> rekomendasiBuku;
  final List<BukuEntity> bukuBaru;
  final List<BukuEntity> bukuPopuler;
  final String errorMessage;

  const DashboardBukuState({
    this.isLoading = false,
    this.rekomendasiBuku = const [],
    this.bukuBaru = const [],
    this.bukuPopuler = const [],
    this.errorMessage = '',
  });

  DashboardBukuState copyWith({
    bool? isLoading,
    List<BukuEntity>? rekomendasiBuku,
    List<BukuEntity>? bukuBaru,
    List<BukuEntity>? bukuPopuler,
    String? errorMessage,
  }) {
    return DashboardBukuState(
      isLoading: isLoading ?? this.isLoading,
      rekomendasiBuku: rekomendasiBuku ?? this.rekomendasiBuku,
      bukuBaru: bukuBaru ?? this.bukuBaru,
      bukuPopuler: bukuPopuler ?? this.bukuPopuler,
      errorMessage: errorMessage ?? this.errorMessage,
    );
  }
}

class DashboardBukuNotifier extends StateNotifier<DashboardBukuState> {
  final GetRekomendasiBukuUseCase _getRekomendasiBukuUseCase;
  final GetBukuBaruUseCase _getBukuBaruUseCase;
  final GetBukuPopulerUseCase _getBukuPopulerUseCase;

  DashboardBukuNotifier({
    required GetRekomendasiBukuUseCase getRekomendasiBukuUseCase,
    required GetBukuBaruUseCase getBukuBaruUseCase,
    required GetBukuPopulerUseCase getBukuPopulerUseCase,
  })  : _getRekomendasiBukuUseCase = getRekomendasiBukuUseCase,
        _getBukuBaruUseCase = getBukuBaruUseCase,
        _getBukuPopulerUseCase = getBukuPopulerUseCase,
        super(const DashboardBukuState());

  Future<void> loadDashboardData() async {
    state = state.copyWith(isLoading: true, errorMessage: '');

    try {
      final results = await Future.wait([
        _getRekomendasiBukuUseCase.call(),
        _getBukuBaruUseCase.call(),
        _getBukuPopulerUseCase.call(),
      ]);

      final rekomendasiResult = results[0];
      final bukuBaruResult = results[1];
      final bukuPopulerResult = results[2];

      List<BukuEntity>? rekomendasiBuku;
      List<BukuEntity>? bukuBaru;
      List<BukuEntity>? bukuPopuler;
      String? firstError;

      rekomendasiResult.fold(
        (failure) => firstError ??= failure.message,
        (list) => rekomendasiBuku = list,
      );
      bukuBaruResult.fold(
        (failure) => firstError ??= failure.message,
        (list) => bukuBaru = list,
      );
      bukuPopulerResult.fold(
        (failure) => firstError ??= failure.message,
        (list) => bukuPopuler = list,
      );

      state = state.copyWith(
        isLoading: false,
        rekomendasiBuku: rekomendasiBuku,
        bukuBaru: bukuBaru,
        bukuPopuler: bukuPopuler,
        errorMessage: firstError ?? '',
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: e.toString(),
      );
    }
  }
}

final dashboardBukuProvider = StateNotifierProvider<DashboardBukuNotifier, DashboardBukuState>((ref) {
  return DashboardBukuNotifier(
    getRekomendasiBukuUseCase: sl<GetRekomendasiBukuUseCase>(),
    getBukuBaruUseCase: sl<GetBukuBaruUseCase>(),
    getBukuPopulerUseCase: sl<GetBukuPopulerUseCase>(),
  )..loadDashboardData();
});