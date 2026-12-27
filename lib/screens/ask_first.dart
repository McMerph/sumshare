import 'package:material_ui/material_ui.dart';

Future<bool> askFirst(
  BuildContext context, {
  required String question,
  String? explanation,
  List<Widget> details = const [],
  required String no,
  required String yes,
}) async {
  final answer = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      scrollable: true,
      title: Text(question),
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [if (explanation != null) Text(explanation), ...details],
      ),
      actions: [
        TextButton(
          autofocus: true,
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(no),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(yes, maxLines: 3, overflow: TextOverflow.ellipsis),
        ),
      ],
    ),
  );
  return answer ?? false;
}
