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
