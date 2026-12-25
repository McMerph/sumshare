import 'package:material_ui/material_ui.dart';

class AmountText extends StatelessWidget {
  const AmountText(this.amount, {super.key, required this.maxWidth});

  final String amount;
  final double maxWidth;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: BoxConstraints(maxWidth: maxWidth),
    child: FittedBox(
      fit: BoxFit.scaleDown,
      child: Text(
        amount,
        style: const TextStyle(
          fontWeight: FontWeight.w600,
          fontFeatures: [FontFeature.tabularFigures()],
        ),
      ),
    ),
  );
}
