

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:greenhouse_async_app/main.dart';

void main() {
  testWidgets('Greenhouse app starts successfully', (tester) async {
    await tester.pumpWidget(const GreenhouseApp());

    expect(find.byType(GreenhouseDashboard), findsOneWidget);

    await tester.pump(const Duration(seconds: 2));
    await tester.pump();

    await tester.pumpWidget(const SizedBox());
    await tester.pump();
  });
}

