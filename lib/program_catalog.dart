import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';

class ProgramCatalog {
  final List<Map<String, dynamic>> programs;
  final String storage;
  const ProgramCatalog(this.programs, this.storage);
  bool get isSnapshot => storage == 'bundled_snapshot';
}

class ProgramRepository {
  final http.Client client;
  final Future<String> Function() loadSeed;
  ProgramRepository({http.Client? client, Future<String> Function()? loadSeed})
      : client = client ?? http.Client(),
        loadSeed = loadSeed ??
            (() => rootBundle.loadString('assets/data/catalog_seed.json'));

  Future<ProgramCatalog> load(String schoolId) async {
    const base = String.fromEnvironment('CATALOG_API_BASE');
    final uri = (base.isEmpty ? Uri.base : Uri.parse(base))
        .resolve('/api/catalog')
        .replace(queryParameters: {'school': schoolId});
    try {
      final response =
          await client.get(uri).timeout(const Duration(seconds: 8));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final programs =
            (data['programs'] as List).cast<Map<String, dynamic>>();
        if (programs.any(
            (p) => p['school_id'] != schoolId || p['status'] != 'published')) {
          throw const FormatException('Unexpected catalog scope');
        }
        return ProgramCatalog(programs, data['storage'] as String);
      }
    } catch (_) {
      // A bundled snapshot is explicitly labelled and never presented as live.
    }
    final data = jsonDecode(await loadSeed()) as Map<String, dynamic>;
    final programs = (data['programs'] as List)
        .cast<Map<String, dynamic>>()
        .where((p) => p['school_id'] == schoolId && p['status'] == 'published')
        .toList();
    for (final p in programs) {
      final reviewed =
          DateTime.tryParse(p['last_reviewed_at'] as String? ?? '');
      p['needs_review'] = reviewed == null ||
          DateTime.now().toUtc().difference(reviewed).inDays > 30;
    }
    return ProgramCatalog(programs, 'bundled_snapshot');
  }

  void close() => client.close();
}

class ProgramCatalogPanel extends StatefulWidget {
  final String schoolId;
  final ProgramRepository? repository;
  const ProgramCatalogPanel(
      {super.key, required this.schoolId, this.repository});
  @override
  State<ProgramCatalogPanel> createState() => _ProgramCatalogPanelState();
}

class _ProgramCatalogPanelState extends State<ProgramCatalogPanel> {
  late final ProgramRepository repository;
  late Future<ProgramCatalog> future;
  @override
  void initState() {
    super.initState();
    repository = widget.repository ?? ProgramRepository();
    future = repository.load(widget.schoolId);
  }

  @override
  void didUpdateWidget(covariant ProgramCatalogPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.schoolId != widget.schoolId) {
      future = repository.load(widget.schoolId);
    }
  }

  @override
  void dispose() {
    if (widget.repository == null) {
      repository.close();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<ProgramCatalog>(
      future: future,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: LinearProgressIndicator());
        }
        if (snapshot.hasError) {
          return const Text(
              'The program catalog could not be loaded. Please try again later.');
        }
        final catalog = snapshot.data!;
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            const Expanded(
                child: Text('Master’s programs',
                    style:
                        TextStyle(fontSize: 23, fontWeight: FontWeight.bold))),
            IconButton(
                tooltip: 'Refresh programs',
                onPressed: () =>
                    setState(() => future = repository.load(widget.schoolId)),
                icon: const Icon(Icons.refresh)),
          ]),
          Text(
              catalog.isSnapshot
                  ? 'Saved source-reviewed snapshot · live updates unavailable'
                  : 'Published program catalog',
              style: const TextStyle(fontSize: 12, color: Colors.black54)),
          const SizedBox(height: 12),
          const Text(
              'Only the facts listed below have been checked. Missing fees, deadlines and requirements still need review. A source review is not an admissions decision.',
              style:
                  TextStyle(fontSize: 13, height: 1.5, color: Colors.black54)),
          const SizedBox(height: 14),
          if (catalog.programs.isEmpty)
            const Text(
                'No reviewed programs are published for this school yet.'),
          ...catalog.programs.map((p) => Card(
              elevation: 0,
              color: Colors.white,
              margin: const EdgeInsets.only(bottom: 16),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: const BorderSide(color: Color(0xFFE0E5DF))),
              child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('${p['name']} · ${p['degree']}',
                            style: const TextStyle(
                                fontSize: 20, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 9),
                        Text(p['summary'] as String,
                            style: const TextStyle(height: 1.5)),
                        const SizedBox(height: 14),
                        Text('Intake: ${p['intake']}',
                            style:
                                const TextStyle(fontWeight: FontWeight.w600)),
                        const SizedBox(height: 7),
                        Text(p['applicant_scope'] as String,
                            style: const TextStyle(
                                fontSize: 12,
                                height: 1.5,
                                color: Colors.black54)),
                        const Divider(height: 28),
                        ...(p['facts'] as List).map((fact) => Padding(
                            padding: const EdgeInsets.only(bottom: 14),
                            child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(fact['label'] as String,
                                      style: const TextStyle(
                                          fontWeight: FontWeight.bold)),
                                  const SizedBox(height: 4),
                                  Text(fact['value'] as String,
                                      style: const TextStyle(height: 1.5)),
                                  const SizedBox(height: 4),
                                  Text(
                                      'Applies to: ${fact['scope']} · source: ${fact['source_id']}',
                                      style: const TextStyle(
                                          fontSize: 11,
                                          height: 1.5,
                                          color: Colors.black54)),
                                ]))),
                        Text(
                            p['needs_review'] == true
                                ? 'Review due · last reviewed ${p['last_reviewed_at'] ?? 'not recorded'}'
                                : 'Source-reviewed ${p['last_reviewed_at']}',
                            style: TextStyle(
                                fontSize: 12,
                                color: p['needs_review'] == true
                                    ? Colors.deepOrange.shade800
                                    : const Color(0xFF246B54))),
                        const SizedBox(height: 8),
                        ...(p['sources'] as List).map((source) => Align(
                            alignment: Alignment.centerLeft,
                            child: TextButton.icon(
                                style: TextButton.styleFrom(
                                    padding: EdgeInsets.zero),
                                onPressed: () async {
                                  final url =
                                      Uri.tryParse(source['url'] as String);
                                  if (url == null || url.scheme != 'https') {
                                    return;
                                  }
                                  final messenger =
                                      ScaffoldMessenger.of(context);
                                  try {
                                    if (!await launchUrl(url,
                                        mode: LaunchMode.externalApplication)) {
                                      messenger.showSnackBar(const SnackBar(
                                          content: Text(
                                              'Could not open the source. Please try again.')));
                                    }
                                  } catch (_) {
                                    messenger.showSnackBar(const SnackBar(
                                        content: Text(
                                            'Could not open the source. Please try again.')));
                                  }
                                },
                                icon: const Icon(Icons.open_in_new, size: 15),
                                label: Text(source['title'] as String,
                                    style: const TextStyle(fontSize: 12)))))
                      ])))),
        ]);
      });
}
