import 'package:material_ui/material_ui.dart';

class TypedParticipant {
  TypedParticipant({this.savedId, String name = ''})
    : controller = TextEditingController(text: name);

  final int? savedId;
  final TextEditingController controller;
  final focus = FocusNode();

  String get name => controller.text.trim();

  bool get isEmptyNewRow => savedId == null && name.isEmpty;

  void dispose() {
    controller.dispose();
    focus.dispose();
  }
}
