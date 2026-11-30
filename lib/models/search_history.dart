/// Satu baris riwayat pencarian (tabel SQLite `history`).
class SearchHistory {
  const SearchHistory({
    required this.query,
    required this.label,
    required this.searchedAt,
  });

  /// Yang dikirim ke API: nama kota ("jakarta") atau id stasiun ("@13654").
  final String query;

  /// Teks yang ditampilkan di chip, mis. "Jakarta" atau "Maros".
  final String label;

  final DateTime searchedAt;

  factory SearchHistory.fromMap(Map<String, Object?> map) => SearchHistory(
    query: map['query'] as String? ?? '',
    label: map['label'] as String? ?? '',
    searchedAt: DateTime.fromMillisecondsSinceEpoch(
      map['searched_at'] as int? ?? 0,
    ),
  );

  Map<String, Object?> toMap() => {
    'query': query,
    'label': label,
    'searched_at': searchedAt.millisecondsSinceEpoch,
  };
}
