import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/dependency_injection/injection_container.dart';
import '../../domain/entities/buku_entity.dart';
import '../../domain/usecases/buku_usecases.dart';

class AssociatedBooksState {
  final bool isLoading;
  final List<BukuEntity> books;
  final String errorMessage;

  const AssociatedBooksState({
    this.isLoading = false,
    this.books = const [],
    this.errorMessage = '',
  });

  AssociatedBooksState copyWith({
    bool? isLoading,
    List<BukuEntity>? books,
    String? errorMessage,
  }) {
    return AssociatedBooksState(
      isLoading: isLoading ?? this.isLoading,
      books: books ?? this.books,
      errorMessage: errorMessage ?? this.errorMessage,
    );
  }
}

class AssociatedBooksNotifier extends StateNotifier<AssociatedBooksState> {
  final GetAssociatedBooksUseCase _getAssociatedBooksUseCase;

  AssociatedBooksNotifier(this._getAssociatedBooksUseCase)
      : super(const AssociatedBooksState());

  Future<void> loadAssociatedBooks(int id) async {
    state = state.copyWith(isLoading: true, errorMessage: '');

    final result = await _getAssociatedBooksUseCase.call(id);

    result.fold(
      (failure) {
        state = state.copyWith(
          isLoading: false,
          errorMessage: failure.message,
        );
      },
      (books) {
        state = state.copyWith(
          isLoading: false,
          books: books,
          errorMessage: '',
        );
      },
    );
  }
}

final associatedBooksProvider = StateNotifierProvider.autoDispose
    .family<AssociatedBooksNotifier, AssociatedBooksState, int>(
  (ref, id) {
    return AssociatedBooksNotifier(sl<GetAssociatedBooksUseCase>())
      ..loadAssociatedBooks(id);
  },
);
