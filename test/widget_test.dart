import 'package:ansagengenerator/main.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('shows the cross-platform announcement generator shell', (
    tester,
  ) async {
    await tester.pumpWidget(const AnsagengeneratorApp());
    expect(find.text('Ansagengenerator'), findsWidgets);
    expect(find.text('Zielbahnhof'), findsOneWidget);
    expect(find.text('DB'), findsOneWidget);
    expect(find.text('ÖBB'), findsOneWidget);
    expect(find.text('SBB'), findsOneWidget);
  });

  testWidgets('switches the page between DB, ÖBB and SBB', (tester) async {
    await tester.pumpWidget(const AnsagengeneratorApp());

    await tester.tap(find.text('ÖBB'));
    await tester.pump();
    expect(find.text('Zielbahnhof · ÖBB'), findsOneWidget);
    expect(find.textContaining('DB640-Verkehrsstationen'), findsOneWidget);

    await tester.tap(find.text('SBB'));
    await tester.pump();
    expect(find.text('Zielbahnhof · SBB'), findsOneWidget);
    expect(find.textContaining('DIDOK-Abkürzungen'), findsOneWidget);

    await tester.tap(find.text('DB'));
    await tester.pump();
    expect(find.text('Zielbahnhof'), findsOneWidget);
  });
}
