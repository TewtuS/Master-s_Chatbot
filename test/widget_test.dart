import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:masters_guide/main.dart';

void main() {
  testWidgets(
      'Select a school, search its catalog and inspect a simulated alumni email',
      (tester) async {
    tester.view.physicalSize = const Size(1440, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const MastersGuide());
    await tester.tap(find.text('University of Edinburgh'));
    await tester.pumpAndSettle();
    expect(find.text('Your study guide'), findsOneWidget);
    await tester.tap(find.text('Study options'));
    await tester.pumpAndSettle();
    expect(find.textContaining('The catalog lists:'), findsOneWidget);
    expect(find.text('Simulated sent'), findsNothing);
    await tester.enterText(
        find.byType(TextField), 'What is student life like?');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(find.text('Simulated sent'), findsOneWidget);
    expect(
        find.textContaining('edinburgh.alumni@demo.invalid'), findsOneWidget);
    await tester.tap(find.text('View simulated email'));
    await tester.pumpAndSettle();
    expect(find.text('Simulated alumni email'), findsOneWidget);
    expect(find.textContaining('Student question:\nWhat is student life like?'),
        findsOneWidget);
    expect(find.textContaining('no email has been sent'), findsOneWidget);
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('All universities'));
    await tester.pumpAndSettle();
    expect(find.text('Explore your possibilities'), findsOneWidget);
  });
  testWidgets('Search handles missing matches', (tester) async {
    await tester.pumpWidget(const MastersGuide());
    await tester.enterText(find.byType(TextField), 'does not exist');
    await tester.pumpAndSettle();
    expect(find.text('No matches. Try another search or field of study.'),
        findsOneWidget);
  });
}
