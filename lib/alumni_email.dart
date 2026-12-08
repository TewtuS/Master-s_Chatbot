import 'package:flutter/material.dart';

/// A local-only simulation: no SMTP, API, mailto link or persistent outbox.
class SimulatedAlumniEmail {
  final String id, school, program, recipient, subject, body;
  final DateTime simulatedAt;
  SimulatedAlumniEmail._(
      {required this.id,
      required this.school,
      required this.program,
      required this.recipient,
      required this.subject,
      required this.body,
      required this.simulatedAt});

  factory SimulatedAlumniEmail.forQuestion(
      {required int sequence,
      required String schoolId,
      required String schoolName,
      required String programName,
      required String question,
      DateTime? at}) {
    return SimulatedAlumniEmail._(
      id: 'SIM-${sequence.toString().padLeft(3, '0')}',
      school: schoolName,
      program: programName,
      // .invalid is deliberately non-deliverable. These are not real alumni.
      recipient: '$schoolId.alumni@demo.invalid',
      subject: 'Student advice request · $programName',
      body: 'Hello demo alumnus,\n\n'
          'A prospective student has a question about $programName at $schoolName. '
          'The program catalog did not provide a confirmed answer.\n\n'
          'Student question:\n$question\n\n'
          'Could you share your personal experience or suggest where to find more information? '
          'Official admissions requirements should be confirmed with the university.\n\n'
          'Thank you,\nNext Chapter study guide\n\n'
          '[SIMULATION ONLY — no email has been sent.]',
      simulatedAt: (at ?? DateTime.now()).toUtc(),
    );
  }
}

class AlumniEmailCard extends StatelessWidget {
  final SimulatedAlumniEmail email;
  const AlumniEmailCard({super.key, required this.email});
  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
            color: const Color(0xFFEDF4EE),
            border: Border.all(color: const Color(0xFFCCDDCF)),
            borderRadius: BorderRadius.circular(14)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Row(children: [
            Icon(Icons.mark_email_read_outlined,
                size: 20, color: Color(0xFF246B54)),
            SizedBox(width: 8),
            Expanded(
                child: Text('Simulated sent',
                    style: TextStyle(
                        fontWeight: FontWeight.bold, color: Color(0xFF246B54))))
          ]),
          const SizedBox(height: 10),
          Text('To: ${email.recipient}', style: const TextStyle(fontSize: 12)),
          const SizedBox(height: 6),
          Text(email.program,
              style:
                  const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          Text('${email.id} · ${email.simulatedAt.toIso8601String()}',
              style: const TextStyle(fontSize: 10, color: Colors.black54)),
          const SizedBox(height: 10),
          const Text('Demo recipient · no real email sent',
              style: TextStyle(fontSize: 11)),
          TextButton(
              onPressed: () => showDialog<void>(
                  context: context,
                  builder: (context) => AlertDialog(
                        title: const Text('Simulated alumni email'),
                        content: SizedBox(
                            width: 520,
                            child: SingleChildScrollView(
                                child: SelectableText(
                                    'To: ${email.recipient}\nSchool: ${email.school}\n'
                                    'Program: ${email.program}\nSubject: ${email.subject}\n\n${email.body}',
                                    style: const TextStyle(
                                        fontSize: 14, height: 1.5)))),
                        actions: [
                          TextButton(
                              onPressed: () => Navigator.pop(context),
                              child: const Text('Close'))
                        ],
                      )),
              child: const Text('View simulated email')),
        ]),
      );
}
