import 'package:flutter/widgets.dart';

class AmountField {
  final controller = TextEditingController();
  final focus = FocusNode();

  String get text => controller.text;

  void dispose() {
    controller.dispose();
    focus.dispose();
  }
}
