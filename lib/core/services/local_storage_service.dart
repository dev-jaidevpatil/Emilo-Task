import 'package:hive_flutter/hive_flutter.dart';

import '../constants/hive_box_constants.dart';

class LocalStorageService {
  static Future<void> init() async {
    await Future.wait([
      Hive.openBox(HiveBoxConstants.usersBox),
      Hive.openBox(HiveBoxConstants.productsBox),
      Hive.openBox(HiveBoxConstants.sessionBox),
    ]);
  }

  static Box get usersBox => Hive.box(HiveBoxConstants.usersBox);
  static Box get productsBox => Hive.box(HiveBoxConstants.productsBox);
  static Box get sessionBox => Hive.box(HiveBoxConstants.sessionBox);

  static Future<void> save(String boxName, String key, dynamic value) async {
    await Hive.box(boxName).put(key, value);
  }

  static dynamic read(String boxName, String key) {
    return Hive.box(boxName).get(key);
  }

  static Future<void> delete(String boxName, String key) async {
    await Hive.box(boxName).delete(key);
  }

  static Future<void> clear(String boxName) async {
    await Hive.box(boxName).clear();
  }
}
