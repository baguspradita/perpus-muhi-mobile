import 'package:flutter_test/flutter_test.dart';
import 'package:perpus_mobile/domain/entities/buku_entity.dart';
import 'package:perpus_mobile/domain/entities/user_entity.dart';

void main() {
  group('BukuEntity recommendation metadata parsing', () {
    test('parses CBF similarity and FP-Growth association metrics cleanly', () {
      final book = BukuEntity.fromJson({
        'id': 42,
        'judul': 'Basis Data Lanjut',
        'nama_penulis': 'Tim Penulis',
        'penerbit': 'Muhi Press',
        'tahun_terbit': 2025,
        'stok_tersedia': 3,
        'total_salinan': 3,
        'similarity_score': 0.825,
        'match_percentage': '82.5%',
        'confidence': 0.75,
        'confidence_pct': '75%',
        'lift': 1.875,
        'support': 0.3,
        'support_pct': '30%',
        'support_count': 6,
      });

      expect(book.id, 42);
      expect(book.similarityScore, 0.825);
      expect(book.matchPercentage, '82.5%');
      expect(book.confidence, 0.75);
      expect(book.confidencePct, '75%');
      expect(book.lift, 1.875);
      expect(book.support, 0.3);
      expect(book.supportPct, '30%');
      expect(book.supportCount, 6);
    });

    test('keeps optional metric fields null when absent', () {
      final book = BukuEntity.fromJson({
        'id': 1,
        'judul': 'Katalog Standar',
        'nama_penulis': 'Anonim',
        'penerbit': 'Muhi Press',
        'tahun_terbit': 2024,
        'jumlah': 2,
      });

      expect(book.similarityScore, isNull);
      expect(book.matchPercentage, isNull);
      expect(book.confidence, isNull);
      expect(book.lift, isNull);
      expect(book.support, isNull);
      expect(book.confidencePct, isNull);
      expect(book.supportPct, isNull);
      expect(book.supportCount, isNull);
    });
  });

  group('UserEntity jurusan fallback parsing', () {
    test('reads jurusan directly or falls back to nama_jurusan', () {
      final direct = UserEntity.fromJson({
        'id': 1,
        'nama': 'Siswa A',
        'email': 'a@muhi.sch.id',
        'role': 'siswa',
        'jurusan': 'Rekayasa Perangkat Lunak',
      });
      final fallback = UserEntity.fromJson({
        'id': 2,
        'nama': 'Siswa B',
        'email': 'b@muhi.sch.id',
        'role': 'siswa',
        'nama_jurusan': 'Teknik Komputer dan Jaringan',
      });

      expect(direct.jurusan, 'Rekayasa Perangkat Lunak');
      expect(fallback.jurusan, 'Teknik Komputer dan Jaringan');
    });
  });
}
