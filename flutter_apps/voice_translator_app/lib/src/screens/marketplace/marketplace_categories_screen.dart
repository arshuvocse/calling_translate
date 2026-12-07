import 'package:flutter/material.dart';
import 'marketplace_buy_screen.dart';

class MarketPlaceCategoriesScreen extends StatefulWidget {
  final VoidCallback? onBack;

  const MarketPlaceCategoriesScreen({super.key, this.onBack});

  @override
  State<MarketPlaceCategoriesScreen> createState() => _MarketPlaceCategoriesScreenState();
}

class _MarketPlaceCategoriesScreenState extends State<MarketPlaceCategoriesScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _selectedTab = 'All'; // 'All', 'Buy', 'Sell'

  final List<Map<String, dynamic>> _topCategories = [
    {'name': 'Vehicles', 'icon': Icons.directions_car_filled_rounded, 'color': const Color(0xFFDC2626)},
    {'name': 'Rentals', 'icon': Icons.home_work_rounded, 'color': const Color(0xFF059669)},
    {'name': "Women's clothing & shoes", 'icon': Icons.checkroom_rounded, 'color': const Color(0xFFDB2777)},
    {'name': "Men's clothing & shoes", 'icon': Icons.dry_cleaning_rounded, 'color': const Color(0xFF0284C7)},
    {'name': 'Furniture', 'icon': Icons.chair_rounded, 'color': const Color(0xFFEA580C)},
    {'name': 'Electronics & computers', 'icon': Icons.laptop_mac_rounded, 'color': const Color(0xFF4F46E5)},
  ];

  final List<Map<String, dynamic>> _allCategories = [
    {'name': 'Antiques & Collectibles', 'icon': Icons.watch_later_outlined, 'color': Color(0xFFD97706)},
    {'name': 'Appliances', 'icon': Icons.kitchen_rounded, 'color': Color(0xFF059669)},
    {'name': 'Arts & Crafts', 'icon': Icons.palette_outlined, 'color': Color(0xFFE11D48)},
    {'name': 'Auto parts', 'icon': Icons.car_repair_rounded, 'color': Color(0xFF0284C7)},
    {'name': 'Baby & kids', 'icon': Icons.child_friendly_rounded, 'color': Color(0xFFEC4899)},
    {'name': 'Books, Movies & Music', 'icon': Icons.menu_book_rounded, 'color': Color(0xFF7C3AED)},
    {'name': 'Cell phones & Accessories', 'icon': Icons.smartphone_rounded, 'color': Color(0xFF0284C7)},
    {'name': 'Health & Beauty', 'icon': Icons.spa_rounded, 'color': Color(0xFFDB2777)},
  ];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _onCategoryTap(String categoryName) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => MarketPlaceBuyScreen(initialCategory: categoryName),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0.5,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Color(0xFF0F172A), size: 20),
          onPressed: () {
            if (widget.onBack != null) {
              widget.onBack!();
            } else {
              Navigator.pop(context);
            }
          },
        ),
        title: const Text(
          'Categories',
          style: TextStyle(color: Color(0xFF0F172A), fontSize: 18, fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 1. Search Bar
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFCBD5E1)),
              ),
              child: TextField(
                controller: _searchController,
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(
                  hintText: 'Search in categories...',
                  hintStyle: TextStyle(color: Color(0xFF94A3B8), fontSize: 13),
                  prefixIcon: Icon(Icons.search_rounded, color: Color(0xFF64748B)),
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.symmetric(vertical: 12),
                ),
              ),
            ),
            const SizedBox(height: 14),

            // 2. Filter Tabs [ All ] [ Buy ] [ Sell ]
            Container(
              decoration: BoxDecoration(
                color: const Color(0xFFE2E8F0),
                borderRadius: BorderRadius.circular(10),
              ),
              padding: const EdgeInsets.all(3),
              child: Row(
                children: ['All', 'Buy', 'Sell'].map((tab) {
                  final isSel = _selectedTab == tab;
                  return Expanded(
                    child: InkWell(
                      onTap: () => setState(() => _selectedTab = tab),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        decoration: BoxDecoration(
                          color: isSel ? const Color(0xFF2563EB) : Colors.transparent,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Center(
                          child: Text(
                            tab,
                            style: TextStyle(
                              color: isSel ? Colors.white : const Color(0xFF64748B),
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 20),

            // 3. Top Categories
            const Text(
              'Top categories',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Color(0xFF0F172A)),
            ),
            const SizedBox(height: 10),
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Builder(
                builder: (context) {
                  final q = _searchController.text.trim().toLowerCase();
                  final filtered = q.isEmpty
                      ? _topCategories
                      : _topCategories.where((c) => (c['name'] as String).toLowerCase().contains(q)).toList();
                  return ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: filtered.length,
                    separatorBuilder: (_, __) => const Divider(height: 1, indent: 56),
                    itemBuilder: (context, index) {
                      final cat = filtered[index];
                  return ListTile(
                    leading: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: (cat['color'] as Color).withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(cat['icon'] as IconData, color: cat['color'] as Color, size: 20),
                    ),
                    title: Text(
                      cat['name'] as String,
                      style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5, color: Color(0xFF0F172A)),
                    ),
                    trailing: const Icon(Icons.chevron_right_rounded, color: Color(0xFF94A3B8), size: 20),
                    onTap: () => _onCategoryTap(cat['name'] as String),
                  );
                    },
                  );
                },
              ),
            ),
            const SizedBox(height: 24),

            // 4. All Categories
            const Text(
              'All categories',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Color(0xFF0F172A)),
            ),
            const SizedBox(height: 10),
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _allCategories.length,
                separatorBuilder: (_, __) => const Divider(height: 1, indent: 56),
                itemBuilder: (context, index) {
                  final cat = _allCategories[index];
                  return ListTile(
                    leading: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: (cat['color'] as Color).withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(cat['icon'] as IconData, color: cat['color'] as Color, size: 20),
                    ),
                    title: Text(
                      cat['name'] as String,
                      style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5, color: Color(0xFF0F172A)),
                    ),
                    trailing: const Icon(Icons.chevron_right_rounded, color: Color(0xFF94A3B8), size: 20),
                    onTap: () => _onCategoryTap(cat['name'] as String),
                  );
                },
              ),
            ),
            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }
}
