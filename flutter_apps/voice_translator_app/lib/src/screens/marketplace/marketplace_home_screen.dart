import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../deals/secure_deal_shell_screen.dart';
import 'marketplace_buy_screen.dart';
import 'marketplace_categories_screen.dart';
import 'marketplace_create_listing_screen.dart';
import 'marketplace_product_detail_screen.dart';
import 'marketplace_service.dart';
import '../notifications_screen.dart';
import '../hd_camera_screen.dart';
import '../../app_state.dart';
import '../../theme/app_theme.dart';

class MarketPlaceHomeScreen extends StatefulWidget {
  final Function(int tabIndex)? onSwitchTab;

  const MarketPlaceHomeScreen({super.key, this.onSwitchTab});

  @override
  State<MarketPlaceHomeScreen> createState() => _MarketPlaceHomeScreenState();
}

class _MarketPlaceHomeScreenState extends State<MarketPlaceHomeScreen> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final token = Provider.of<AppState>(context, listen: false).currentUser?.token;
      MarketPlaceService.instance.syncFromServer(token: token);
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = AppTheme.isDark(context);

    return AnimatedBuilder(
      animation: MarketPlaceService.instance,
      builder: (context, _) {
        final listings = MarketPlaceService.instance.listings;
        final categories = MarketPlaceService.instance.categories;

        return Scaffold(
          backgroundColor: isDark ? AppTheme.cosmicBackground : const Color(0xFFF8FAFC),
          appBar: AppBar(
            backgroundColor: isDark ? AppTheme.cosmicBackground : Colors.white,
            elevation: 0.5,
            leading: IconButton(
              icon: Icon(Icons.arrow_back_ios_new_rounded, color: isDark ? Colors.white : const Color(0xFF0F172A), size: 20),
              onPressed: () => Navigator.maybePop(context),
            ),
            title: Text(
              'Market Place',
              style: TextStyle(
                color: isDark ? Colors.white : const Color(0xFF0F172A),
                fontSize: 20,
                fontWeight: FontWeight.w900,
                letterSpacing: -0.3,
              ),
            ),
            actions: [
              IconButton(
                icon: Icon(Icons.qr_code_scanner_rounded, color: isDark ? Colors.white : const Color(0xFF0F172A), size: 22),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const HdCameraScreen()),
                  );
                },
              ),
              IconButton(
                icon: Icon(Icons.notifications_none_rounded, color: isDark ? Colors.white : const Color(0xFF0F172A), size: 22),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const NotificationsScreen()),
                  );
                },
              ),
            ],
          ),
          body: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 1. Search Bar
                Container(
                  color: isDark ? AppTheme.cosmicBackground : Colors.white,
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
                  child: Container(
                    decoration: BoxDecoration(
                      color: isDark ? AppTheme.cosmicCardBg : const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(12),
                      border: isDark ? Border.all(color: AppTheme.cosmicCardBorder) : null,
                    ),
                    child: TextField(
                      controller: _searchController,
                      style: TextStyle(color: isDark ? Colors.white : Colors.black87),
                      onSubmitted: (q) {
                        Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => MarketPlaceBuyScreen(initialCategory: q)),
                        );
                      },
                      decoration: InputDecoration(
                        hintText: 'Search for products, brands, or categories...',
                        hintStyle: TextStyle(color: isDark ? AppTheme.textMutedDark : const Color(0xFF94A3B8), fontSize: 13),
                        prefixIcon: Icon(Icons.search_rounded, color: isDark ? AppTheme.textSecondaryDark : const Color(0xFF64748B), size: 20),
                        border: InputBorder.none,
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                    ),
                  ),
                ),

                // 2. Promotional Banner Carousel (Matching Screen 2 in Image 2)
                Container(
                  margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF1E3A8A), Color(0xFF2563EB), Color(0xFF38BDF8)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF2563EB).withValues(alpha: 0.3),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Best Deals',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 4),
                            const Text(
                              'Smartphones, electronics & more',
                              style: TextStyle(color: Colors.white70, fontSize: 12),
                            ),
                            const SizedBox(height: 12),
                            ElevatedButton(
                              onPressed: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute(builder: (_) => const MarketPlaceBuyScreen(initialCategory: 'Mobiles')),
                                );
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.white,
                                foregroundColor: const Color(0xFF2563EB),
                                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                                elevation: 0,
                              ),
                              child: const Text('Shop Now', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                            ),
                          ],
                        ),
                      ),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Image.network(
                          'https://images.unsplash.com/photo-1511707171634-5f897ff02aa9?auto=format&fit=crop&w=400&q=80',
                          width: 100,
                          height: 90,
                          fit: BoxFit.cover,
                        ),
                      ),
                    ],
                  ),
                ),

                // 3. Quick Action 4 Circles: All Categories, Buy, Sell, My Ads
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _buildQuickActionCircle(
                        icon: Icons.grid_view_rounded,
                        color: const Color(0xFF2563EB),
                        label: 'All Categories',
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(builder: (_) => const MarketPlaceCategoriesScreen()),
                          );
                        },
                      ),
                      _buildQuickActionCircle(
                        icon: Icons.shopping_bag_outlined,
                        color: const Color(0xFF10B981),
                        label: 'Buy',
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(builder: (_) => const MarketPlaceBuyScreen()),
                          );
                        },
                      ),
                      _buildQuickActionCircle(
                        icon: Icons.sell_outlined,
                        color: const Color(0xFFF59E0B),
                        label: 'Sell',
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(builder: (_) => const MarketPlaceCreateListingScreen(initialType: 'Sell')),
                          );
                        },
                      ),
                      _buildQuickActionCircle(
                        icon: Icons.assignment_outlined,
                        color: const Color(0xFF8B5CF6),
                        label: 'My Ads',
                        onTap: () {
                          if (widget.onSwitchTab != null) {
                            widget.onSwitchTab!(4);
                          } else {
                            Navigator.of(context).push(
                              MaterialPageRoute(builder: (_) => const MarketPlaceBuyScreen(onlyMyAds: true)),
                            );
                          }
                        },
                      ),
                    ],
                  ),
                ),

                // 3b. Fraud Protection & Secure Escrow Deal Banner
                GestureDetector(
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const SecureDealShellScreen()),
                  ),
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF047857), Color(0xFF059669), Color(0xFF10B981)],
                      ),
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(color: const Color(0xFF059669).withValues(alpha: 0.25), blurRadius: 8, offset: const Offset(0, 3)),
                      ],
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(6),
                          decoration: const BoxDecoration(color: Colors.white24, shape: BoxShape.circle),
                          child: const Icon(Icons.shield_rounded, color: Colors.white, size: 20),
                        ),
                        const SizedBox(width: 10),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Secure Deal & Escrow Protection 🛡️', style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold)),
                              Text('Verify physical items before releasing funds. Zero fraud guaranteed!', style: TextStyle(color: Colors.white70, fontSize: 10.5)),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
                          child: const Text('View Deals', style: TextStyle(color: Color(0xFF047857), fontSize: 11, fontWeight: FontWeight.bold)),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 10),

                // 4. Popular Categories Grid (8 items matching Screen 2 in Image 2)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Popular Categories',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          color: isDark ? Colors.white : const Color(0xFF0F172A),
                        ),
                      ),
                      InkWell(
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(builder: (_) => const MarketPlaceCategoriesScreen()),
                          );
                        },
                        child: const Text(
                          'See all',
                          style: TextStyle(color: Color(0xFF2563EB), fontSize: 13, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),

                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 4,
                    mainAxisSpacing: 10,
                    crossAxisSpacing: 10,
                    childAspectRatio: 0.85,
                  ),
                  itemCount: categories.length,
                  itemBuilder: (context, index) {
                    final cat = categories[index];
                    return InkWell(
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => MarketPlaceBuyScreen(initialCategory: cat.name.replaceAll('\n', ' ')),
                          ),
                        );
                      },
                      borderRadius: BorderRadius.circular(12),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: isDark ? cat.bgColor.withValues(alpha: 0.22) : cat.bgColor,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(cat.icon, color: cat.color, size: 22),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            cat.name,
                            textAlign: TextAlign.center,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w600,
                              color: isDark ? AppTheme.textSecondaryDark : const Color(0xFF334155),
                              height: 1.15,
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
                const SizedBox(height: 20),

                // 5. Featured Listings (Matching Screen 2 in Image 2)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Featured Listings',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          color: isDark ? Colors.white : const Color(0xFF0F172A),
                        ),
                      ),
                      InkWell(
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(builder: (_) => const MarketPlaceBuyScreen()),
                          );
                        },
                        child: const Text(
                          'See all',
                          style: TextStyle(color: Color(0xFF2563EB), fontSize: 13, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),

                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    childAspectRatio: 0.73,
                  ),
                  itemCount: listings.length,
                  itemBuilder: (context, index) {
                    final item = listings[index];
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
                          color: isDark ? AppTheme.cosmicCardBg : Colors.white,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: isDark ? AppTheme.cosmicCardBorder : const Color(0xFFE2E8F0),
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: isDark ? Colors.black26 : const Color(0x04000000),
                              blurRadius: 6,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Thumbnail
                            Stack(
                              children: [
                                ClipRRect(
                                  borderRadius: const BorderRadius.vertical(top: Radius.circular(14)),
                                  child: AspectRatio(
                                    aspectRatio: 1.15,
                                    child: item.images.isNotEmpty
                                        ? Image.network(
                                            item.images[0],
                                            fit: BoxFit.cover,
                                            errorBuilder: (_, __, ___) => Container(
                                              color: isDark ? AppTheme.cosmicSurfaceElevated : Colors.grey.shade200,
                                              child: const Icon(Icons.storefront_rounded, color: Color(0xFF94A3B8), size: 32),
                                            ),
                                          )
                                        : Container(
                                            color: isDark ? AppTheme.cosmicSurfaceElevated : Colors.grey.shade200,
                                            child: const Icon(Icons.storefront_rounded, color: Color(0xFF94A3B8), size: 32),
                                          ),
                                  ),
                                ),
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
                                  ),
                                ),
                              ],
                            ),

                            // Meta
                            Padding(
                              padding: const EdgeInsets.all(10),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13,
                                      color: isDark ? Colors.white : const Color(0xFF0F172A),
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    item.formattedPrice,
                                    style: TextStyle(
                                      fontWeight: FontWeight.w900,
                                      fontSize: 13.5,
                                      color: isDark ? AppTheme.cosmicAccentCyan : const Color(0xFF2563EB),
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    item.location,
                                    style: TextStyle(
                                      color: isDark ? AppTheme.textMutedDark : const Color(0xFF64748B),
                                      fontSize: 11,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 40),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildQuickActionCircle({
    required IconData icon,
    required Color color,
    required String label,
    required VoidCallback onTap,
  }) {
    final isDark = AppTheme.isDark(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: isDark ? color.withValues(alpha: 0.18) : color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(icon, color: color, size: 24),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: isDark ? AppTheme.textSecondaryDark : const Color(0xFF334155),
            ),
          ),
        ],
      ),
    );
  }
}
