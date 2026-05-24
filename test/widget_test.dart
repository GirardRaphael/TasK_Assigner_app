import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:interntask_ai_cloud/main.dart';

void main() {
  testWidgets('shows login screen', (tester) async {
    await tester.pumpWidget(const InternTaskApp());

    expect(find.text('InternTask AI Cloud'), findsOneWidget);
    expect(find.byType(TextField), findsNWidgets(2));
    expect(find.text('Se connecter'), findsOneWidget);
  });
}
