import 'package:material_ui/material_ui.dart';

import 'theme.dart';

class ParticipantDot extends StatelessWidget {
  const ParticipantDot({super.key, required this.name, required this.position});

  final String name;

  final int position;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: CircleAvatar(
      radius: 16,
      backgroundColor: participantColor(position),
      foregroundColor: inkOnParticipantColor,
      child: Text(
        (name.characters.firstOrNull ?? '?').toUpperCase(),
        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
      ),
    ),
  );
}
