abstract class ApiConstants {
  static const String _defaultHostUrl = 'https://baguspradita.my.id';

  // Dapat di-override saat running: flutter run --dart-define=API_URL=http://192.168.1.6:8000
  static const String _customApiUrl = String.fromEnvironment('API_URL');

  static String get hostUrl {
    final customUrl = _customApiUrl.trim().replaceFirst(RegExp(r'/+$'), '');
    if (customUrl.isNotEmpty) {
      return customUrl;
    }
    return _defaultHostUrl;
  }

  static String get baseUrl => '$hostUrl/api';

  static const String login = '/auth/login';
  static const String register = '/auth/register';
  static const String logout = '/auth/logout';
  static const String me = '/auth/me';
  static const String profile = '/profile';
  static const String profilePassword = '/profile/password';

  static const String bukuFilters = '/buku/filters';
  static const String buku = '/buku';
  static const String jurusanAktif = '/jurusan/aktif';

  static const String peminjaman = '/peminjaman';
  static const String riwayatPeminjaman = '/riwayat-peminjaman';
  static const String riwayatPeminjamanAll = '/riwayat-peminjaman-all';

  static const String notifications = '/notifications';

  static const String dashboard = '/dashboard';
  static const String dashboardRekomendasi = '/dashboard/rekomendasi';
  static const String dashboardBukuBaru = '/dashboard/buku-baru';
  static const String dashboardBukuPopuler = '/dashboard/buku-populer';
  static const String bukuRelated = '/buku/{id}/related';
  static const String bukuAssociations = '/buku/{id}/associations';

  static const String jurusan = '/jurusan';
  static const String kategoriBuku = '/kategori-buku';
  static const String subjekBuku = '/subjek-buku';
  static const String lokasi = '/lokasi';
  static const String masterBuku = '/master-buku';
  static const String siswa = '/siswa';
  static const String guru = '/guru';
}
