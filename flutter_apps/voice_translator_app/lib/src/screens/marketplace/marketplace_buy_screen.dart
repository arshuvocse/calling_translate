import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../app_state.dart';
import 'marketplace_models.dart';
import 'marketplace_product_detail_screen.dart';
import 'marketplace_service.dart';

class MarketPlaceBuyScreen extends StatefulWidget {
  final String? initialCategory;
  final bool onlyFavorites;
  final bool onlyMyAds;
  final String? mySellerId;

  const MarketPlaceBuyScreen({
    super.key,
    this.initialCategory,
    this.onlyFavorites = false,
    this.onlyMyAds = false,
    this.mySellerId,
  });

  @override
  State<MarketPlaceBuyScreen> createState() => _MarketPlaceBuyScreenState();
}

class _MarketPlaceBuyScreenState extends State<MarketPlaceBuyScreen> {
  final TextEditingController _searchController = TextEditingController();
  late String _selectedFilter;
  String _selectedCondition = 'All'; // All, New, Used
  String _sortBy = 'Newest'; // Newest, PriceLow, PriceHigh
  final List<String> _filters = ['All', '🛡️ Secure Deal', 'Electronics', 'Fashion', 'Home & Living', 'Mobiles & Tablets', 'Furniture'];

  @override
  void initState() {
    super.initState();
    _selectedFilter = widget.initialCategory != null && widget.initialCategory!.isNotEmpty
        ? widget.initialCategory!
        : 'All';
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _showFilterModal() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => StatefulBuilder(
        builder: (modalCtx, setModalState) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Filter & Sort', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                    TextButton(
                      onPressed: () {
                        setState(() {
                          _selectedCondition = 'All';
                          _sortBy = 'Newest';
                          _selectedFilter = 'All';
                        });
                        Navigator.pop(ctx);
                      },
                      child: const Text('Reset'),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                const Text('Condition', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: ['All', 'New', 'Used'].map((c) {
                    final sel = _selectedCondition == c;
                    return ChoiceChip(
                      label: Text(c),
                      selected: sel,
                      selectedColor: const Color(0xFF2563EB),
                      labelStyle: TextStyle(color: sel ? Colors.white : const Color(0xFF0F172A)),
                      onSelected: (_) {
                        setModalState(() => _selectedCondition = c);
                        setState(() {});
                      },
                    );
                  }).toList(),
                ),
                const SizedBox(height: 14),
                const Text('Sort By', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: [
                    ('Newest', 'Newest'),
                    ('PriceLow', 'Price: Low to High'),
                    ('PriceHigh', 'Price: High to Low'),
                  ].map((pair) {
                    final sel = _sortBy == pair.$1;
                    return ChoiceChip(
                      label: Text(pair.$2),
                      selected: sel,
                      selectedColor: const Color(0xFF2563EB),
                      labelStyle: TextStyle(color: sel ? Colors.white : const Color(0xFF0F172A)),
                      onSelected: (_) {
                        setModalState(() => _sortBy = pair.$1);
                        setState(() {});
                      },
                    );
                  }).toList(),
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    style: FilledButton.styleFrom(backgroundColor: const Color(0xFF2563EB)),
                    onPressed: () => Navigator.pop(ctx),
                    child: const Text('Apply Filters'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: MarketPlaceService.instance,
      builder: (context, _) {
        final all = MarketPlaceService.instance.listings;
        final query = _searchController.text.trim().toLowerCase();

        final filtered = all.where((item) {
          if (widget.onlyFavorites && !item.isFavorite) return false;
          if (widget.onlyMyAds) {
            final mine = widget.mySellerId;
            if (item.sellerId != 'me' && (mine == null || item.sellerId != mine)) {
              return false;
            }
          }
          if (_selectedCondition != 'All' &&
              item.condition.toLowerCase() != _selectedCondition.toLowerCase()) {
            return false;
          }

          final matchesQuery = query.isEmpty ||
              item.title.toLowerCase().contains(query) ||
              item.category.toLowerCase().contains(query) ||
              item.location.toLowerCase().contains(query);

          final matchesCategory = _selectedFilter == 'All' ||
              (_selectedFilter == '🛡️ Secure Deal'
                  ? item.isDealProtected
                  : item.category.toLowerCase().contains(_selectedFilter.toLowerCase()));

          return matchesQuery && matchesCategory;
        }).toList();

        if (_sortBy == 'PriceLow') {
          filtered.sort((a, b) => a.price.compareTo(b.price));
        } else if (_sortBy == 'PriceHigh') {
          filtered.sort((a, b) => b.price.compareTo(a.price));
        } else {
          filtered.sort((a, b) => b.createdAt.compareTo(a.createdAt));
        }

        final screenTitle = widget.onlyFavorites
            ? 'Wishlist'
            : (widget.onlyMyAds ? 'My Listings' : 'Buy & Browse Deals');

        return Scaffold(
          backgroundColor: const Color(0xFFF8FAFC),
          appBar: AppBar(
            backgroundColor: Colors.white,
            elevation: 0.5,
            leading: IconButton(
              icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Color(0xFF0F172A), size: 20),
              onPressed: () => Navigator.pop(context),
            ),
            title: Text(
              screenTitle,
              style: const TextStyle(color: Color(0xFF0F172A), fontSize: 18, fontWeight: FontWeight.bold),
            ),
            centerTitle: true,
            actions: [
              IconButton(
                icon: const Icon(Icons.tune_rounded, color: Color(0xFF0F172A)),
                onPressed: _showFilterModal,
              ),
            ],
          ),
          body: Column(
            children: [
              // Search Bar
              Container(
                color: Colors.white,
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF1F5F9),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: TextField(
                    controller: _searchController,
                    onChanged: (_) => setState(() {}),
                    decoration: const InputDecoration(
                      hintText: 'Search for products, brands, or deals...',
                      hintStyle: TextStyle(color: Color(0xFF94A3B8), fontSize: 13),
                      prefixIcon: Icon(Icons.search_rounded, color: Color(0xFF64748B), size: 20),
                      border: InputBorder.none,
                      isDense: true,
                      contentPadding: EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
              ),

              // Filter Pills
              Container(
                color: Colors.white,
                height: 46,
                padding: const EdgeInsets.only(bottom: 10),
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: _filters.length,
                  itemBuilder: (context, idx) {
                    final f = _filters[idx];
                    final isSel = _selectedFilter.toLowerCase() == f.toLowerCase();
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(f),
                        selected: isSel,
                        selectedColor: const Color(0xFF2563EB),
                        backgroundColor: const Color(0xFFF1F5F9),
                        labelStyle: TextStyle(
                          color: isSel ? Colors.white : const Color(0xFF475569),
                          fontWeight: isSel ? FontWeight.bold : FontWeight.w500,
                          fontSize: 12,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18),
                          side: BorderSide(color: isSel ? const Color(0xFF2563EB) : Colors.transparent),
                        ),
                        onSelected: (val) {
                          if (val) setState(() => _selectedFilter = f);
                        },
                      ),
                    );
                  },
                ),
              ),

              // Product Grid (Matching Screen 5 in Image 2)
              Expanded(
                child: filtered.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: const [
                            Icon(Icons.search_off_rounded, size: 50, color: Color(0xFF94A3B8)),
                            SizedBox(height: 10),
                            Text('No products found matching your search.', style: TextStyle(color: Color(0xFF64748B))),
                          ],
                        ),
                      )
                    : GridView.builder(
                        padding: const EdgeInsets.all(16),
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                          childAspectRatio: 0.72,
                        ),
                        itemCount: filtered.length,
                        itemBuilder: (context, index) {
                          final item = filtered[index];
                          return _buildProductCard(context, item);
                        },
                      ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildProductCard(BuildContext context, MarketListingModel item) {
    return InkWell(
      onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => MarketPlaceProductDetailScreen(product: item),
          ),
        );
      },
      borderRadius: BorderRadius.circular(14),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFE2E8F0)),
          boxShadow: const [
            BoxShadow(color: Color(0x04000000), blurRadius: 6, offset: Offset(0, 2)),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Image with Condition badge & Favorite button
            Stack(
              children: [
                ClipRRect(
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(14)),
                  child: AspectRatio(
                    aspectRatio: 1.15,
                    child: Image.network(
                      item.images.isNotEmpty
                          ? item.images[0]
                          : 'https://images.unsplash.com/photo-1511707171634-5f897ff02aa9?auto=format&fit=crop&w=400&q=80',
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Container(color: Colors.grey.shade200),
                    ),
                  ),
                ),
                // Condition & Secure Deal Badge
                Positioned(
                  top: 8,
                  left: 8,
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2.5),
                        decoration: BoxDecoration(
                          color: item.condition == 'New' ? const Color(0xFF10B981) : const Color(0xFFF59E0B),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          item.condition,
                          style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                        ),
                      ),
                      if (item.isDealProtected) ...[
                        const SizedBox(width: 4),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2.5),
                          decoration: BoxDecoration(
                            color: const Color(0xFF047857),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.shield_rounded, color: Colors.white, size: 10),
                              SizedBox(width: 2),
                              Text(
                                'DEAL',
                                style: TextStyle(color: Colors.white, fontSize: 9.5, fontWeight: FontWeight.bold),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                // Favorite Heart
                Positioned(
                  top: 6,
                  right: 6,
                  child: GestureDetector(
                    onTap: () {
                      final token = Provider.of<AppState>(context, listen: false).currentUser?.token;
                      MarketPlaceService.instance.toggleFavorite(item.id, token: token);
                    },
                    child: Container(
                      padding: const EdgeInsets.all(5),
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        boxShadow: [BoxShadow(color: Colors.black26, blurRadius: 4)],
                      ),
                      child: Icon(
                        item.isFavorite ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                        color: item.isFavorite ? const Color(0xFFEF4444) : const Color(0xFF64748B),
                        size: 16,
                      ),
                    ),
                  ),
                ),
              ],
            ),

            // Info
            Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF0F172A)),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    item.formattedPrice,
                    style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13.5, color: Color(0xFF2563EB)),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Icon(Icons.location_on_outlined, color: Color(0xFF94A3B8), size: 12),
                      const SizedBox(width: 2),
                      Expanded(
                        child: Text(
                          item.location,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: Color(0xFF64748B), fontSize: 11),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
