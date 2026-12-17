import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

Future<void> configureDatabasePlatform() async {
  if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  }
}

Future<String> databasePathForPlatform(String name) async {
  if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
    return p.join(await getDatabasesPath(), name);
  }
  return p.join(await getDatabasesPath(), name);
}
