import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';

import 'screens/sum_share_app.dart';
import 'storage/sqlite_storage.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const SumShareApp(openStorage: _openStorage));
}

Future<SqliteStorage> _openStorage() async {
  final folder = await getApplicationSupportDirectory();
  return SqliteStorage.open(path.join(folder.path, 'sumshare.db'));
}
