import 'package:material_ui/material_ui.dart';

double widthOfText(String text, BuildContext context) {
  final painter = TextPainter(
    text: TextSpan(text: text, style: Theme.of(context).textTheme.bodyLarge),
    maxLines: 1,
    textDirection: Directionality.of(context),
    textScaler: MediaQuery.textScalerOf(context),
  )..layout();
  final width = painter.width;
  painter.dispose();
  return width;
}
