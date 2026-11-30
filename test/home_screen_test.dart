import 'dart:async';
import 'dart:convert';

import 'package:cuaca_app/models/search_history.dart';
import 'package:cuaca_app/screens/home_screen.dart';
import 'package:cuaca_app/services/history_service.dart';
import 'package:cuaca_app/services/waqi_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Widget test 3 state FutureBuilder memakai API tiruan.
void main() {
  // Jangan unduh font saat test (tidak ada internet di test).
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);
  // SharedPreferences tiruan (kosong) untuk setiap test.
  setUp(() => SharedPreferences.setMockInitialValues({}));

  Widget app(WaqiService service, {HistoryService? history}) => MaterialApp(
    home: HomeScreen(service: service, history: history ?? _MemoryHistory()),
  );

  http.Response ok(Object data) =>
      http.Response(jsonEncode({'status': 'ok', 'data': data}), 200);

  final jakarta = {
    'aqi': 106,
    'city': {'name': 'Kemayoran, Indonesia'},
    'iaqi': {
      'pm25': {'v': 106},
      't': {'v': 26},
      'h': {'v': 80},
    },
    'time': {'iso': '2026-11-28T19:00:00+07:00'},
  };

  testWidgets('loading -> sukses menampilkan AQI dan tile yang tersedia', (
    tester,
  ) async {
    // Ukuran HP kecil (360 x 760 dp) untuk memastikan tidak ada overflow.
    tester.view.physicalSize = const Size(1080, 2280);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    final gate = Completer<http.Response>();
    final service = WaqiService(
      token: 't',
      client: MockClient((_) => gate.future),
    );

    await tester.pumpWidget(app(service));
    // State 1: loading
    expect(find.bySemanticsLabel('Memuat data kualitas udara'), findsOneWidget);

    gate.complete(ok(jakarta));
    await tester.pumpAndSettle();

    // State 3: sukses
    expect(find.text('106'), findsWidgets);
    expect(find.text('Kemayoran, Indonesia'), findsOneWidget);
    expect(find.text('Tidak Sehat bagi Kelompok Sensitif'), findsOneWidget);

    // Grid detail ada di bawah layar HP kecil -> gulir dulu.
    await tester.drag(find.byType(ListView).first, const Offset(0, -600));
    await tester.pumpAndSettle();
    expect(find.text('PM2.5'), findsOneWidget);
    expect(find.text('Suhu'), findsOneWidget);
    expect(find.text('PM10'), findsNothing); // tidak ada di respons
  });

  testWidgets('error -> pesan ramah, lalu "Coba lagi" memuat ulang', (
    tester,
  ) async {
    var calls = 0;
    final service = WaqiService(
      token: 't',
      client: MockClient((_) async {
        calls++;
        return calls == 1
            ? http.Response(
                jsonEncode({'status': 'error', 'data': 'Unknown station'}),
                200,
              )
            : ok(jakarta);
      }),
    );

    await tester.pumpWidget(app(service));
    await tester.pumpAndSettle();

    // State 2: error
    expect(find.text('Kota tidak ditemukan'), findsOneWidget);
    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();

    expect(calls, 2);
    expect(find.text('Kemayoran, Indonesia'), findsOneWidget);
  });

  testWidgets('submit pencarian memanggil /feed/{kota}', (tester) async {
    final paths = <String>[];
    final service = WaqiService(
      token: 't',
      client: MockClient((req) async {
        paths.add(req.url.path);
        return ok(jakarta);
      }),
    );

    await tester.pumpWidget(app(service));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'maros');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();

    expect(paths, contains('/feed/maros/'));
    // Habiskan timer debounce saran (400 ms) sebelum test selesai.
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();

    // Pencarian berhasil -> kota tersimpan.
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('last_city'), 'maros');
  });

  testWidgets('saat dibuka, memuat kota terakhir dari SharedPreferences', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({'last_city': '@13654'});
    final paths = <String>[];
    final service = WaqiService(
      token: 't',
      client: MockClient((req) async {
        paths.add(req.url.path);
        return ok(jakarta);
      }),
    );

    await tester.pumpWidget(app(service));
    await tester.pumpAndSettle();

    expect(paths.first, '/feed/@13654/'); // bukan kota default
  });

  testWidgets('pencarian gagal TIDAK menimpa kota tersimpan', (tester) async {
    SharedPreferences.setMockInitialValues({'last_city': 'jakarta'});
    final service = WaqiService(
      token: 't',
      client: MockClient((req) async {
        return req.url.path == '/feed/jakarta/'
            ? ok(jakarta)
            : http.Response(
                jsonEncode({'status': 'error', 'data': 'Unknown station'}),
                200,
              );
      }),
    );

    await tester.pumpWidget(app(service));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'makassar');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();

    expect(find.text('Kota tidak ditemukan'), findsOneWidget);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('last_city'), 'jakarta');
  });

  testWidgets('tips kesehatan sesuai kategori ditampilkan', (tester) async {
    final service = WaqiService(
      token: 't',
      client: MockClient((_) async => ok(jakarta)),
    );
    await tester.pumpWidget(app(service));
    await tester.pumpAndSettle();

    expect(find.text('Tips Kesehatan'), findsOneWidget);
    expect(find.textContaining('Anak-anak, lansia'), findsOneWidget); // AQI 106
  });

  testWidgets('pull-to-refresh: data lama tetap tampil, lalu diperbarui', (
    tester,
  ) async {
    var calls = 0;
    Completer<http.Response>? pending;
    final service = WaqiService(
      token: 't',
      client: MockClient((_) {
        calls++;
        if (calls == 1) return Future.value(ok(jakarta));
        pending = Completer();
        return pending!.future;
      }),
    );
    await tester.pumpWidget(app(service));
    await tester.pumpAndSettle();

    await tester.fling(find.byType(ListView).first, const Offset(0, 400), 1000);
    await tester.pump(); // mulai refresh
    await tester.pump(const Duration(seconds: 1));

    expect(calls, 2);
    // Selama refresh, skeleton TIDAK muncul dan data lama masih ada.
    expect(find.bySemanticsLabel('Memuat data kualitas udara'), findsNothing);
    expect(find.text('Kemayoran, Indonesia'), findsOneWidget);

    pending!.complete(ok({...jakarta, 'aqi': 42}));
    await tester.pumpAndSettle();
    expect(find.text('42'), findsWidgets);
    expect(find.text('Baik'), findsOneWidget);
  });

  testWidgets('server tidak merespons -> pesan timeout', (tester) async {
    final service = WaqiService(
      token: 't',
      client: MockClient((_) => Completer<http.Response>().future),
    );
    await tester.pumpWidget(app(service));
    await tester.pump(const Duration(seconds: 11)); // > timeout 10 detik
    await tester.pumpAndSettle();

    expect(find.text('Waktu habis'), findsOneWidget);
    expect(find.text('Coba lagi'), findsOneWidget);
  });

  testWidgets('riwayat: pencarian berhasil jadi chip, tap chip memuat ulang', (
    tester,
  ) async {
    final paths = <String>[];
    final history = _MemoryHistory();
    final service = WaqiService(
      token: 't',
      client: MockClient((req) async {
        paths.add(req.url.path);
        return req.url.path == '/feed/makassar/'
            ? http.Response(
                jsonEncode({'status': 'error', 'data': 'Unknown station'}),
                200,
              )
            : ok(jakarta);
      }),
    );

    await tester.pumpWidget(app(service, history: history));
    await tester.pumpAndSettle();
    // Load awal (kota default) TIDAK masuk riwayat.
    expect(history.items, isEmpty);

    Future<void> search(String text) async {
      await tester.enterText(find.byType(TextField), text);
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pumpAndSettle();
    }

    await search('  Kota Baru ');
    await search('makassar'); // gagal -> tidak masuk riwayat
    expect(history.items.map((e) => e.query), ['kota baru']);
    expect(find.text('Kota Baru'), findsOneWidget); // chip

    paths.clear();
    await tester.tap(find.text('Kota Baru'));
    await tester.pumpAndSettle();
    expect(paths, ['/feed/kota%20baru/']); // spasi di-encode di URL
  });
}

/// Riwayat palsu di memori (sqflite tidak tersedia di widget test).
class _MemoryHistory extends HistoryService {
  final items = <SearchHistory>[];

  @override
  Future<List<SearchHistory>> getAll() async => List.of(items);

  @override
  Future<void> add(String query, String label) async {
    items
      ..removeWhere((e) => e.query == query)
      ..insert(
        0,
        SearchHistory(query: query, label: label, searchedAt: DateTime.now()),
      );
  }
}
