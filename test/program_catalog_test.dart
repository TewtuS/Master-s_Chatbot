import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:masters_guide/program_catalog.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('API requests are school scoped and offline fallback is labelled',
      () async {
    final seed = await rootBundle.loadString('assets/data/catalog_seed.json');
    final repository = ProgramRepository(
      client: MockClient((request) async {
        expect(request.url.queryParameters['school'], 'edinburgh');
        return http.Response('unavailable', 503);
      }),
      loadSeed: () async => seed,
    );
    addTearDown(repository.close);
    final result = await repository.load('edinburgh');
    expect(result.isSnapshot, isTrue);
    expect(result.programs.length, 2);
    expect(result.programs.every((p) => p['school_id'] == 'edinburgh'), isTrue);
  });
  test(
      'A wrong-school API response is rejected in favor of the scoped snapshot',
      () async {
    final seed = await rootBundle.loadString('assets/data/catalog_seed.json');
    final data = jsonDecode(seed);
    final repository = ProgramRepository(
      client: MockClient((_) async => http.Response(
          jsonEncode({'programs': data['programs'], 'storage': 'postgresql'}),
          200)),
      loadSeed: () async => seed,
    );
    addTearDown(repository.close);
    final result = await repository.load('tu-delft');
    expect(result.isSnapshot, isTrue);
    expect(result.programs.length, 2);
  });
  testWidgets('Program cards show source evidence and the saved-snapshot label',
      (tester) async {
    tester.view.physicalSize = const Size(1000, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final seed = (await tester.runAsync(() => rootBundle.loadString('assets/data/catalog_seed.json')))!;
    final repository = ProgramRepository(
        client: MockClient((_) async => http.Response('offline', 503)),
        loadSeed: () async => seed);
    addTearDown(repository.close);
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: SingleChildScrollView(
                child: ProgramCatalogPanel(
                    schoolId: 'edinburgh', repository: repository)))));
    await tester.pumpAndSettle();
    expect(find.textContaining('live updates unavailable'), findsOneWidget);
    expect(find.text('Computer Science · MSc'), findsOneWidget);
    expect(find.text('Artificial Intelligence · MSc'), findsOneWidget);
    expect(find.textContaining('official university page'), findsNWidgets(2));
    expect(find.textContaining('Source-reviewed'), findsNWidgets(2));
  });
}
