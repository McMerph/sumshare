import 'package:material_ui/material_ui.dart';

class ChoiceTile extends StatelessWidget {
  const ChoiceTile({
    super.key,
    required this.name,
    this.detail,
    this.symbol,
    required this.isChosen,
    required this.onTap,
  });

  final String name;
  final String? detail;
  final String? symbol;
  final bool isChosen;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ListTile(
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    contentPadding: const EdgeInsets.symmetric(horizontal: 8),
    selected: isChosen,
    title: Text(name),
    subtitle: detail == null ? null : Text(detail!),
    trailing: Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 8,
      children: [
        if (symbol case final symbol?) Text(symbol),
        if (isChosen) const Icon(Icons.check, size: 20),
      ],
    ),
    onTap: onTap,
  );
}
