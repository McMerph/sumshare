import 'package:material_ui/material_ui.dart';

class ProblemText extends StatelessWidget {
  const ProblemText(this.problem, {super.key});

  final String problem;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Text(
      problem,
      style: TextStyle(color: Theme.of(context).colorScheme.error),
    ),
  );
}
