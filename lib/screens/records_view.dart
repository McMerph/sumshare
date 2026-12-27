import 'package:collection/collection.dart';
import 'package:material_ui/material_ui.dart';

import '../domain/group.dart';
import '../domain/group_record.dart';
import '../l10n/app_localizations.dart';
import 'amount_format.dart';
import 'day_drag.dart';
import 'record_tile.dart';
import 'shown_date.dart';

class RecordsView extends StatefulWidget {
  const RecordsView({
    super.key,
    required this.group,
    this.openRecordId,
    required this.onOpen,
    required this.onMove,
  });

  final Group group;
  final int? openRecordId;
  final ValueChanged<GroupRecord> onOpen;
  final void Function(int recordId, int toIndex)? onMove;

  @override
  State<RecordsView> createState() => _RecordsViewState();
}

class _RecordsViewState extends State<RecordsView> {
  final _controller = DayDragController();
  // Global keys keep the focus on a tile while it moves in the list.
  final _tileKeyByRecordId = <int, GlobalKey>{};
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    // The app can stay open past midnight, when "Today" becomes "Yesterday".
    _lifecycle = AppLifecycleListener(onResume: () => setState(() {}));
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _moveWithKeyboard(int recordId, int toIndex) {
    widget.onMove!(recordId, toIndex);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final tile = _tileKeyByRecordId[recordId]!.currentContext;
      if (tile == null) return;
      for (final alignmentPolicy in [
        ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
        ScrollPositionAlignmentPolicy.keepVisibleAtStart,
      ]) {
        Scrollable.ensureVisible(tile, alignmentPolicy: alignmentPolicy);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final group = widget.group;
    final amounts = AmountFormat(group.currency);
    final secondaryColor = Theme.of(context).colorScheme.onSurfaceVariant;
    final recordsByDate = group.recordsNewestFirst.groupListsBy(
      (record) => record.date,
    );
    if (recordsByDate.isEmpty) {
      return SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Text(
          texts.noExpenses,
          style: TextStyle(color: secondaryColor, fontSize: 16),
        ),
      );
    }
    // Without its own group, Tab would jump to records that are scrolled out of
    // view.
    return FocusTraversalGroup(
      child: CustomScrollView(
        controller: _controller,
        slivers: [
          for (final MapEntry(key: date, value: records)
              in recordsByDate.entries) ...[
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 2),
              sliver: SliverToBoxAdapter(
                child: Semantics(
                  header: true,
                  child: Text(
                    shownDate(date, texts),
                    style: TextStyle(color: secondaryColor),
                  ),
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              sliver: Builder(
                key: ValueKey(date),
                builder: (dayContext) => SliverReorderableList(
                  itemCount: records.length,
                  itemBuilder: (context, index) {
                    final record = records[index];
                    return RecordTile(
                      key: _tileKeyByRecordId.putIfAbsent(
                        record.id,
                        GlobalKey.new,
                      ),
                      record: record,
                      group: group,
                      amounts: amounts,
                      isOpen: record.id == widget.openRecordId,
                      onTap: () => widget.onOpen(record),
                      indexInDay: index,
                      countInDay: records.length,
                      onMove: widget.onMove == null
                          ? null
                          : (toIndex) => _moveWithKeyboard(record.id, toIndex),
                      canStartDrag: () => _controller.draggedDay == null,
                    );
                  },
                  onReorderItem: (index, toIndex) =>
                      widget.onMove!(records[index].id, toIndex),
                  proxyDecorator: (child, _, _) => DraggedTile(
                    controller: _controller,
                    dayContext: dayContext,
                    child: child,
                  ),
                ),
              ),
            ),
          ],
          const SliverPadding(padding: EdgeInsets.only(bottom: 16)),
        ],
      ),
    );
  }
}
