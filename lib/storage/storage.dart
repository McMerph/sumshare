import '../domain/group.dart';

class SavedByNewerVersionException implements Exception {
  const SavedByNewerVersionException();
}

abstract interface class Storage {
  /// The newest group comes first.
  Future<List<Group>> loadGroups();

  Future<void> saveGroup(Group group);

  /// Saves all of them or none.
  Future<void> saveGroups(List<Group> groups);

  Future<void> deleteGroup(int groupId);

  Future<String?> loadLanguage();

  Future<void> saveLanguage(String? language);
}
