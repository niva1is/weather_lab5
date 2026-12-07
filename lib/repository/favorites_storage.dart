import 'package:shared_preferences/shared_preferences.dart';

class FavoritesStorage {
  static const storageKey = 'favorite_cities';

  Future<List<String>> load() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getStringList(storageKey) ?? <String>[];
  }

  Future<void> save(List<String> cities) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(storageKey, cities);
  }
}
