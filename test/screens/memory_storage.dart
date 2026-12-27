import 'package:sumshare/domain/group.dart';
import 'package:sumshare/storage/storage.dart';

class MemoryStorage implements Storage {
  List<Group> groups = const [];
  String? language;
  bool isBroken = false;
  bool isFromNewerVersion = false;

  Future<void>? loadDelay;
  Future<void>? saveDelay;

  @override
  Future<List<Group>> loadGroups() async {
    await loadDelay;
    if (isFromNewerVersion) throw const SavedByNewerVersionException();
    if (isBroken) throw Exception('storage is broken');
    return groups;
  }

  @override
  Future<void> saveGroup(Group group) async {
    await saveDelay;
    if (isBroken) throw Exception('storage is broken');
    groups = [group, ...groups.where((saved) => saved.id != group.id)]
      ..sort((first, second) => second.id - first.id);
  }

  @override
  Future<void> deleteGroup(int groupId) async {
    await saveDelay;
    if (isBroken) throw Exception('storage is broken');
    groups = groups.where((saved) => saved.id != groupId).toList();
  }

  @override
  Future<String?> loadLanguage() async => language;

  @override
  Future<void> saveLanguage(String? language) async {
    if (isBroken) throw Exception('storage is broken');
    this.language = language;
  }
}
