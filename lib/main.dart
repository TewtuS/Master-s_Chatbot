import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'program_catalog.dart';
import 'catalog_guidance.dart';
import 'alumni_email.dart';

void main() => runApp(const MastersGuide());

const ink = Color(0xFF192F2B);
const green = Color(0xFF246B54);
const cream = Color(0xFFF6F5F0);

class School {
  final String name, city, country, initials, description;
  final List<String> subjects;
  final Color color;
  String get id => const {
        'University of Edinburgh': 'edinburgh',
        'Delft University of Technology': 'tu-delft',
        'University of Melbourne': 'melbourne',
        'University of British Columbia': 'ubc-vancouver',
      }[name]!;
  const School(this.name, this.city, this.country, this.initials,
      this.description, this.subjects, this.color);
}

const schools = [
  School(
      'University of Edinburgh',
      'Edinburgh',
      'United Kingdom',
      'E',
      'A historic university in a city full of ideas. Explore a research-led learning environment and a vibrant international student community.',
      ['Computer Science', 'Business', 'Engineering'],
      Color(0xFFDCE5DD)),
  School(
      'Delft University of Technology',
      'Delft',
      'Netherlands',
      'D',
      'A technical university with a focus on design, engineering, and solving real-world challenges through collaborative research.',
      ['Engineering', 'Computer Science', 'Design'],
      Color(0xFFDCE8EE)),
  School(
      'University of Melbourne',
      'Melbourne',
      'Australia',
      'M',
      'An urban campus and a broad graduate learning environment, bringing together students across research and professional disciplines.',
      ['Business', 'Engineering', 'Design'],
      Color(0xFFE9E0D3)),
  School(
      'University of British Columbia',
      'Vancouver',
      'Canada',
      'U',
      'A research-focused university surrounded by the Pacific coast, with a diverse community and interdisciplinary graduate study.',
      ['Computer Science', 'Business', 'Engineering'],
      Color(0xFFE0E4D5)),
];

class MastersGuide extends StatelessWidget {
  const MastersGuide({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Next Chapter · Master’s explorer',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
            useMaterial3: true,
            scaffoldBackgroundColor: cream,
            colorScheme: ColorScheme.fromSeed(seedColor: green),
            fontFamily: 'Arial',
            textTheme: const TextTheme(bodyMedium: TextStyle(color: ink))),
        home: const Explorer(),
      );
}

class Explorer extends StatefulWidget {
  const Explorer({super.key});
  @override
  State<Explorer> createState() => _ExplorerState();
}

class _ExplorerState extends State<Explorer> {
  School? selected;
  String query = '', subject = 'All fields';
  final search = TextEditingController();
  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Column(children: [
          Container(
              padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 21),
              decoration: const BoxDecoration(
                  color: Colors.white,
                  border: Border(bottom: BorderSide(color: Color(0xFFE2E5DE)))),
              child: Row(children: [
                const Icon(Icons.auto_awesome, color: green, size: 27),
                const SizedBox(width: 10),
                const Text('next chapter',
                    style: TextStyle(
                        fontSize: 23,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -1)),
                const Spacer(),
                if (MediaQuery.sizeOf(context).width > 1000)
                  const Text('Your master’s journey starts here',
                      style: TextStyle(color: Colors.black54)),
                const SizedBox(width: 20),
                IconButton(
                    tooltip: 'Program review desk',
                    icon: const Icon(Icons.edit_note),
                    onPressed: () => launchUrl(Uri.base.resolve('/admin/'))),
                const Chip(
                    label: Text('PILOT'),
                    side: BorderSide.none,
                    backgroundColor: cream),
              ])),
          Expanded(child: selected == null ? home() : profile(selected!)),
        ]),
      );
  Widget home() {
    final results = schools
        .where((s) =>
            '${s.name} ${s.city} ${s.country}'
                .toLowerCase()
                .contains(query.toLowerCase()) &&
            (subject == 'All fields' || s.subjects.contains(subject)))
        .toList();
    return SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Center(
            child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1200),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 30),
                      const Text('A BIG NEXT STEP. A LITTLE MORE CLARITY.',
                          style: TextStyle(
                              color: green,
                              fontSize: 12,
                              letterSpacing: 2,
                              fontWeight: FontWeight.bold)),
                      const SizedBox(height: 18),
                      const Text('Find your place.\nShape your next chapter.',
                          style: TextStyle(
                              fontSize: 49,
                              height: 1.12,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -2,
                              color: ink)),
                      const SizedBox(height: 18),
                      const Text(
                          'Explore universities, ask the questions that matter, and learn from\npeople who have already been where you’re going.',
                          style: TextStyle(
                              fontSize: 17,
                              height: 1.6,
                              color: Colors.black54)),
                      const SizedBox(height: 30),
                      TextField(
                          controller: search,
                          onChanged: (v) => setState(() => query = v),
                          decoration: InputDecoration(
                              hintText: 'Search a university, city, or country',
                              prefixIcon: const Icon(Icons.search),
                              filled: true,
                              fillColor: Colors.white,
                              border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(14),
                                  borderSide: BorderSide.none))),
                      const SizedBox(height: 18),
                      Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            'All fields',
                            'Computer Science',
                            'Business',
                            'Engineering',
                            'Design'
                          ]
                              .map((v) => ChoiceChip(
                                  label: Text(v),
                                  selected: subject == v,
                                  onSelected: (_) =>
                                      setState(() => subject = v),
                                  selectedColor: const Color(0xFFDCE9DF)))
                              .toList()),
                      const SizedBox(height: 38),
                      Row(children: [
                        const Expanded(
                            child: Text('Explore your possibilities',
                                style: TextStyle(
                                    fontSize: 24,
                                    fontWeight: FontWeight.bold))),
                        Text('${results.length} universities',
                            style: const TextStyle(color: Colors.black54))
                      ]),
                      const SizedBox(height: 8),
                      const Text(
                          'Explore the schools below. Reviewed programs are available for Edinburgh, TU Delft and UBC.',
                          style: TextStyle(color: Colors.black54)),
                      const SizedBox(height: 22),
                      LayoutBuilder(builder: (context, c) {
                        final width = c.maxWidth > 850
                            ? (c.maxWidth - 48) / 3
                            : c.maxWidth > 560
                                ? (c.maxWidth - 24) / 2
                                : c.maxWidth;
                        return Wrap(
                            spacing: 24,
                            runSpacing: 24,
                            children: results
                                .map((s) => SizedBox(
                                    width: width, child: schoolCard(s)))
                                .toList());
                      }),
                      if (results.isEmpty)
                        const Padding(
                            padding: EdgeInsets.all(36),
                            child: Text(
                                'No matches. Try another search or field of study.')),
                      const SizedBox(height: 35),
                      const Text(
                          'Built around your questions. Informed by shared experience.',
                          style: TextStyle(color: Colors.black45)),
                    ]))));
  }

  Widget schoolCard(School s) => Card(
      clipBehavior: Clip.antiAlias,
      elevation: 0,
      color: Colors.white,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: Color(0xFFE2E5DE))),
      child: InkWell(
          onTap: () => setState(() => selected = s),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(
                height: 145,
                color: s.color,
                child: Stack(children: [
                  Positioned(
                      right: -15,
                      bottom: -45,
                      child: Icon(Icons.account_balance,
                          size: 200, color: ink.withValues(alpha: .08))),
                  Center(
                      child: Text(s.initials,
                          style: TextStyle(
                              fontFamily: 'Georgia',
                              fontSize: 78,
                              color: ink.withValues(alpha: .75))))
                ])),
            Padding(
                padding: const EdgeInsets.all(22),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${s.city}, ${s.country}',
                          style: const TextStyle(
                              fontSize: 12, color: Colors.black54)),
                      const SizedBox(height: 10),
                      SizedBox(
                          height: 55,
                          child: Text(s.name,
                              style: const TextStyle(
                                  fontSize: 21,
                                  fontWeight: FontWeight.bold,
                                  height: 1.25))),
                      const SizedBox(height: 15),
                      Text(s.subjects.take(2).join(' · '),
                          style: const TextStyle(
                              fontSize: 12, color: Colors.black54)),
                      const SizedBox(height: 24),
                      const Row(children: [
                        Text('Explore university',
                            style: TextStyle(
                                color: green, fontWeight: FontWeight.bold)),
                        Spacer(),
                        Icon(Icons.arrow_forward, color: green, size: 19)
                      ])
                    ])),
          ])));
  Widget profile(School s) => LayoutBuilder(builder: (context, c) {
        final details = SingleChildScrollView(
            padding: const EdgeInsets.all(30),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              TextButton.icon(
                  onPressed: () => setState(() => selected = null),
                  icon: const Icon(Icons.arrow_back, size: 17),
                  label: const Text('All universities')),
              const SizedBox(height: 20),
              Container(
                  height: 170,
                  width: double.infinity,
                  decoration: BoxDecoration(
                      color: s.color, borderRadius: BorderRadius.circular(20)),
                  child: const Icon(Icons.account_balance_outlined,
                      size: 100, color: green)),
              const SizedBox(height: 27),
              Text('${s.city.toUpperCase()}  /  ${s.country.toUpperCase()}',
                  style: const TextStyle(
                      color: green, fontSize: 12, letterSpacing: 1.5)),
              const SizedBox(height: 12),
              Text(s.name,
                  style: const TextStyle(
                      fontSize: 34,
                      fontWeight: FontWeight.bold,
                      letterSpacing: -1)),
              const SizedBox(height: 18),
              Text(s.description,
                  style: const TextStyle(
                      fontSize: 16, height: 1.7, color: Colors.black54)),
              const SizedBox(height: 28),
              ProgramCatalogPanel(key: ValueKey(s.id), schoolId: s.id),
              const SizedBox(height: 28),
              const Text('Make an informed next step',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              const Text(
                  'Ask about study options, the application process, or student life. For personal experiences, your guide can prepare a question for an alumnus.',
                  style: TextStyle(height: 1.7, color: Colors.black54)),
              const SizedBox(height: 24),
              const ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.info_outline, color: green),
                  title: Text('Source-reviewed program pilot'),
                  subtitle: Text(
                      'School descriptions are illustrative. Program facts show their official sources and review dates; confirm full eligibility with the university.')),
            ]));
        final chat = ChatPanel(key: ValueKey(s.name), school: s);
        if (c.maxWidth < 800) {
          return ListView(
              children: [details, SizedBox(height: 600, child: chat)]);
        }
        return Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Expanded(child: details),
          SizedBox(width: c.maxWidth > 1150 ? 440 : 360, child: chat)
        ]);
      });
}

class ChatPanel extends StatefulWidget {
  final School school;
  final ProgramRepository? repository;
  const ChatPanel({super.key, required this.school, this.repository});
  @override
  State<ChatPanel> createState() => _ChatPanelState();
}

class _ChatPanelState extends State<ChatPanel> {
  final input = TextEditingController();
  final scroll = ScrollController();
  final List<({String text, bool user, SimulatedAlumniEmail? email})> messages =
      [];
  late final ProgramRepository repository;
  ProgramCatalog? catalog;
  String? selectedProgram;
  bool loading = true, failed = false;
  int emailSequence = 0;

  @override
  void initState() {
    super.initState();
    repository = widget.repository ?? ProgramRepository();
    messages.add((
      text:
          'Hi! Let’s explore ${widget.school.name}. I’ll search the selected program’s catalog first. If information is missing, this demo simulates an alumni email.',
      user: false,
      email: null
    ));
    loadCatalog();
  }

  Future<void> loadCatalog() async {
    setState(() {
      loading = true;
      failed = false;
    });
    try {
      final data = await repository.load(widget.school.id);
      if (!mounted) return;
      setState(() {
        catalog = data;
        selectedProgram =
            data.programs.isEmpty ? null : data.programs.first['id'] as String;
        loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        loading = false;
        failed = true;
      });
    }
  }

  @override
  void dispose() {
    input.dispose();
    scroll.dispose();
    if (widget.repository == null) repository.close();
    super.dispose();
  }

  void send([String? suggestion]) {
    final question = (suggestion ?? input.text).trim();
    if (question.isEmpty || loading || failed || catalog == null) return;
    final reply = lookupProgramQuestion(question, catalog!, selectedProgram);
    SimulatedAlumniEmail? email;
    if (reply.missingInformation) {
      final programs =
          catalog!.programs.where((p) => p['id'] == selectedProgram);
      final programName = programs.isEmpty
          ? 'General master’s enquiries'
          : '${programs.first['name']} (${programs.first['degree']})';
      email = SimulatedAlumniEmail.forQuestion(
          sequence: ++emailSequence,
          schoolId: widget.school.id,
          schoolName: widget.school.name,
          programName: programName,
          question: question);
    }
    setState(() {
      messages.add((text: question, user: true, email: null));
      messages.add((
        text: email == null
            ? reply.text
            : '${reply.text}\n\nI’ve simulated sending your question to a demo alumnus. You can inspect the email below.',
        user: false,
        email: email
      ));
      input.clear();
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && scroll.hasClients) {
        scroll.animateTo(scroll.position.maxScrollExtent,
            duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
      }
    });
  }

  @override
  Widget build(BuildContext context) => Container(
        decoration: const BoxDecoration(
            color: Colors.white,
            border: Border(left: BorderSide(color: Color(0xFFE2E5DE)))),
        child: Column(children: [
          const Padding(
              padding: EdgeInsets.all(20),
              child: Row(children: [
                CircleAvatar(
                    backgroundColor: Color(0xFFE1EDE5),
                    child: Icon(Icons.auto_awesome, color: green)),
                SizedBox(width: 12),
                Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                      Text('Your study guide',
                          style: TextStyle(
                              fontSize: 18, fontWeight: FontWeight.bold)),
                      Text('Catalog lookup · Alumni email simulation',
                          style:
                              TextStyle(fontSize: 11, color: Colors.black54)),
                    ])),
              ])),
          if (loading) const LinearProgressIndicator(),
          if (failed)
            Padding(
                padding: const EdgeInsets.symmetric(horizontal: 18),
                child: Column(children: [
                  const Text(
                      'The catalog could not be loaded. Retry before sending a question.',
                      style: TextStyle(fontSize: 12)),
                  TextButton(
                      onPressed: loadCatalog,
                      child: const Text('Retry catalog')),
                ])),
          if (catalog != null && !loading && !failed)
            Padding(
                padding: const EdgeInsets.fromLTRB(18, 0, 18, 14),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (catalog!.programs.isNotEmpty)
                        DropdownButtonFormField<String>(
                            value: selectedProgram,
                            isExpanded: true,
                            decoration: const InputDecoration(
                                labelText: 'Program',
                                border: OutlineInputBorder(),
                                isDense: true),
                            items: catalog!.programs
                                .map((p) => DropdownMenuItem<String>(
                                    value: p['id'] as String,
                                    child: Text('${p['name']} (${p['degree']})',
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(fontSize: 12))))
                                .toList(),
                            onChanged: (value) =>
                                setState(() => selectedProgram = value)),
                      const SizedBox(height: 8),
                      Text(
                          catalog!.isSnapshot
                              ? 'Searching saved catalog snapshot'
                              : 'Searching published program catalog',
                          style: const TextStyle(
                              fontSize: 10, color: Colors.black54)),
                      if (catalog!.programs.isEmpty)
                        const Text('No published programs for this school yet.',
                            style: TextStyle(fontSize: 11)),
                    ])),
          const Divider(height: 1),
          Expanded(
              child: ListView(
                  controller: scroll,
                  padding: const EdgeInsets.all(18),
                  children: messages
                      .map((m) => Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Align(
                                    alignment: m.user
                                        ? Alignment.centerRight
                                        : Alignment.centerLeft,
                                    child: Container(
                                        margin:
                                            const EdgeInsets.only(bottom: 14),
                                        padding: const EdgeInsets.all(16),
                                        decoration: BoxDecoration(
                                            color: m.user ? green : cream,
                                            borderRadius:
                                                BorderRadius.circular(16)),
                                        child: SelectableText(m.text,
                                            style: TextStyle(
                                                color:
                                                    m.user ? Colors.white : ink,
                                                height: 1.5,
                                                fontSize: 13)))),
                                if (m.email != null)
                                  AlumniEmailCard(email: m.email!),
                              ]))
                      .toList())),
          if (messages.length == 1 && !loading && !failed)
            Padding(
                padding: const EdgeInsets.symmetric(horizontal: 18),
                child: Wrap(
                    spacing: 6,
                    children: [
                      'Study options',
                      'Entry requirements',
                      'Student life'
                    ]
                        .map((q) => ActionChip(
                            label:
                                Text(q, style: const TextStyle(fontSize: 11)),
                            onPressed: () => send(q)))
                        .toList())),
          Padding(
              padding: const EdgeInsets.fromLTRB(18, 14, 18, 8),
              child: TextField(
                  controller: input,
                  enabled: !loading && !failed,
                  maxLength: 2000,
                  onSubmitted: (_) => send(),
                  decoration: InputDecoration(
                      hintText: 'Ask about this program…',
                      counterText: '',
                      filled: true,
                      fillColor: cream,
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide.none),
                      suffixIcon: IconButton(
                          tooltip: 'Send question',
                          onPressed: loading || failed ? null : send,
                          icon:
                              const Icon(Icons.arrow_upward, color: green))))),
          const Padding(
              padding: EdgeInsets.only(bottom: 12),
              child: Text(
                  'Demo lookup · Simulated email only · No AI model connected',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 10, color: Colors.black45))),
        ]),
      );
}
