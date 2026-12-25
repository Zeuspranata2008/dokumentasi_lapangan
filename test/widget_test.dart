import 'package:flutter_test/flutter_test.dart';

import 'package:dokumentasi_lapangan/main.dart';

void main() {
  testWidgets('Menampilkan galeri kosong', (WidgetTester tester) async {
    await tester.pumpWidget(const MyApp());

    expect(find.text('Dokumentasi Lapangan'), findsOneWidget);
    expect(find.text('Belum ada foto dokumentasi'), findsOneWidget);
    expect(find.byTooltip('Tambah foto'), findsOneWidget);
  });
}
