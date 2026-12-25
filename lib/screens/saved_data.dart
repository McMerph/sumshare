import 'package:flutter/foundation.dart';

import '../domain/group.dart';
import '../storage/storage.dart';

enum LoadingState { loading, loaded, failed, updateNeeded }

class SavedData extends ChangeNotifier {
  SavedData(this._openStorage);

  final Future<Storage> Function() _openStorage;
  Storage? _storage;

  LoadingState state = LoadingState.loading;

  List<Group> groups = const [];
  String? language;

  int get nextGroupId => groups.isEmpty ? 1 : groups.first.id + 1;

  Group groupWithId(int id) => groups.firstWhere((group) => group.id == id);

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

  Future<void> saveGroup(Group group) async {
    await _storage!.saveGroup(group);
    final isNew = groups.every((saved) => saved.id != group.id);
    groups = List.unmodifiable([
      if (isNew) group,
      for (final saved in groups) saved.id == group.id ? group : saved,
    ]);
    notifyListeners();
  }

  Future<void> chooseLanguage(String? language) async {
    await _storage!.saveLanguage(language);
    this.language = language;
    notifyListeners();
  }
}
