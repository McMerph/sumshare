import 'package:material_ui/material_ui.dart';

Future<bool> askFirst(
  BuildContext context, {
  required String question,
  required String explanation,
  required String no,
  required String yes,
}) async {
  final answer = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      scrollable: true,
      title: Text(question),
      content: Text(explanation),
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
