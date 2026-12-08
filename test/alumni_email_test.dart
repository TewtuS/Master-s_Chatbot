import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:masters_guide/alumni_email.dart';
import 'package:masters_guide/catalog_guidance.dart';
import 'package:masters_guide/main.dart';
import 'package:masters_guide/program_catalog.dart';

Map<String, dynamic> program(
        String id, String name, List<Map<String, String>> facts) =>
    {
      'id': id,
      'school_id': 'ubc-vancouver',
      'name': name,
      'degree': 'MSc',
      'status': 'published',
      'last_reviewed_at': '2026-12-04',
      'needs_review': false,
      'sources': [
        {'id': 'official', 'url': 'https://www.grad.ubc.ca/'}
      ],
      'facts': facts,
    };
final cs = program('cs', 'Computer Science', [
  {
    'label': 'GRE',
    'value': 'Not required.',
    'scope': 'Computer Science only',
    'source_id': 'official'
  },
]);
final dataScience = program('ds', 'Data Science', []);
final catalog = ProgramCatalog([cs, dataScience], 'postgresql');

void main() {
  test('Known program facts answer without creating an email fallback', () {
    final reply = lookupProgramQuestion('Is the GRE required?', catalog, 'cs');
    expect(reply.missingInformation, isFalse);
    expect(reply.text, contains('Not required.'));
    expect(reply.text, contains('Computer Science only'));
  });
  test('Missing information is scoped to the selected program', () {
    expect(
        lookupProgramQuestion('Is the GRE required?', catalog, 'ds')
            .missingInformation,
        isTrue);
    expect(
        lookupProgramQuestion('What are the tuition fees?', catalog, 'cs')
            .missingInformation,
        isTrue);
    expect(
        lookupProgramQuestion('What is student life like?', catalog, 'cs')
            .missingInformation,
        isTrue);
  });
  test('A named program mismatch requests clarification instead of emailing',
      () {
    final reply = lookupProgramQuestion(
        'Is the GRE required for Data Science?', catalog, 'cs');
    expect(reply.missingInformation, isFalse);
    expect(reply.text, contains('Select Data Science'));
  });
  test('Stale evidence cannot be presented as a confirmed answer', () {
    final stale = ProgramCatalog([
      {...cs, 'needs_review': true}
    ], 'bundled_snapshot');
    expect(
        lookupProgramQuestion('Is the GRE required?', stale, 'cs')
            .missingInformation,
        isTrue);
  });
  test(
      'Simulation uses a non-deliverable address and preserves question and context',
      () {
    final email = SimulatedAlumniEmail.forQuestion(
        sequence: 1,
        schoolId: 'ubc-vancouver',
        schoolName: 'University of British Columbia',
        programName: 'Computer Science (MSc)',
        question: 'How is campus housing?',
        at: DateTime.utc(2026, 12, 8, 10));
    expect(email.recipient, 'ubc-vancouver.alumni@demo.invalid');
    expect(email.id, 'SIM-001');
    expect(email.body, contains('How is campus housing?'));
    expect(email.body, contains('University of British Columbia'));
    expect(email.body, contains('no email has been sent'));
  });
  testWidgets(
      'Known answer sends no email; a miss automatically creates one local simulation',
      (tester) async {
    tester.view.physicalSize = const Size(1000, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final requests = <http.Request>[];
    final repository = ProgramRepository(client: MockClient((request) async {
      requests.add(request);
      return http.Response(
          jsonEncode({
            'programs': [cs, dataScience],
            'storage': 'postgresql'
          }),
          200);
    }));
    addTearDown(repository.close);
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: ChatPanel(
                school: schools.firstWhere((s) => s.id == 'ubc-vancouver'),
                repository: repository))));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Is the GRE required?');
    await tester.tap(find.byTooltip('Send question'));
    await tester.pumpAndSettle();
    expect(find.text('Simulated sent'), findsNothing);
    expect(find.textContaining('Not required.'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'How is campus housing?');
    await tester.tap(find.byTooltip('Send question'));
    await tester.pumpAndSettle();
    expect(find.byType(AlumniEmailCard), findsOneWidget);
    expect(find.text('Simulated sent'), findsOneWidget);
    expect(requests.length, 1);
    expect(requests.single.method, 'GET');
    expect(requests.single.url.path, '/api/catalog');
    expect(requests.single.url.queryParameters['school'], 'ubc-vancouver');
    // The fallback never makes an email request or puts the student's question
    // in a URL; the sole network call retrieves school-scoped catalog records.
    expect(requests.single.url.toString(), isNot(contains('housing')));
  });
}
