import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/database_service.dart';

class FavoritesProvider with ChangeNotifier {
  List<String> _favoriteIds = [];
  final DatabaseService _dbService = DatabaseService();

  List<String> get favoriteIds => _favoriteIds;

  FavoritesProvider() {
    _loadFavorites();
    _listenToSyncedFavorites();
  }

  Future<void> _loadFavorites() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _favoriteIds = prefs.getStringList('favorite_coffees') ?? [];
      notifyListeners();
    } catch (e) {
      debugPrint("Error loading favorites: $e");
    }
  }

  void _listenToSyncedFavorites() {
    _dbService.getFavoriteIds().listen((ids) {
      if (ids.isNotEmpty) {
        _favoriteIds = ids;
        notifyListeners();
      }
    });
  }

  bool isFavorite(String coffeeId) {
    return _favoriteIds.contains(coffeeId);
  }

  Future<void> toggleFavorite(String coffeeId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      bool isNowFav;
      if (_favoriteIds.contains(coffeeId)) {
        _favoriteIds.remove(coffeeId);
        isNowFav = false;
      } else {
        _favoriteIds.add(coffeeId);
        isNowFav = true;
      }
      notifyListeners();
      
      // Save locally
      await prefs.setStringList('favorite_coffees', _favoriteIds);
      
      // Sync with Cloud
      await _dbService.toggleFavoriteSync(coffeeId, isNowFav);
    } catch (e) {
      debugPrint("Error toggling favorite: $e");
    }
  }
}
