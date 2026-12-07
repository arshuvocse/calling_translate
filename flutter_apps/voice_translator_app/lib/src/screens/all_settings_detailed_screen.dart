import 'package:flutter/material.dart';
import 'creator_dashboard_screen.dart';
import 'groups_screen.dart';
import 'kyc/kyc_intro_landing_screen.dart';
import 'marketplace/marketplace_shell_screen.dart';
import 'pages_screen.dart';
import 'settings/account_security_screen.dart';
import 'settings/activity_log_screen.dart';
import 'settings/blocked_users_screen.dart';
import 'settings/data_storage_screen.dart';
import 'settings/deactivate_delete_screen.dart';
import 'settings/followers_following_screen.dart';
import 'settings/help_support_screen.dart';
import 'settings/notification_settings_screen.dart';
import 'settings/post_reach_screen.dart';
import 'settings/privacy_settings_screen.dart';
import 'signal_chat_list_screen.dart';
import 'user_profile_screen.dart';

class AllSettingsDetailedScreen extends StatefulWidget {
  final String? initialSearchQuery;

  const AllSettingsDetailedScreen({super.key, this.initialSearchQuery});

  @override
  State<AllSettingsDetailedScreen> createState() => _AllSettingsDetailedScreenState();
}

class _AllSettingsDetailedScreenState extends State<AllSettingsDetailedScreen> {
  final TextEditingController _searchController = TextEditingController();
  bool _isSearching = false;

  final List<Map<String, dynamic>> _sections = [
    {
      'id': 'kyc',
      'title': 'International KYC Verification',
      'optionsCount': '10 steps',
      'subtitle': 'Verify identity, passport, passkey & biometric liveness',
      'icon': Icons.verified_user_rounded,
      'iconColor': const Color(0xFF38BDF8),
      'iconBg': const Color(0xFF0F1738),
      'tags': [
        'Verify Identity',
        'Email & Phone OTP',
        'Bot Verification (reCAPTCHA)',
        'Personal Details',
        'Document Upload (Passport/NID)',
        'Passkey Authentication',
        'Face Liveness Check',
        'KYC Status (Verified)',
        'KYC Settings & History',
        'Global Compliance (AML/GDPR)',
      ],
    },
    {
      'id': 'account',
      'title': 'Account & Profile',
      'optionsCount': '8 options',
      'subtitle': 'Personal information, profile, email, phone, password',
      'icon': Icons.person,
      'iconColor': const Color(0xFF3B82F6),
      'iconBg': const Color(0xFF1E3A8A),
      'tags': [
        'Personal info',
        'Profile & Username',
        'Email & Phone',
        'Password',
        'Verification',
        'Date of Birth',
        'Account Status',
        'Deactivate/Delete',
      ],
    },
    {
      'id': 'privacy',
      'title': 'Privacy',
      'optionsCount': '10 options',
      'subtitle': 'Control who can see and contact you',
      'icon': Icons.lock,
      'iconColor': const Color(0xFFA855F7),
      'iconBg': const Color(0xFF581C87),
      'tags': [
        'Who can see posts',
        'Who can contact you',
        'Friend requests',
        'Subscribers & subscribed',
        'Profile visibility',
        'Story privacy',
        'Blocking',
        'Restricted',
        'Activity visibility',
        'Tag & mention',
      ],
    },
    {
      'id': 'security',
      'title': 'Security',
      'optionsCount': '7 options',
      'subtitle': 'Keep your account safe',
      'icon': Icons.shield,
      'iconColor': const Color(0xFF10B981),
      'iconBg': const Color(0xFF064E3B),
      'tags': [
        'Two-factor auth',
        'Login alerts',
        'Login activity',
        'Active sessions',
        'Security checkup',
        'Recovery options',
        'Passkeys',
      ],
    },
    {
      'id': 'notifications',
      'title': 'Notifications',
      'optionsCount': '10 options',
      'subtitle': 'Manage alerts and updates',
      'icon': Icons.notifications,
      'iconColor': const Color(0xFFEC4899),
      'iconBg': const Color(0xFF831843),
      'tags': [
        'Push notifications',
        'Messages',
        'Friend requests',
        'Comments',
        'Groups',
        'Pages',
        'Live',
        'Marketplace',
        'Creator',
        'Email/SMS',
      ],
    },
    {
      'id': 'content',
      'title': 'Content Preferences',
      'optionsCount': '8 options',
      'subtitle': 'Feed, reels, video and more',
      'icon': Icons.tune,
      'iconColor': const Color(0xFFF97316),
      'iconBg': const Color(0xFF7C2D12),
      'tags': [
        'Feed',
        'Reels',
        'Video autoplay',
        'Sensitive content',
        'Hidden words',
        'Favorites',
        'Saved',
        'Memories',
      ],
    },
    {
      'id': 'monetization',
      'title': 'Monetization & Earnings',
      'optionsCount': '10 options',
      'subtitle': 'Grow and get paid',
      'icon': Icons.attach_money,
      'iconColor': const Color(0xFF10B981),
      'iconBg': const Color(0xFF065F46),
      'tags': [
        'Eligibility',
        'Earnings dashboard',
        'Payment account',
        'Payouts',
        'History',
        'Tax info',
        'Subscriptions',
        'Stars/Gifts',
        'Brand deals',
      ],
    },
    {
      'id': 'creator',
      'title': 'Creator Tools',
      'optionsCount': '9 options',
      'subtitle': 'Tools for creators and influencers',
      'icon': Icons.insights,
      'iconColor': const Color(0xFF8B5CF6),
      'iconBg': const Color(0xFF4C1D95),
      'tags': [
        'Professional dashboard',
        'Insights',
        'Audience',
        'Reels insights',
        'Live tools',
        'Content scheduling',
        'Copyright',
        'Partnerships',
      ],
    },
    {
      'id': 'groups',
      'title': 'Groups & Communities',
      'optionsCount': '8 options',
      'subtitle': 'Manage your groups and community',
      'icon': Icons.groups,
      'iconColor': const Color(0xFF0EA5E9),
      'iconBg': const Color(0xFF0C4A6E),
      'tags': [
        'Your groups',
        'Notifications',
        'Privacy',
        'Activity',
        'Admin tools',
        'Moderation',
        'Member requests',
        'Community',
      ],
    },
    {
      'id': 'pages',
      'title': 'Pages & Business',
      'optionsCount': '10 options',
      'subtitle': 'Manage your pages, ads and business',
      'icon': Icons.storefront,
      'iconColor': const Color(0xFFF43F5E),
      'iconBg': const Color(0xFF881337),
      'tags': [
        'Your Pages',
        'Page access',
        'Roles',
        'Notifications',
        'Business settings',
        'Ads Manager',
        'Ad payments',
        'Insights',
        'Shop',
      ],
    },
    {
      'id': 'location',
      'title': 'Location & Nearby',
      'optionsCount': '6 options',
      'subtitle': 'Location services and nearby features',
      'icon': Icons.location_on,
      'iconColor': const Color(0xFF14B8A6),
      'iconBg': const Color(0xFF134E4A),
      'tags': [
        'Location services',
        'Nearby friends',
        'Nearby content',
        'Location history',
        'Location sharing',
        'Recommendations',
      ],
    },
    {
      'id': 'marketplace',
      'title': 'Marketplace',
      'optionsCount': '7 options',
      'subtitle': 'Buy, sell and manage your listings',
      'icon': Icons.shopping_cart,
      'iconColor': const Color(0xFFF59E0B),
      'iconBg': const Color(0xFF78350F),
      'tags': [
        'Preferences',
        'Your listings',
        'Buying',
        'Selling',
        'Orders',
        'Payments',
        'Delivery',
      ],
    },
    {
      'id': 'messages',
      'title': 'Messages',
      'optionsCount': '8 options',
      'subtitle': 'Chat, calls and message privacy',
      'icon': Icons.chat,
      'iconColor': const Color(0xFF0284C7),
      'iconBg': const Color(0xFF082F49),
      'tags': [
        'Message requests',
        'Message privacy',
        'Read receipts',
        'Active status',
        'Chat themes',
        'Blocked contacts',
        'Calls',
        'Vanish',
      ],
    },
    {
      'id': 'accessibility',
      'title': 'Accessibility',
      'optionsCount': '6 options',
      'subtitle': 'Make your experience easier',
      'icon': Icons.accessibility_new,
      'iconColor': const Color(0xFF6366F1),
      'iconBg': const Color(0xFF312E81),
      'tags': [
        'Screen reader',
        'Text size',
        'Contrast',
        'Reduce motion',
        'Captions',
        'Voice controls',
      ],
    },
    {
      'id': 'activity',
      'title': 'Activity & Data',
      'optionsCount': '7 options',
      'subtitle': 'Your activity, data and connected apps',
      'icon': Icons.bar_chart,
      'iconColor': const Color(0xFF06B6D4),
      'iconBg': const Color(0xFF164E63),
      'tags': [
        'Activity log',
        'Search history',
        'Watch history',
        'Download data',
        'Data usage',
        'Connected apps',
        'Off-platform activity',
      ],
    },
    {
      'id': 'support',
      'title': 'Help & Support',
      'optionsCount': '6 options',
      'subtitle': 'Get help and report issues',
      'icon': Icons.support_agent,
      'iconColor': const Color(0xFFF43F5E),
      'iconBg': const Color(0xFF881337),
      'tags': [
        'Help Center',
        'Report a problem',
        'Report account/content',
        'Support Inbox',
        'Account status',
        'Safety Center',
      ],
    },
  ];

  @override
  void initState() {
    super.initState();
    if (widget.initialSearchQuery != null && widget.initialSearchQuery!.isNotEmpty) {
      _searchController.text = widget.initialSearchQuery!;
      _isSearching = true;
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _onSelectOption(String sectionTitle, String optionName) {
    final lowerSec = sectionTitle.toLowerCase();
    final lowerOpt = optionName.toLowerCase();
    Widget? destination;
    if (lowerSec.contains('kyc') || lowerOpt.contains('verify') || lowerOpt.contains('kyc') || lowerOpt.contains('passport')) {
      destination = const KycIntroLandingScreen();
    } else if (lowerSec.contains('security')) {
      destination = const AccountSecurityScreen();
    } else if (lowerOpt.contains('blocking') || lowerOpt.contains('blocked')) {
      destination = const BlockedUsersScreen();
    } else if (lowerOpt.contains('subscriber')) {
      destination = const FollowersFollowingScreen();
    } else if (lowerSec.contains('privacy')) {
      destination = const PrivacySettingsScreen();
    } else if (lowerSec.contains('notification')) {
      destination = const NotificationSettingsScreen();
    } else if (lowerSec.contains('account')) {
      destination = (lowerOpt.contains('deactivate') || lowerOpt.contains('delete') || lowerOpt.contains('ownership'))
          ? const DeactivateDeleteScreen()
          : const UserProfileScreen();
    } else if (lowerOpt.contains('activity log')) {
      destination = const ActivityLogScreen();
    } else if (lowerSec.contains('activity')) {
      destination = const DataStorageScreen();
    } else if (lowerSec.contains('creator') || lowerSec.contains('monetization')) {
      destination = lowerOpt.contains('insight') ? const PostReachScreen() : const CreatorDashboardScreen();
    } else if (lowerSec.contains('groups')) {
      destination = const GroupsScreen();
    } else if (lowerSec.contains('pages')) {
      destination = const PagesScreen();
    } else if (lowerSec.contains('marketplace')) {
      destination = const MarketPlaceShellScreen();
    } else if (lowerSec.contains('messages')) {
      destination = const SignalChatListScreen();
    } else if (lowerSec.contains('support')) {
      destination = const HelpSupportScreen();
    }
    if (destination != null) {
      Navigator.push(context, MaterialPageRoute(builder: (_) => destination!));
      return;
    }
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF0F172A),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.white24,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1E293B),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.settings, color: Color(0xFF38BDF8), size: 20),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          optionName,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          sectionTitle,
                          style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFF1E293B),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.white10),
                ),
                child: Text(
                  'Your "$optionName" settings and security preferences are active. You can customize and manage updates from here.',
                  style: const TextStyle(color: Colors.white70, fontSize: 13.5, height: 1.5),
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF2563EB),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  onPressed: () {
                    Navigator.pop(ctx);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        backgroundColor: const Color(0xFF2563EB),
                        content: Text('✅ $optionName settings saved successfully'),
                      ),
                    );
                  },
                  child: const Text('Save and Apply Changes', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final query = _searchController.text.trim().toLowerCase();
    final filteredSections = _sections.where((s) {
      if (query.isEmpty) return true;
      final titleMatch = (s['title'] as String).toLowerCase().contains(query);
      final subtitleMatch = (s['subtitle'] as String).toLowerCase().contains(query);
      final tags = (s['tags'] as List<String>);
      final tagsMatch = tags.any((t) => t.toLowerCase().contains(query));
      return titleMatch || subtitleMatch || tagsMatch;
    }).toList();

    return Scaffold(
      backgroundColor: const Color(0xFF060919), // Deep cosmic navy background
      appBar: AppBar(
        backgroundColor: const Color(0xFF0B1028),
        elevation: 0,
        leading: IconButton(
          tooltip: 'Back',
          icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white, size: 20),
          onPressed: () => Navigator.of(context).pop(),
        ),
        titleSpacing: 0,
        title: _isSearching
            ? TextField(
                controller: _searchController,
                autofocus: true,
                style: const TextStyle(color: Colors.white, fontSize: 16),
                decoration: const InputDecoration(
                  hintText: 'Search in All Settings...',
                  hintStyle: TextStyle(color: Colors.white38),
                  border: InputBorder.none,
                ),
                onChanged: (_) => setState(() {}),
              )
            : const Text(
                'All Settings',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  letterSpacing: -0.3,
                ),
              ),
        actions: [
          IconButton(
            icon: Icon(_isSearching ? Icons.close : Icons.search, color: Colors.white, size: 24),
            onPressed: () {
              setState(() {
                if (_isSearching) {
                  _searchController.clear();
                }
                _isSearching = !_isSearching;
              });
            },
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: filteredSections.isEmpty
          ? const Center(
              child: Text(
                'No settings found matching your search',
                style: TextStyle(color: Colors.white38, fontSize: 15),
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              itemCount: filteredSections.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final section = filteredSections[index];
                return _buildSectionCard(section);
              },
            ),
    );
  }

  Widget _buildSectionCard(Map<String, dynamic> section) {
    final title = section['title'] as String;
    final optionsCount = section['optionsCount'] as String;
    final subtitle = section['subtitle'] as String;
    final icon = section['icon'] as IconData;
    final iconColor = section['iconColor'] as Color;
    final iconBg = section['iconBg'] as Color;
    final tags = section['tags'] as List<String>;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF0F1738), // Cosmic card surface
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF1E2958), width: 1.1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.25),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Row: Icon + Title + Options Count + Chevron
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: iconBg,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: iconColor, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        color: Color(0xFF94A3B8),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    optionsCount,
                    style: const TextStyle(
                      color: Color(0xFF64748B),
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(width: 2),
                  const Icon(Icons.chevron_right, color: Color(0xFF64748B), size: 16),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Sub-options Chips / Tags
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: tags.map((tag) {
              return GestureDetector(
                onTap: () => _onSelectOption(title, tag),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4.5),
                  decoration: BoxDecoration(
                    color: const Color(0xFF18234D),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 4,
                        height: 4,
                        margin: const EdgeInsets.only(right: 6),
                        decoration: BoxDecoration(
                          color: iconColor.withValues(alpha: 0.7),
                          shape: BoxShape.circle,
                        ),
                      ),
                      Text(
                        tag,
                        style: const TextStyle(
                          color: Color(0xFFCBD5E1),
                          fontSize: 11.5,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}
