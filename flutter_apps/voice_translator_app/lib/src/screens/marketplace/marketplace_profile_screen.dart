import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../api_client.dart';
import '../../app_state.dart';
import '../app_settings_screen.dart';
import '../deals/secure_deal_shell_screen.dart';
import '../notifications_screen.dart';
import '../signal_chat_list_screen.dart';
import '../user_profile_screen.dart';
import 'marketplace_buy_screen.dart';
import 'marketplace_service.dart';

class MarketPlaceProfileScreen extends StatelessWidget {
  final VoidCallback? onBack;

  const MarketPlaceProfileScreen({super.key, this.onBack});

  @override
  Widget build(BuildContext context) {
    final appState = Provider.of<AppState>(context);
    final user = appState.currentUser;
    final userName = user?.displayName.isNotEmpty == true ? user!.displayName : 'My Account';
    final userAvatar = (user?.avatarUrl?.isNotEmpty == true) ? user!.avatarUrl! : '';
    final mySellerId = user?.userId ?? 'me';
    final myListingsCount = MarketPlaceService.instance.getMyListings(mySellerId).length;
    final totalListingsCount = MarketPlaceService.instance.listings.length;
    final favCount = MarketPlaceService.instance.listings.where((l) => l.isFavorite).length;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0.5,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Color(0xFF0F172A), size: 20),
          onPressed: () {
            if (onBack != null) {
              onBack!();
            } else {
              Navigator.pop(context);
            }
          },
        ),
        title: const Text(
          'MarketPlace Profile',
          style: TextStyle(color: Color(0xFF0F172A), fontSize: 18, fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // 1. User Header Card (Matching Screen 8 in Image 2)
            InkWell(
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const UserProfileScreen()),
                );
              },
              borderRadius: BorderRadius.circular(16),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 28,
                      backgroundColor: const Color(0xFF2563EB),
                      backgroundImage: userAvatar.isNotEmpty ? NetworkImage(userAvatar) : null,
                      child: userAvatar.isEmpty
                          ? Text(
                              userName.isNotEmpty ? userName[0].toUpperCase() : 'U',
                              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 20),
                            )
                          : null,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            userName,
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Color(0xFF0F172A)),
                          ),
                          const SizedBox(height: 2),
                          Row(
                            children: const [
                              Text(
                                'View Profile',
                                style: TextStyle(color: Color(0xFF2563EB), fontSize: 12, fontWeight: FontWeight.bold),
                              ),
                              SizedBox(width: 2),
                              Icon(Icons.chevron_right_rounded, color: Color(0xFF2563EB), size: 16),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),

            // 2. Stats Metrics Row (Dynamic Listings, Favorites, Total Market)
            Row(
              children: [
                _buildStatBox(label: 'My Ads', count: '$myListingsCount', color: const Color(0xFF2563EB)),
                const SizedBox(width: 10),
                _buildStatBox(label: 'Saved', count: '$favCount', color: const Color(0xFF10B981)),
                const SizedBox(width: 10),
                _buildStatBox(label: 'Market Items', count: '$totalListingsCount', color: const Color(0xFFF59E0B)),
              ],
            ),
            const SizedBox(height: 18),

            // 3. Navigation List Items (Matching Screen 8 in Image 2)
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Column(
                children: [
                  _buildMenuItem(
                    icon: Icons.assignment_outlined,
                    iconColor: const Color(0xFF2563EB),
                    title: 'My Listings',
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => MarketPlaceBuyScreen(
                            onlyMyAds: true,
                            mySellerId: mySellerId,
                          ),
                        ),
                      );
                    },
                  ),
                  const Divider(height: 1, indent: 56),
                  _buildMenuItem(
                    icon: Icons.shopping_bag_outlined,
                    iconColor: const Color(0xFF059669),
                    title: 'My Orders',
                    onTap: () async {
                      final token = user?.token ?? '';
                      if (token.isNotEmpty && !token.startsWith('demo-')) {
                        final ordersPayload = await ApiClient().fetchMyMarketOrders(token);
                        final orders = (ordersPayload?['orders'] as List<dynamic>?) ?? const [];
                        if (!context.mounted) return;
                        showModalBottomSheet(
                          context: context,
                          builder: (sCtx) => SafeArea(
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('My Marketplace Orders (${orders.length})', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                                  const SizedBox(height: 10),
                                  if (orders.isEmpty)
                                    const Padding(
                                      padding: EdgeInsets.symmetric(vertical: 20),
                                      child: Center(child: Text('No marketplace orders yet.', style: TextStyle(color: Colors.grey))),
                                    )
                                  else
                                    ...orders.take(10).map((o) => ListTile(
                                          title: Text(o['listingTitle']?.toString() ?? 'Order #${o['orderNumber'] ?? ''}'),
                                          subtitle: Text('${o['orderStatus'] ?? 'Pending'} • ${o['paymentMethod'] ?? ''}'),
                                          trailing: Text('${o['currency'] ?? 'BDT'} ${o['totalAmount'] ?? 0}', style: const TextStyle(fontWeight: FontWeight.bold)),
                                        )),
                                ],
                              ),
                            ),
                          ),
                        );
                        return;
                      }
                      Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const SecureDealShellScreen(initialTab: 1)),
                      );
                    },
                  ),
                  const Divider(height: 1, indent: 56),
                  _buildMenuItem(
                    icon: Icons.shield_rounded,
                    iconColor: const Color(0xFF059669),
                    title: 'My Secure Deals & Escrow',
                    subtitle: 'Field-level safe transactions & escrow tracking',
                    badge: 'Active',
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const SecureDealShellScreen(initialTab: 0)),
                      );
                    },
                  ),
                  const Divider(height: 1, indent: 56),
                  _buildMenuItem(
                    icon: Icons.chat_bubble_outline_rounded,
                    iconColor: const Color(0xFF7C3AED),
                    title: 'Messages',
                    badge: '2',
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const SignalChatListScreen()),
                      );
                    },
                  ),
                  const Divider(height: 1, indent: 56),
                  _buildMenuItem(
                    icon: Icons.favorite_border_rounded,
                    iconColor: const Color(0xFFEF4444),
                    title: 'Wishlist',
                    badge: favCount > 0 ? '$favCount' : null,
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const MarketPlaceBuyScreen(onlyFavorites: true)),
                      );
                    },
                  ),
                  const Divider(height: 1, indent: 56),
                  _buildMenuItem(
                    icon: Icons.notifications_none_rounded,
                    iconColor: const Color(0xFFF59E0B),
                    title: 'Notifications',
                    badge: '3',
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const NotificationsScreen()),
                      );
                    },
                  ),
                  const Divider(height: 1, indent: 56),
                  _buildMenuItem(
                    icon: Icons.settings_outlined,
                    iconColor: const Color(0xFF64748B),
                    title: 'Settings',
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const AppSettingsScreen()),
                      );
                    },
                  ),
                  const Divider(height: 1, indent: 56),
                  _buildMenuItem(
                    icon: Icons.help_outline_rounded,
                    iconColor: const Color(0xFF64748B),
                    title: 'Help & Support',
                    onTap: () {
                      showDialog(
                        context: context,
                        builder: (dCtx) => AlertDialog(
                          title: const Text('Marketplace Help & Escrow Safety'),
                          content: const Text(
                            'Always use SkayHigh Secure Deal Escrow when buying or selling items. '
                            'Your money is protected until you inspect and approve the item.',
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(dCtx),
                              child: const Text('OK'),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                  const Divider(height: 1, indent: 56),
                  _buildMenuItem(
                    icon: Icons.logout_rounded,
                    iconColor: const Color(0xFFEF4444),
                    title: 'Log Out',
                    isDestructive: true,
                    onTap: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Logging out from Marketplace session')),
                      );
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }

  Widget _buildStatBox({required String label, required String count, required Color color}) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFE2E8F0)),
        ),
        child: Column(
          children: [
            Text(
              count,
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: color),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMenuItem({
    required IconData icon,
    required Color iconColor,
    required String title,
    String? subtitle,
    String? badge,
    bool isDestructive = false,
    required VoidCallback onTap,
  }) {
    return ListTile(
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: iconColor.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, color: iconColor, size: 20),
      ),
      title: Text(
        title,
        style: TextStyle(
          fontWeight: FontWeight.w600,
          fontSize: 13.5,
          color: isDestructive ? const Color(0xFFEF4444) : const Color(0xFF0F172A),
        ),
      ),
      subtitle: subtitle != null
          ? Text(subtitle, style: const TextStyle(fontSize: 11, color: Color(0xFF64748B)))
          : null,
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (badge != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              margin: const EdgeInsets.only(right: 6),
              decoration: BoxDecoration(
                color: const Color(0xFFEF4444),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                badge,
                style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
              ),
            ),
          const Icon(Icons.chevron_right_rounded, color: Color(0xFF94A3B8), size: 20),
        ],
      ),
      onTap: onTap,
    );
  }
}
