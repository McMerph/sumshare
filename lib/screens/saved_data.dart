import 'package:collection/collection.dart';
import 'package:flutter/foundation.dart';

import '../domain/group.dart';
import '../storage/storage.dart';

enum LoadingState { loading, loaded, failed, updateNeeded }

class SavedData extends ChangeNotifier {
  SavedData(this._openStorage);

  final Future<Storage> Function() _openStorage;
  Storage? _storage;
  Future<void> _lastSave = Future.value();

  LoadingState state = LoadingState.loading;

  List<Group> groups = const [];
  String? language;

  int get nextGroupId => groups.isEmpty ? 1 : groups.first.id + 1;

  Group groupWithId(int id) => groupOrNullWithId(id)!;

  Group? groupOrNullWithId(int id) =>
      groups.firstWhereOrNull((group) => group.id == id);

  String? get lastYouName => groups
      .map((group) => group.you?.name)
      .firstWhere((name) => name != null, orElse: () => null);

  Future<void> load() async {
    state = LoadingState.loading;
    notifyListeners();
    try {
      final storage = _storage ??= await _openStorage();
      language = await storage.loadLanguage();
      groups = await storage.loadGroups();
      state = LoadingState.loaded;
    } on SavedByNewerVersionException {
      state = LoadingState.updateNeeded;
    } on Exception {
      state = LoadingState.failed;
    }
    notifyListeners();
  }

  Future<void> saveGroup(Group group) => saveGroups([group]);

  Future<void> saveGroups(List<Group> groups) => _afterOtherSaves(() async {
    await _storage!.saveGroups(groups);
    _show(groups);
  });

  Future<void> deleteGroup(int groupId) => _afterOtherSaves(() async {
    await _storage!.deleteGroup(groupId);
    groups = List.unmodifiable(groups.where((group) => group.id != groupId));
    notifyListeners();
  });

  Future<void> moveRecord(int groupId, int recordId, {required int toIndex}) =>
      _afterOtherSaves(() async {
        final before = groupOrNullWithId(groupId);
        if (before == null) return;
        final moved = before.moveRecord(recordId, toIndex: toIndex);
        _show([moved]);
        try {
          await _storage!.saveGroup(moved);
        } on Exception {
          _show([before]);
          rethrow;
        }
      });

  Future<void> _afterOtherSaves(Future<void> Function() save) {
    final saving = _lastSave.then((_) => save());
    _lastSave = saving.then((_) {}, onError: (_) {});
    return saving;
  }

  void _show(List<Group> changed) {
    final changedById = {for (final group in changed) group.id: group};
    groups = List.unmodifiable([
      for (final group in changed)
        if (groupOrNullWithId(group.id) == null) group,
      for (final saved in groups) changedById[saved.id] ?? saved,
    ]);
    notifyListeners();
  }

  Future<void> chooseLanguage(String? language) async {
    await _storage!.saveLanguage(language);
    this.language = language;
    notifyListeners();
  }
}
