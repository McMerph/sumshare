import 'dart:math';

import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

/// Flutter fails if a record is dropped after its own day has left the screen.
class DayDragController extends ScrollController {
  RenderSliver? draggedDay;

  @override
  ScrollPosition createScrollPosition(
    ScrollPhysics physics,
    ScrollContext context,
    ScrollPosition? oldPosition,
  ) => _DayDragPosition(
    controller: this,
    physics: physics,
    context: context,
    oldPosition: oldPosition,
  );
}

class _DayDragPosition extends ScrollPositionWithSingleContext {
  _DayDragPosition({
    required this.controller,
    required super.physics,
    required super.context,
    super.oldPosition,
  });

  static const _roomForHeading = 40.0;

  final DayDragController controller;

  @override
  double applyBoundaryConditions(double value) {
    final day = controller.draggedDay;
    if (day == null) return super.applyBoundaryConditions(value);
    final start = day.constraints.precedingScrollExtent;
    final end = start + day.geometry!.scrollExtent;
    final lowest = min(pixels, max(minScrollExtent, start - _roomForHeading));
    final highest = max(pixels, end - viewportDimension);
    return value - value.clamp(lowest, highest);
  }

  @override
  void pointerScroll(double delta) {
    if (controller.draggedDay == null) super.pointerScroll(delta);
  }
}

class DraggedTile extends StatefulWidget {
  const DraggedTile({
    super.key,
    required this.controller,
    required this.dayContext,
    required this.child,
  });

  final DayDragController controller;
  final BuildContext dayContext;
  final Widget child;

  @override
  State<DraggedTile> createState() => _DraggedTileState();
}

class _DraggedTileState extends State<DraggedTile> {
  late final _day = widget.dayContext.findRenderObject()! as RenderSliver;

  @override
  void initState() {
    super.initState();
    widget.controller.draggedDay = _day;
  }

  @override
  void dispose() {
    widget.controller.draggedDay = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MouseRegion(
    cursor: SystemMouseCursors.grabbing,
    child: _KeptInDay(
      day: _day,
      child: Material(
        elevation: 6,
        color: Theme.of(context).colorScheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(12),
        child: widget.child,
      ),
    ),
  );
}

class _KeptInDay extends SingleChildRenderObjectWidget {
  const _KeptInDay({required this.day, required super.child});

  final RenderSliver day;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderKeptInDay(day);
}

class _RenderKeptInDay extends RenderProxyBox {
  _RenderKeptInDay(this.day);

  final RenderSliver day;

  double get _distanceToDay {
    final visibleStart = MatrixUtils.transformPoint(
      day.getTransformTo(null),
      Offset.zero,
    ).dy;
    final start = visibleStart - day.constraints.scrollOffset;
    final end = start + day.geometry!.scrollExtent;
    final top = localToGlobal(Offset.zero).dy;
    return top.clamp(start, max(start, end - size.height)) - top;
  }

  @override
  void paint(PaintingContext context, Offset offset) =>
      super.paint(context, offset.translate(0, _distanceToDay));

  @override
  void applyPaintTransform(RenderBox child, Matrix4 transform) =>
      transform.translateByDouble(0, _distanceToDay, 0, 1);
}
