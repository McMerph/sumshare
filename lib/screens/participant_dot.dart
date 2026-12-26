import 'package:material_ui/material_ui.dart';

import 'theme.dart';

class ParticipantDot extends StatelessWidget {
  const ParticipantDot({
    super.key,
    required this.name,
    required this.position,
    this.isColored = true,
  });

  final String name;

  final int position;

  final bool isColored;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return ExcludeSemantics(
      child: CircleAvatar(
        radius: 16,
        backgroundColor: isColored
            ? participantColor(position)
            : colors.outlineVariant,
        foregroundColor: isColored
            ? inkOnParticipantColor
            : colors.onSurfaceVariant,
        child: Text(
          initialOf(name),
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }
}

String initialOf(String name) =>
    (name.characters.firstOrNull ?? '?').toUpperCase();
