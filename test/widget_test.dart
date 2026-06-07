import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:studysprint/main.dart';

void main() {
  testWidgets('app smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const StudySprintApp());

    expect(find.text('Study Sprint 📚'), findsOneWidget);
  });
}