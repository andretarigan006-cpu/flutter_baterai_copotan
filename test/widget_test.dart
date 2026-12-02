import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:baterai_copotan/main.dart';
import 'package:baterai_copotan/login.dart';

void main() {
  testWidgets('Pengujian halaman login aplikasi baterai',
      (WidgetTester tester) async {
    await tester.pumpWidget(const BatteryApp());
    await tester.pumpAndSettle();

    expect(find.byType(MaterialApp), findsOneWidget);
    expect(find.byType(LoginPage), findsOneWidget);
    expect(find.byType(TextField), findsAtLeastNWidgets(2));
  });
}
