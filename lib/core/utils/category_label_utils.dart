/// Normalizes Indonesian library category labels from the backend into
/// consistent English UI labels across catalog chips, book detail, and loans.
class CategoryLabelUtils {
  const CategoryLabelUtils._();

  static const Map<String, String> _indonesianToEnglish = {
    'fiksi': 'Fiction',
    'non fiksi': 'Non-Fiction',
    'non-fiksi': 'Non-Fiction',
    'nonfiksi': 'Non-Fiction',
    'buku pelajaran': 'Textbook',
    'pelajaran': 'Textbook',
    'textbook': 'Textbook',
    'modul': 'Textbook',
    'referensi': 'Reference',
    'sains': 'Science',
    'ipa': 'Science',
    'sejarah': 'History',
    'teknologi': 'Technology',
    'komputer': 'Technology',
    'informatika': 'Technology',
    'sastra': 'Literature',
    'bahasa': 'Literature',
    'agama': 'Religion',
    'keagamaan': 'Religion',
    'pendidikan agama islam': 'Religion',
    'kamus': 'Dictionary',
    'ensiklopedia': 'Encyclopedia',
    'biografi': 'Biography',
    'majalah': 'Journal',
    'jurnal': 'Journal',
    'umum': 'General',
  };

  static String toEnglishLabel(String? raw, {String fallback = 'Other'}) {
    final trimmed = raw?.trim() ?? '';
    if (trimmed.isEmpty) return fallback;
    final mapped = _indonesianToEnglish[trimmed.toLowerCase()];
    return mapped ?? trimmed;
  }
}
