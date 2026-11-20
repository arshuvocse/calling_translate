import 'package:flutter/material.dart';

class MarketListingModel {
  final String id;
  final String title;
  final double price;
  final String currency;
  final String category;
  final String type; // 'Buy' or 'Sell'
  final String condition; // 'New' or 'Used'
  final String location;
  final String description;
  final List<String> images;
  final String sellerId;
  final String sellerName;
  final String sellerAvatar;
  final Map<String, String> specs;
  final int viewsCount;
  final int likesCount;
  final bool isFeatured;
  final bool isDealProtected;
  final String? escrowTerms;
  final DateTime createdAt;
  bool isFavorite;

  MarketListingModel({
    required this.id,
    required this.title,
    required this.price,
    this.currency = '৳',
    required this.category,
    this.type = 'Sell',
    this.condition = 'New',
    required this.location,
    required this.description,
    required this.images,
    required this.sellerId,
    required this.sellerName,
    required this.sellerAvatar,
    this.specs = const {},
    this.viewsCount = 120,
    this.likesCount = 15,
    this.isFeatured = false,
    this.isDealProtected = true,
    this.escrowTerms = 'Funds will be securely released to the seller only after physical verification and inspection of the item.',
    required this.createdAt,
    this.isFavorite = false,
  });

  String get formattedPrice {
    final str = price.toInt().toString();
    final buffer = StringBuffer();
    int count = 0;
    for (int i = str.length - 1; i >= 0; i--) {
      buffer.write(str[i]);
      count++;
      if (count % 3 == 0 && i > 0) {
        buffer.write(',');
      }
    }
    return '$currency ${buffer.toString().split('').reversed.join('')}';
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'price': price,
        'currency': currency,
        'category': category,
        'type': type,
        'condition': condition,
        'location': location,
        'description': description,
        'images': images,
        'sellerId': sellerId,
        'sellerName': sellerName,
        'sellerAvatar': sellerAvatar,
        'specs': specs,
        'viewsCount': viewsCount,
        'likesCount': likesCount,
        'isFeatured': isFeatured,
        'isDealProtected': isDealProtected,
        'escrowTerms': escrowTerms,
        'createdAt': createdAt.toIso8601String(),
        'isFavorite': isFavorite,
      };

  factory MarketListingModel.fromJson(Map<String, dynamic> json) {
    final rawSpecs = json['specs'];
    final specsMap = <String, String>{};
    if (rawSpecs is Map) {
      rawSpecs.forEach((k, v) {
        specsMap[k.toString()] = v?.toString() ?? '';
      });
    }
    return MarketListingModel(
      id: json['id']?.toString() ?? 'item-${DateTime.now().millisecondsSinceEpoch}',
      title: json['title']?.toString() ?? 'Untitled Listing',
      price: (json['price'] is num) ? (json['price'] as num).toDouble() : double.tryParse(json['price']?.toString() ?? '0') ?? 0,
      currency: json['currency']?.toString() ?? '৳',
      category: json['category']?.toString() ?? 'Electronics & Computers',
      type: json['type']?.toString() ?? 'Sell',
      condition: json['condition']?.toString() ?? 'New',
      location: json['location']?.toString() ?? 'Dhaka',
      description: json['description']?.toString() ?? '',
      images: (json['images'] is List)
          ? (json['images'] as List).map((e) => e.toString()).toList()
          : const [],
      sellerId: json['sellerId']?.toString() ?? 'me',
      sellerName: json['sellerName']?.toString() ?? 'Seller',
      sellerAvatar: json['sellerAvatar']?.toString() ?? 'https://images.unsplash.com/photo-1534528741775-53994a69daeb?auto=format&fit=crop&w=300&q=80',
      specs: specsMap,
      viewsCount: (json['viewsCount'] as num?)?.toInt() ?? 0,
      likesCount: (json['likesCount'] as num?)?.toInt() ?? 0,
      isFeatured: json['isFeatured'] == true,
      isDealProtected: json['isDealProtected'] != false,
      escrowTerms: json['escrowTerms']?.toString(),
      createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? '') ?? DateTime.now(),
      isFavorite: json['isFavorite'] == true,
    );
  }
}

class MarketCategoryModel {
  final String id;
  final String name;
  final IconData icon;
  final Color color;
  final Color bgColor;
  final int listingsCount;

  const MarketCategoryModel({
    required this.id,
    required this.name,
    required this.icon,
    required this.color,
    required this.bgColor,
    this.listingsCount = 0,
  });
}
