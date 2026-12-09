
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../models/item_model.dart';

class FavoritesCacheService {
  static const String _cacheKey = 'cached_favorites';

  Future<void> saveFavorites(List<ItemModel> favorites) async {
    final preferences = await SharedPreferences.getInstance();

    final data = favorites
        .map((item) => item.toJson())
        .toList();

    await preferences.setString(
      _cacheKey,
      jsonEncode(data),
    );
  }

  Future<List<ItemModel>?> getCachedFavorites() async {
    final preferences = await SharedPreferences.getInstance();

    final cachedData = preferences.getString(_cacheKey);

    if (cachedData == null) {
      return null;
    }

    try {
      final List<dynamic> decodedData = jsonDecode(cachedData);

      return decodedData
          .map(
            (item) => ItemModel.fromJson(
              Map<String, dynamic>.from(item as Map),
            ),
          )
          .toList();
    } catch (_) {
      await clearFavorites();
      return null;
    }
  }

  Future<void> removeFavorite(int id) async {
    final favorites = await getCachedFavorites();

    if (favorites == null) return;

    final updatedFavorites = favorites
        .where((item) => item.id != id)
        .toList();

    await saveFavorites(updatedFavorites);
  }

  Future<void> clearFavorites() async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.remove(_cacheKey);
  }
}
