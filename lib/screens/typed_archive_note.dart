import 'package:material_ui/material_ui.dart';

class TypedArchiveNote extends ChangeNotifier {
  TypedArchiveNote() {
    controller.addListener(notifyListeners);
  }

  final controller = TextEditingController();
  final focus = FocusNode();
  var _start = '';
  var _isEditing = false;

  bool get isEditing => _isEditing;

  bool get hasChanges => _isEditing && controller.text != _start;

  void start(String note) {
    _start = note;
    _isEditing = true;
    controller.value = TextEditingValue(
      text: note,
      selection: TextSelection.collapsed(offset: note.length),
    );
    notifyListeners();
    focus.requestFocus();
  }

  void stop() {
    _isEditing = false;
    notifyListeners();
  }

  @override
  void dispose() {
    controller.dispose();
    focus.dispose();
    super.dispose();
  }
}
