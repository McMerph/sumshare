import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// A list that takes the focus itself, so the keyboard can scroll it even when
/// nothing in it can be selected.
class KeyboardList extends StatefulWidget {
  const KeyboardList({
    super.key,
    this.autofocus = false,
    required this.padding,
    required this.children,
  });

  final bool autofocus;
  final EdgeInsets padding;
  final List<Widget> children;

  @override
  State<KeyboardList> createState() => _KeyboardListState();
}

class _KeyboardListState extends State<KeyboardList> {
  static const _lineHeight = 60.0;

  final _controller = ScrollController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _scroll(ScrollIntent intent) {
    final position = _controller.position;
    final distance = switch (intent.type) {
      ScrollIncrementType.line => _lineHeight,
      ScrollIncrementType.page => position.viewportDimension * .8,
    };
    final target = switch (intent.direction) {
      AxisDirection.down => position.pixels + distance,
      AxisDirection.up => position.pixels - distance,
      AxisDirection.left || AxisDirection.right => position.pixels,
    };
    position.moveTo(
      target,
      duration: const Duration(milliseconds: 100),
      curve: Curves.easeInOut,
    );
  }

  @override
  Widget build(BuildContext context) => Shortcuts(
    shortcuts: const {
      SingleActivator(LogicalKeyboardKey.arrowDown): ScrollIntent(
        direction: AxisDirection.down,
      ),
      SingleActivator(LogicalKeyboardKey.arrowUp): ScrollIntent(
        direction: AxisDirection.up,
      ),
    },
    child: Actions(
      actions: {ScrollIntent: CallbackAction<ScrollIntent>(onInvoke: _scroll)},
      child: Focus(
        autofocus: widget.autofocus,
        includeSemantics: false,
        // A ListView would hide what is off the screen from the Tab key.
        child: SingleChildScrollView(
          controller: _controller,
          padding: widget.padding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: widget.children,
          ),
        ),
      ),
    ),
  );
}
