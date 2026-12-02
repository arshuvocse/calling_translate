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
    _initializeData();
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

  void _initializeData() {
    _listings.addAll([
      MarketListingModel(
        id: 'item-iphone-13',
        title: 'iPhone 13 Pro Max',
        price: 95000,
        category: 'Mobiles & Tablets',
        type: 'Sell',
        condition: 'New',
        location: 'Dhaka',
        description: 'iPhone 13 Pro Max 256GB\nOriginal product, box with all accessories.\nNo scratch, used only 3 months. Battery Health 98%.',
        images: [
          'https://images.unsplash.com/photo-1511707171634-5f897ff02aa9?auto=format&fit=crop&w=800&q=80',
          'https://images.unsplash.com/photo-1592750475338-74b7b21085ab?auto=format&fit=crop&w=800&q=80',
          'https://images.unsplash.com/photo-1565849904461-04a58ad377e0?auto=format&fit=crop&w=800&q=80',
        ],
        sellerId: 'user-kisma',
        sellerName: 'Kisma Begum',
        sellerAvatar: 'https://images.unsplash.com/photo-1534528741775-53994a69daeb?auto=format&fit=crop&w=300&q=80',
        specs: {
          'Condition': 'New',
          'Brand': 'Apple',
          'RAM': '6 GB',
          'Storage': '256 GB',
          'Color': 'Sierra Blue',
        },
        viewsCount: 540,
        likesCount: 42,
        isFeatured: true,
        createdAt: DateTime.now().subtract(const Duration(hours: 3)),
      ),
      MarketListingModel(
        id: 'item-sofa-set',
        title: 'Sofa Set (5 seater)',
        price: 18000,
        category: 'Furniture',
        type: 'Sell',
        condition: 'Used',
        location: 'Dhaka',
        description: '5 seater comfortable premium fabric sofa set. Excellent condition without stains. Selling due to relocation.',
        images: [
          'https://images.unsplash.com/photo-1555041469-a586c61ea9bc?auto=format&fit=crop&w=800&q=80',
          'https://images.unsplash.com/photo-1493663284031-b7e3aefcae8e?auto=format&fit=crop&w=800&q=80',
        ],
        sellerId: 'user-rahim',
        sellerName: 'Rahim Chowdhury',
        sellerAvatar: 'https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?auto=format&fit=crop&w=300&q=80',
        specs: {
          'Condition': 'Used',
          'Material': 'Solid Teak & Fabric',
          'Color': 'Warm Beige',
          'Seating': '3 + 1 + 1',
        },
        viewsCount: 310,
        likesCount: 18,
        isFeatured: true,
        createdAt: DateTime.now().subtract(const Duration(days: 1)),
      ),
      MarketListingModel(
        id: 'item-womens-dress',
        title: "Women's Designer Dress",
        price: 1200,
        category: 'Fashion & Clothing',
        type: 'Sell',
        condition: 'New',
        location: 'Dhaka',
        description: 'Brand new Eid collection three-piece. Soft georgette fabric with detailed embroidery work. Size: Free.',
        images: [
          'https://images.unsplash.com/photo-1515372039744-b8f02a3ae446?auto=format&fit=crop&w=800&q=80',
          'https://images.unsplash.com/photo-1496747611176-843222e1e57c?auto=format&fit=crop&w=800&q=80',
        ],
        sellerId: 'user-tasnim',
        sellerName: 'Tasnim Fashion',
        sellerAvatar: 'https://images.unsplash.com/photo-1544005313-94ddf0286df2?auto=format&fit=crop&w=300&q=80',
        specs: {
          'Condition': 'New',
          'Fabric': 'Georgette & Cotton',
          'Color': 'Crimson Red',
        },
        viewsCount: 220,
        likesCount: 31,
        isFeatured: true,
        createdAt: DateTime.now().subtract(const Duration(days: 2)),
      ),
      MarketListingModel(
        id: 'item-mens-jacket',
        title: "Men's Bomber Jacket",
        price: 1500,
        category: 'Fashion & Clothing',
        type: 'Sell',
        condition: 'New',
        location: 'Dhaka',
        description: 'Windproof stylish winter bomber jacket for men. Water resistant with comfortable inner lining.',
        images: [
          'https://images.unsplash.com/photo-1551028719-00167b16eac5?auto=format&fit=crop&w=800&q=80',
        ],
        sellerId: 'user-style',
        sellerName: 'Style Hub',
        sellerAvatar: 'https://images.unsplash.com/photo-1500648767791-00dcc994a43e?auto=format&fit=crop&w=300&q=80',
        specs: {
          'Condition': 'New',
          'Size': 'XL',
          'Color': 'Navy Black',
        },
        viewsCount: 180,
        likesCount: 14,
        isFeatured: false,
        createdAt: DateTime.now().subtract(const Duration(days: 3)),
      ),
      MarketListingModel(
        id: 'item-laptop-i5',
        title: 'Dell Inspiron (Core i5 11th Gen)',
        price: 32000,
        category: 'Electronics & Computers',
        type: 'Sell',
        condition: 'Used',
        location: 'Dhaka',
        description: 'Intel Core i5 11th Gen, 8GB DDR4 RAM, 512GB NVMe SSD, 15.6" FHD display. 3 hours battery backup. Fresh condition.',
        images: [
          'https://images.unsplash.com/photo-1496181133206-80ce9b88a853?auto=format&fit=crop&w=800&q=80',
        ],
        sellerId: 'user-tech',
        sellerName: 'Tech World BD',
        sellerAvatar: 'https://images.unsplash.com/photo-1472099645785-5658abf4ff4e?auto=format&fit=crop&w=300&q=80',
        specs: {
          'Condition': 'Used',
          'Processor': 'Intel Core i5',
          'RAM': '8 GB',
          'SSD': '512 GB',
        },
        viewsCount: 420,
        likesCount: 26,
        isFeatured: false,
        createdAt: DateTime.now().subtract(const Duration(days: 4)),
      ),
    ]);
  }

  Future<void> syncFromServer({String? token}) async {
    if (_isSyncing) return;
    _isSyncing = true;
    try {
      final rawList = await _api.fetchMarketListings(token: token);
      if (rawList.isNotEmpty) {
        final serverModels = rawList.map(MarketListingModel.fromJson).toList();
        final serverIds = serverModels.map((m) => m.id).toSet();
        final localCustom = _listings.where((l) => l.id.startsWith('market-item-') && !serverIds.contains(l.id));
        _listings
          ..clear()
          ..addAll(localCustom)
          ..addAll(serverModels);
        notifyListeners();
      }
    } catch (_) {
    } finally {
      _isSyncing = false;
    }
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
