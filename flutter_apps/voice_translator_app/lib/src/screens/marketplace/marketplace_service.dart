import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../api_client.dart';
import 'marketplace_models.dart';

class MarketPlaceService extends ChangeNotifier {
  static const String _customListingsKey = 'skayhigh_marketplace_custom_listings_v1';
  static const String _favoritesKey = 'skayhigh_marketplace_favorites_v1';
  static final MarketPlaceService instance = MarketPlaceService._internal();
  final ApiClient _api = ApiClient();
  bool _isSyncing = false;
  bool get isSyncing => _isSyncing;

  MarketPlaceService._internal() {
    _loadPersistedData();
  }

  final List<MarketListingModel> _listings = [];
  List<MarketListingModel> get listings => List.unmodifiable(_listings);

  final List<MarketCategoryModel> _categories = const [
    MarketCategoryModel(
      id: 'mobiles',
      name: 'Mobiles &\nTablets',
      icon: Icons.smartphone_rounded,
      color: Color(0xFF0284C7),
      bgColor: Color(0xFFE0F2FE),
      listingsCount: 240,
    ),
    MarketCategoryModel(
      id: 'electronics',
      name: 'Electronics &\nComputers',
      icon: Icons.laptop_mac_rounded,
      color: Color(0xFF4F46E5),
      bgColor: Color(0xFFEEF2FF),
      listingsCount: 185,
    ),
    MarketCategoryModel(
      id: 'fashion',
      name: 'Fashion &\nClothing',
      icon: Icons.checkroom_rounded,
      color: Color(0xFFD97706),
      bgColor: Color(0xFFFEF3C7),
      listingsCount: 310,
    ),
    MarketCategoryModel(
      id: 'home',
      name: 'Home &\nLiving',
      icon: Icons.chair_rounded,
      color: Color(0xFF059669),
      bgColor: Color(0xFFD1FAE5),
      listingsCount: 140,
    ),
    MarketCategoryModel(
      id: 'beauty',
      name: 'Beauty &\nHealth',
      icon: Icons.spa_rounded,
      color: Color(0xFFDB2777),
      bgColor: Color(0xFFFCE7F3),
      listingsCount: 95,
    ),
    MarketCategoryModel(
      id: 'furniture',
      name: 'Furniture',
      icon: Icons.weekend_rounded,
      color: Color(0xFFEA580C),
      bgColor: Color(0xFFFFEDD5),
      listingsCount: 88,
    ),
    MarketCategoryModel(
      id: 'vehicles',
      name: 'Vehicles',
      icon: Icons.directions_car_filled_rounded,
      color: Color(0xFFDC2626),
      bgColor: Color(0xFFFEE2E2),
      listingsCount: 112,
    ),
    MarketCategoryModel(
      id: 'sports',
      name: 'Sports &\nOutdoors',
      icon: Icons.sports_soccer_rounded,
      color: Color(0xFF7C3AED),
      bgColor: Color(0xFFEDE9FE),
      listingsCount: 75,
    ),
  ];

  List<MarketCategoryModel> get categories => _categories;

  Future<void> syncFromServer({
    String? token,
    String? category,
    String? search,
    String? type,
    String? sellerId,
  }) async {
    if (_isSyncing) return;
    _isSyncing = true;
    try {
      final rawList = await _api.fetchMarketListings(
        token: token,
        category: category,
        search: search,
        type: type,
        sellerId: sellerId,
      );
      final serverModels = rawList.map(MarketListingModel.fromJson).toList();
      final serverIds = serverModels.map((m) => m.id).toSet();
      final localCustom = _listings.where((l) => l.id.startsWith('market-item-') && !serverIds.contains(l.id));
      _listings
        ..clear()
        ..addAll(localCustom)
        ..addAll(serverModels);
      notifyListeners();
    } catch (e) {
      debugPrint('MarketPlaceService syncFromServer error: $e');
    } finally {
      _isSyncing = false;
    }
  }

  Future<bool> updateListingRemote(
    String id, {
    String? token,
    String? title,
    double? price,
    String? category,
    String? condition,
    String? location,
    String? description,
    List<String>? images,
  }) async {
    if (token != null && token.isNotEmpty && !token.startsWith('demo-') && !id.startsWith('market-item-')) {
      final updated = await _api.updateMarketListing(
        token,
        id,
        title: title,
        price: price,
        category: category,
        condition: condition,
        location: location,
        description: description,
        images: images,
      );
      if (updated != null) {
        final model = MarketListingModel.fromJson(updated);
        final idx = _listings.indexWhere((l) => l.id == id);
        if (idx != -1) {
          _listings[idx] = model;
        } else {
          _listings.insert(0, model);
        }
        notifyListeners();
        return true;
      }
      return false;
    }
    final idx = _listings.indexWhere((l) => l.id == id);
    if (idx != -1) {
      final old = _listings[idx];
      _listings[idx] = MarketListingModel(
        id: old.id,
        title: title ?? old.title,
        price: price ?? old.price,
        currency: old.currency,
        category: category ?? old.category,
        type: old.type,
        condition: condition ?? old.condition,
        location: location ?? old.location,
        description: description ?? old.description,
        images: images ?? old.images,
        sellerId: old.sellerId,
        sellerName: old.sellerName,
        sellerAvatar: old.sellerAvatar,
        specs: old.specs,
        viewsCount: old.viewsCount,
        likesCount: old.likesCount,
        isFeatured: old.isFeatured,
        isDealProtected: old.isDealProtected,
        escrowTerms: old.escrowTerms,
        createdAt: old.createdAt,
        isFavorite: old.isFavorite,
      );
      notifyListeners();
      return true;
    }
    return false;
  }

  Future<bool> deleteListingRemote(String id, {String? token}) async {
    if (token != null && token.isNotEmpty && !token.startsWith('demo-') && !id.startsWith('market-item-')) {
      final ok = await _api.deleteMarketListing(token, id);
      if (ok) {
        _listings.removeWhere((l) => l.id == id);
        notifyListeners();
      }
      return ok;
    }
    _listings.removeWhere((l) => l.id == id);
    notifyListeners();
    await _saveCustomListings();
    return true;
  }

  Future<bool> createListingRemote(MarketListingModel listing, {String? token}) async {
    if (token != null && token.isNotEmpty && !token.startsWith('demo-')) {
      final created = await _api.createMarketListing(
        token,
        title: listing.title,
        price: listing.price,
        category: listing.category,
        type: listing.type,
        condition: listing.condition,
        location: listing.location,
        description: listing.description,
        images: listing.images,
        specs: listing.specs,
      );
      if (created != null) {
        final model = MarketListingModel.fromJson(created);
        _listings.insert(0, model);
        notifyListeners();
        return true;
      }
      return false;
    }
    addListing(listing);
    return true;
  }

  void addListing(MarketListingModel listing) {
    _listings.insert(0, listing);
    notifyListeners();
    _saveCustomListings();
  }

  Future<void> toggleFavorite(String id, {String? token}) async {
    final idx = _listings.indexWhere((l) => l.id == id);
    if (idx != -1) {
      _listings[idx].isFavorite = !_listings[idx].isFavorite;
      notifyListeners();
      _saveFavorites();
      if (token != null && token.isNotEmpty && !token.startsWith('demo-') && !id.startsWith('item-')) {
        await _api.toggleMarketListingFavorite(token, id);
      }
    }
  }

  List<MarketListingModel> getMyListings(String sellerId) {
    return _listings.where((l) => l.sellerId == sellerId || l.sellerId == 'me').toList();
  }

  List<MarketListingModel> filterByCategory(String categoryName) {
    return _listings.where((l) => l.category.toLowerCase().contains(categoryName.toLowerCase())).toList();
  }

  Future<void> _loadPersistedData() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final customRaw = prefs.getString(_customListingsKey);
      if (customRaw != null && customRaw.isNotEmpty) {
        final decoded = jsonDecode(customRaw);
        if (decoded is List) {
          final existingIds = _listings.map((e) => e.id).toSet();
          for (final item in decoded.reversed) {
            if (item is Map) {
              final model = MarketListingModel.fromJson(Map<String, dynamic>.from(item));
              if (!existingIds.contains(model.id)) {
                _listings.insert(0, model);
                existingIds.add(model.id);
              }
            }
          }
        }
      }
      final favIds = prefs.getStringList(_favoritesKey)?.toSet() ?? <String>{};
      if (favIds.isNotEmpty) {
        for (final item in _listings) {
          if (favIds.contains(item.id)) {
            item.isFavorite = true;
          }
        }
      }
      notifyListeners();
    } catch (_) {}
  }

  Future<void> _saveCustomListings() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final customOnly = _listings
          .where((l) => l.id.startsWith('market-item-'))
          .map((l) => l.toJson())
          .toList();
      await prefs.setString(_customListingsKey, jsonEncode(customOnly));
    } catch (_) {}
  }

  Future<void> _saveFavorites() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final favIds = _listings.where((l) => l.isFavorite).map((l) => l.id).toList();
      await prefs.setStringList(_favoritesKey, favIds);
    } catch (_) {}
  }
}
