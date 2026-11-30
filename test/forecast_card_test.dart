import 'package:cuaca_app/models/air_quality.dart';
import 'package:cuaca_app/widgets/forecast_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

/// Hari-hari prakiraan harus memenuhi lebar kartu (tanpa ruang kosong di
/// kanan), dan baru bisa digeser bila layar terlalu sempit.
void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  final today = DateTime.now();
  final days = [
    for (var i = 0; i < 7; i++)
      DailyForecast(
        day: DateTime(today.year, today.month, today.day + i),
        avg: 100 + i,
        min: 80,
        max: 150,
      ),
  ];

  Future<void> pump(WidgetTester tester, double width) async {
    tester.view.physicalSize = Size(width, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(20),
            child: ForecastCard(days: days),
          ),
        ),
      ),
    );
  }

  testWidgets('layar lebar: hari dibagi rata sampai tepi kanan', (
    tester,
  ) async {
    await pump(tester, 1280);

    // Tidak memakai list geser.
    expect(find.byType(ListView), findsNothing);

    final card = tester.getRect(find.byType(ForecastCard));
    final last = tester.getRect(find.text('${days.last.avg}'));
    // Hari terakhir berada di bagian paling kanan kartu
    // (sebelum perbaikan, ia berhenti di ~40% lebar kartu).
    expect(last.center.dx, greaterThan(card.right - card.width * 0.1));
  });

  testWidgets('layar HP sempit: 7 hari bisa digeser horizontal', (
    tester,
  ) async {
    await pump(tester, 360);

    expect(find.byType(ListView), findsOneWidget);
    expect(tester.takeException(), isNull); // tidak ada overflow
  });
}
