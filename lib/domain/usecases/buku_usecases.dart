import 'package:dartz/dartz.dart';

import '../../core/errors/failures.dart';
import '../entities/buku_entity.dart';
import '../repositories/buku_repository.dart';

class GetAllBukuUseCase {
  final BukuRepository _repository;

  GetAllBukuUseCase(this._repository);

  Future<Either<Failure, List<BukuEntity>>> call({
    String? search,
    int? kategoriId,
    int? lokasiId,
    int page = 1,
    int perPage = 20,
  }) async {
    return _repository.getAllBuku(
      search: search,
      kategoriId: kategoriId,
      lokasiId: lokasiId,
      page: page,
      perPage: perPage,
    );
  }
}

class GetBukuByIdUseCase {
  final BukuRepository _repository;

  GetBukuByIdUseCase(this._repository);

  Future<Either<Failure, BukuEntity>> call(int id) async {
    return _repository.getBukuById(id);
  }
}

class GetFiltersUseCase {
  final BukuRepository _repository;

  GetFiltersUseCase(this._repository);

  Future<Either<Failure, Map<String, dynamic>>> call() async {
    return _repository.getFilters();
  }
}

class GetRekomendasiBukuUseCase {
  final BukuRepository _repository;

  GetRekomendasiBukuUseCase(this._repository);

  Future<Either<Failure, List<BukuEntity>>> call() async {
    return _repository.getRekomendasiBuku();
  }
}

class GetBukuBaruUseCase {
  final BukuRepository _repository;

  GetBukuBaruUseCase(this._repository);

  Future<Either<Failure, List<BukuEntity>>> call() async {
    return _repository.getBukuBaru();
  }
}

class GetBukuPopulerUseCase {
  final BukuRepository _repository;

  GetBukuPopulerUseCase(this._repository);

  Future<Either<Failure, List<BukuEntity>>> call() async {
    return _repository.getBukuPopuler();
  }
}

class GetRelatedBooksUseCase {
  final BukuRepository _repository;

  GetRelatedBooksUseCase(this._repository);

  Future<Either<Failure, List<BukuEntity>>> call(int id) async {
    return _repository.getRelatedBooks(id);
  }
}

class GetAssociatedBooksUseCase {
  final BukuRepository _repository;

  GetAssociatedBooksUseCase(this._repository);

  Future<Either<Failure, List<BukuEntity>>> call(int id) async {
    return _repository.getAssociatedBooks(id);
  }
}
