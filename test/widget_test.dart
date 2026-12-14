import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fintrack_mobile/widgets/common.dart';

void main() {
  testWidgets('KpiValue menampilkan angka rupiah', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(body: KpiValue(value: 250000, color: Colors.white)),
    ));
    await tester.pumpAndSettle();
    expect(find.text('250.000'), findsOneWidget);
    expect(find.text('Rp '), findsOneWidget);
  });
}
