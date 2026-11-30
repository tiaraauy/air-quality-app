import 'dart:async';
import 'dart:convert';

import 'package:cuaca_app/models/search_history.dart';
import 'package:cuaca_app/screens/city_screen.dart';
import 'package:cuaca_app/screens/home_screen.dart';
import 'package:cuaca_app/services/history_service.dart';
import 'package:cuaca_app/services/waqi_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Widget test Beranda & halaman kota memakai API tiruan.
void main() {
  // Jangan unduh font saat test (tidak ada internet di test).
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);
  // SharedPreferences tiruan (kosong) untuk setiap test.
  setUp(() => SharedPreferences.setMockInitialValues({}));

  Widget app(WaqiService service, {HistoryService? history}) => MaterialApp(
    // Matikan animasi berulang (maskot "bernapas") agar pumpAndSettle selesai.
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(disableAnimations: true),
      child: child!,
    ),
    home: HomeScreen(service: service, history: history ?? _MemoryHistory()),
  );

  http.Response ok(Object data) =>
      http.Response(jsonEncode({'status': 'ok', 'data': data}), 200);

  final notFound = http.Response(
    jsonEncode({'status': 'error', 'data': 'Unknown station'}),
    200,
  );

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

  /// Ketik di search bar Beranda lalu tekan enter.
  Future<void> search(WidgetTester tester, String text) async {
    await tester.enterText(find.byType(TextField), text);
    await tester.testTextInput.receiveAction(TextInputAction.search);
    // Habiskan timer debounce saran (400 ms).
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();
  }

  testWidgets('Beranda: loading -> sukses kota default (Jakarta)', (
    tester,
  ) async {
    // Ukuran HP kecil (360 x 760 dp) untuk memastikan tidak ada overflow.
    tester.view.physicalSize = const Size(1080, 2280);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    final paths = <String>[];
    final gate = Completer<http.Response>();
    final service = WaqiService(
      token: 't',
      client: MockClient((req) {
        paths.add(req.url.path);
        return gate.future;
      }),
    );

    await tester.pumpWidget(app(service));
    await tester.pump();
    expect(find.bySemanticsLabel('Memuat data kualitas udara'), findsOneWidget);

    gate.complete(ok(jakarta));
    await tester.pumpAndSettle();

    expect(paths, ['/feed/jakarta/']);
    expect(find.text('Kota utama · Jakarta'), findsOneWidget);
    expect(find.text('106'), findsWidgets);
    expect(find.text('Kemayoran, Indonesia'), findsOneWidget);
    expect(find.text('Tidak Sehat bagi Kelompok Sensitif'), findsOneWidget);

    await tester.drag(find.byType(ListView).first, const Offset(0, -600));
    await tester.pumpAndSettle();
    expect(find.text('PM2.5'), findsOneWidget);
    expect(find.text('Suhu'), findsOneWidget);
    expect(find.text('PM10'), findsNothing); // tidak ada di respons
    expect(find.text('Perkiraan Harian'), findsNothing); // tidak ada forecast
  });

  testWidgets('prakiraan harian tampil bila API menyediakannya', (
    tester,
  ) async {
    final now = DateTime.now();
    String day(int add) => DateTime(
      now.year,
      now.month,
      now.day + add,
    ).toIso8601String().substring(0, 10);
    final service = WaqiService(
      token: 't',
      client: MockClient(
        (_) async => ok({
          ...jakarta,
          'forecast': {
            'daily': {
              'pm25': [
                {'day': day(-1), 'avg': 10, 'min': 5, 'max': 15}, // kemarin
                {'day': day(0), 'avg': 120, 'min': 90, 'max': 150},
                {'day': day(1), 'avg': 80, 'min': 60, 'max': 99},
              ],
            },
          },
        }),
      ),
    );
    await tester.pumpWidget(app(service));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView).first, const Offset(0, -400));
    await tester.pumpAndSettle();

    expect(find.text('Perkiraan Harian'), findsOneWidget);
    expect(find.text('Hari ini'), findsOneWidget);
    expect(find.text('Besok'), findsOneWidget);
    expect(find.text('5–15'), findsNothing); // hari kemarin dibuang
  });

  testWidgets('Beranda error -> "Coba lagi" memuat ulang', (tester) async {
    var calls = 0;
    final service = WaqiService(
      token: 't',
      client: MockClient((_) async => ++calls == 1 ? notFound : ok(jakarta)),
    );

    await tester.pumpWidget(app(service));
    await tester.pumpAndSettle();

    expect(find.text('Kota tidak ditemukan'), findsOneWidget);
    // Di Beranda tidak ada "Kembali ke Beranda".
    expect(find.text('Kembali ke Beranda'), findsNothing);
    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();

    expect(calls, 2);
    expect(find.text('Kemayoran, Indonesia'), findsOneWidget);
  });

  testWidgets('cari kota -> halaman kota, tombol ← kembali ke Beranda', (
    tester,
  ) async {
    final paths = <String>[];
    final history = _MemoryHistory();
    final service = WaqiService(
      token: 't',
      client: MockClient((req) async {
        paths.add(req.url.path);
        return ok(jakarta);
      }),
    );

    await tester.pumpWidget(app(service, history: history));
    await tester.pumpAndSettle();
    await search(tester, '  Kota Baru ');

    expect(paths.last, '/feed/kota%20baru/'); // spasi di-encode di URL
    expect(find.byType(CityScreen), findsOneWidget);
    expect(history.items.map((e) => e.query), ['kota baru']);

    await tester.tap(find.byTooltip('Kembali ke Beranda'));
    await tester.pumpAndSettle();

    expect(find.byType(CityScreen), findsNothing);
    expect(find.text('Kota utama · Jakarta'), findsOneWidget);
    expect(find.text('Pencarian terakhir'), findsOneWidget);
    expect(find.text('Kota Baru'), findsOneWidget); // chip riwayat
  });

  testWidgets('kota tidak ditemukan -> "Kembali ke Beranda", tanpa riwayat', (
    tester,
  ) async {
    final history = _MemoryHistory();
    final service = WaqiService(
      token: 't',
      client: MockClient(
        (req) async =>
            req.url.path == '/feed/jakarta/' ? ok(jakarta) : notFound,
      ),
    );

    await tester.pumpWidget(app(service, history: history));
    await tester.pumpAndSettle();
    await search(tester, 'makassar');

    expect(find.text('Kota tidak ditemukan'), findsOneWidget);
    expect(find.text('Coba lagi'), findsNothing); // percuma untuk kasus ini
    expect(find.byTooltip('Jadikan kota utama'), findsNothing);

    await tester.tap(find.text('Kembali ke Beranda'));
    await tester.pumpAndSettle();

    expect(find.byType(CityScreen), findsNothing);
    expect(find.text('Kemayoran, Indonesia'), findsOneWidget);
    expect(history.items, isEmpty);
    expect(find.text('Pencarian terakhir'), findsNothing);
  });

  testWidgets('tap chip riwayat membuka halaman kota tersebut', (tester) async {
    final paths = <String>[];
    final history = _MemoryHistory()
      ..items.add(
        SearchHistory(query: 'maros', label: 'Maros', searchedAt: DateTime(0)),
      );
    final service = WaqiService(
      token: 't',
      client: MockClient((req) async {
        paths.add(req.url.path);
        return ok(jakarta);
      }),
    );

    await tester.pumpWidget(app(service, history: history));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Maros'));
    await tester.pumpAndSettle();

    expect(paths.last, '/feed/maros/');
    expect(find.byType(CityScreen), findsOneWidget);
  });

  testWidgets('jadikan kota utama -> Beranda memuat kota itu & tersimpan', (
    tester,
  ) async {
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
    await search(tester, 'bandung');

    await tester.tap(find.byTooltip('Jadikan kota utama'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Sudah jadi kota utama'), findsOneWidget);

    paths.clear();
    await tester.tap(find.byTooltip('Kembali ke Beranda'));
    await tester.pumpAndSettle();

    expect(find.text('Kota utama · Bandung'), findsOneWidget);
    expect(paths, ['/feed/bandung/']);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('home_city_query'), 'bandung');
  });

  testWidgets('saat dibuka, memuat kota utama dari SharedPreferences', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'home_city_query': '@13654',
      'home_city_label': 'Maros',
    });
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
    expect(find.text('Kota utama · Maros'), findsOneWidget);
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
