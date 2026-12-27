import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../domain/group_record.dart';
import '../domain/group.dart';
import '../l10n/app_localizations.dart';
import 'amount_format.dart';
import 'amount_tile.dart';
import 'record_title.dart';
import 'shown_name.dart';

class RecordTile extends StatelessWidget {
  const RecordTile({
    super.key,
    required this.record,
    required this.group,
    required this.amounts,
    required this.isOpen,
    required this.onTap,
    required this.indexInDay,
    required this.countInDay,
    required this.onMove,
    required this.canStartDrag,
  });

  final GroupRecord record;
  final Group group;
  final AmountFormat amounts;
  final bool isOpen;
  final VoidCallback onTap;

  final int indexInDay;
  final int countInDay;
  final ValueChanged<int>? onMove;
  final ValueGetter<bool> canStartDrag;

  String _payers(Expense expense, AppLocalizations texts) {
    final payerIds = [
      for (final contribution in expense.contributions) contribution.payerId,
    ];
    final names = shownNames(
      payerIds,
      group: group,
      texts: texts,
      textForYou: texts.youAmongPayers,
    );
    if (payerIds.length > 1) return texts.severalPaid(names);
    return payerIds.single == group.youId
        ? texts.youPaid
        : texts.onePaid(names);
  }

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final (titleLines, detail) = switch (record) {
      final Expense expense => (2, _payers(expense, texts)),
      Repayment() => (6, texts.repayment),
    };
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.arrowUp, alt: true): () {
          if (indexInDay > 0) onMove?.call(indexInDay - 1);
        },
        const SingleActivator(LogicalKeyboardKey.arrowDown, alt: true): () {
          if (indexInDay < countInDay - 1) onMove?.call(indexInDay + 1);
        },
      },
      child: AmountTile(
        title: Text(
          recordTitle(record, group: group, texts: texts),
          maxLines: titleLines,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(detail, maxLines: 2, overflow: TextOverflow.ellipsis),
            if (record.note.isNotEmpty) Text(record.note),
          ],
        ),
        amount: amounts.format(record.recordedAmount),
        handle: countInDay > 1 && onMove != null
            ? _DragHandle(indexInDay: indexInDay, canStartDrag: canStartDrag)
            : null,
        isSelected: isOpen,
        onTap: onTap,
      ),
    );
  }
}

class _DragHandle extends StatelessWidget {
  const _DragHandle({required this.indexInDay, required this.canStartDrag});

  final int indexInDay;
  final ValueGetter<bool> canStartDrag;

  void _startDrag(BuildContext context, PointerDownEvent event) {
    if (!canStartDrag()) return;
    SliverReorderableList.of(context).startItemDragReorder(
      index: indexInDay,
      event: event,
      recognizer: ImmediateMultiDragGestureRecognizer()
        ..gestureSettings = MediaQuery.maybeGestureSettingsOf(context),
    );
  }

  @override
  Widget build(BuildContext context) {
    final key = switch (Theme.of(context).platform) {
      TargetPlatform.macOS || TargetPlatform.iOS => 'Option',
      _ => 'Alt',
    };
    return Tooltip(
      message: AppLocalizations.of(context).changeOrder(key),
      excludeFromSemantics: true,
      // By default a long press shows it, and then the drag never starts.
      triggerMode: TooltipTriggerMode.manual,
      child: MouseRegion(
        cursor: SystemMouseCursors.grab,
        child: Listener(
          onPointerDown: (event) => _startDrag(context, event),
          child: SizedBox(
            width: 40,
            height: 48,
            child: Icon(
              Icons.drag_indicator,
              size: 20,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ),
    );
  }
}
