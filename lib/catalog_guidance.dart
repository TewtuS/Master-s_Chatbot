import 'program_catalog.dart';

class CatalogReply {
  final String text;
  final bool missingInformation;
  const CatalogReply(this.text, {this.missingInformation = false});
}

/// Conservative, deterministic demo lookup. It is not an LLM or an admission
/// assessment. A miss is returned only after the selected program is searched.
CatalogReply lookupProgramQuestion(
    String question, ProgramCatalog catalog, String? programId) {
  final q = question.toLowerCase();
  if (RegExp(
          r'^(study options|available programs|which programs( are available)?\??|what programs( are available| do you (have|offer))?\??)$')
      .hasMatch(q)) {
    if (catalog.programs.isEmpty) {
      return const CatalogReply(
          'No published programs are recorded for this school.',
          missingInformation: true);
    }
    return CatalogReply(
        'The catalog lists:\n${catalog.programs.map((p) => '• ${p['name']} (${p['degree']})').join('\n')}\n\nChoose a program above for a specific question.');
  }
  final selected = catalog.programs.where((p) => p['id'] == programId);
  if (selected.isEmpty) {
    return const CatalogReply(
        'No program information is recorded for this school yet.',
        missingInformation: true);
  }
  final program = selected.first;
  // A question about another named program needs a scope change, not an email.
  for (final other in catalog.programs) {
    if (other['id'] != programId &&
        q.contains((other['name'] as String).toLowerCase())) {
      return CatalogReply(
          'You currently selected ${program['name']}. Select ${other['name']} above so I can search the right program.');
    }
  }
  if (program['needs_review'] == true) {
    return const CatalogReply(
        'This program’s saved sources need another review. I cannot confirm an up-to-date answer from the catalog.',
        missingInformation: true);
  }
  if (RegExp(r'\b(housing|accommodation|student life|internship|internships|experience|experiences)\b')
          .hasMatch(q) ||
      RegExp(r'\b(prepare|preparation|recommend|recommended)\b').hasMatch(q)) {
    return CatalogReply(
        'The catalog does not contain personal advice for this question about ${program['name']}.',
        missingInformation: true);
  }
  List<String> labels = [];
  if (RegExp(r'\bgre\b').hasMatch(q)) {
    labels = ['gre'];
  } else if (RegExp(r'\b(references|reference|referees|referee)\b')
      .hasMatch(q)) {
    labels = ['references'];
  } else if (RegExp(r'\b(supervisor|supervisors)\b').hasMatch(q)) {
    labels = ['supervisor contact'];
  } else if (q.contains('how long') || q.contains('duration')) {
    labels = ['duration', 'duration and credits'];
  } else if (RegExp(r'\b(tuition|fees|fee|cost)\b').hasMatch(q)) {
    labels = ['tuition', 'fees'];
  } else if (RegExp(r'\b(deadline|deadlines)\b').hasMatch(q)) {
    labels = [
      'application deadline',
      'transcript deadline',
      'reference deadline'
    ];
  } else if (RegExp(r'\b(scholarship|scholarships|funding)\b').hasMatch(q)) {
    labels = ['scholarships', 'funding'];
  } else if (RegExp(r'\b(ielts|toefl|english|language)\b').hasMatch(q)) {
    labels = ['english language requirements', 'language requirements'];
  } else if (q.contains('research project')) {
    labels = ['research preparation'];
  } else if (RegExp(r'\b(gpa|cgpa|grades|grade)\b').hasMatch(q)) {
    labels = ['subject preparation'];
  } else if (RegExp(
          r'\b(prerequisite|prerequisites|eligibility|requirements|background)\b')
      .hasMatch(q)) {
    labels = [
      'academic background',
      'subject preparation',
      'research preparation'
    ];
  } else if (RegExp(r'\b(intake|start|starts)\b').hasMatch(q)) {
    labels = ['start period'];
  }
  // A compound question is not fully answered just because one keyword matched.
  // Never treat partial overlap as proof that the whole question is covered.
  final topicGroups = [
    RegExp(r'\bgre\b'),
    RegExp(r'\b(references|reference|referees|referee)\b'),
    RegExp(r'\b(supervisor|supervisors)\b'),
    RegExp(r'\b(tuition|fees|fee|cost)\b'),
    RegExp(r'\b(deadline|deadlines)\b'),
    RegExp(r'\b(scholarship|scholarships|funding)\b'),
    RegExp(r'\b(ielts|toefl|english|language)\b'),
  ];
  if (topicGroups.where((pattern) => pattern.hasMatch(q)).length > 1) {
    return const CatalogReply(
        'Please ask one topic at a time, so I can distinguish a recorded answer from missing information.');
  }
  final facts = (program['facts'] as List)
      .where((f) => labels.contains((f['label'] as String).toLowerCase()))
      .toList();
  if (facts.isEmpty) {
    return CatalogReply(
        'I couldn’t find an answer to this question in the ${program['name']} catalog record.',
        missingInformation: true);
  }
  final sources = (program['sources'] as List);
  final evidence = facts.map((f) {
    final source = sources.where((s) => s['id'] == f['source_id']);
    return '${f['label']}: ${f['value']}\nApplies to: ${f['scope']}\n${source.isEmpty ? '' : source.first['url']}';
  }).join('\n\n');
  final origin = catalog.isSnapshot
      ? 'saved catalog snapshot'
      : 'published program catalog';
  return CatalogReply(
      '${program['name']} (${program['degree']})\n\n$evidence\n\nSource: $origin · reviewed ${program['last_reviewed_at']}. This covers the listed facts only; confirm full requirements with the university.');
}
