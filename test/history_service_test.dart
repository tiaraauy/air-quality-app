import 'package:cuaca_app/services/history_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Menguji query SQL riwayat dengan SQLite sungguhan (lewat ffi, di memori).
void main() {
  setUpAll(sqfliteFfiInit);

  HistoryService newService() => HistoryService(
    dbFactory: databaseFactoryFfi,
    dbPath: inMemoryDatabasePath,
  );

  test('terbaru di atas, duplikat dipindah ke atas (bukan dobel)', () async {
    final h = newService();
    await h.add('jakarta', 'Jakarta');
    await Future<void>.delayed(const Duration(milliseconds: 5));
    await h.add('@13654', 'Maros');
    await Future<void>.delayed(const Duration(milliseconds: 5));
    await h.add('jakarta', 'Jakarta');

    final all = await h.getAll();
    expect(all.map((e) => e.query), ['jakarta', '@13654']);
    expect(all.first.label, 'Jakarta');
  });

  test('maksimal 10 item, yang paling lama terhapus', () async {
    final h = newService();
    for (var i = 1; i <= 12; i++) {
      await h.add('kota$i', 'Kota $i');
      await Future<void>.delayed(const Duration(milliseconds: 2));
    }

    final all = await h.getAll();
    expect(all, hasLength(HistoryService.maxItems));
    expect(all.first.query, 'kota12');
    expect(all.map((e) => e.query), isNot(contains('kota1')));
    expect(all.map((e) => e.query), isNot(contains('kota2')));
  });
}
