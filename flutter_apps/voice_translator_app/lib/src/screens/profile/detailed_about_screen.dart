import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app_state.dart';
import '../../models/user_profile_details.dart';
import 'edit_profile_screen.dart';
import 'contact_basic_info_screen.dart';
import 'social_links_screen.dart';

class DetailedAboutScreen extends StatefulWidget {
  final UserProfileDetails profile;
  final int initialTabIndex;
  final Function(UserProfileDetails updatedProfile)? onSaved;

  const DetailedAboutScreen({
    super.key,
    required this.profile,
    this.initialTabIndex = 0,
    this.onSaved,
  });

  @override
  State<DetailedAboutScreen> createState() => _DetailedAboutScreenState();
}

class _DetailedAboutScreenState extends State<DetailedAboutScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  late UserProfileDetails _profile;
  bool _isSearching = false;
  final TextEditingController _searchController = TextEditingController();

  final List<String> _tabs = [
    'Overview',
    'Work and education',
    'Places lived',
    'Contact and basic info',
    'Social links',
  ];

  @override
  void initState() {
    super.initState();
    _profile = widget.profile;
    _tabController = TabController(
      length: _tabs.length,
      vsync: this,
      initialIndex: widget.initialTabIndex,
    );
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _saveAndNotify() async {
    final appState = Provider.of<AppState>(context, listen: false);
    final token = appState.currentUser?.token;
    final userId = appState.currentUser?.userId ?? 'user';

    await _profile.saveLocally(userId);

    bool ok = true;
    if (token != null && token.isNotEmpty && !token.startsWith('demo-')) {
      ok = await appState.api.updateProfile(
        token,
        displayName: _profile.name,
        bio: _profile.bio,
        country: _profile.currentAddress,
        profession: _profile.profileCategory,
        company: _profile.work,
        skillsJson: jsonEncode(_profile.toExtraDataJson()),
        websiteUrl: _profile.website,
      );
    }

    if (ok) {
      widget.onSaved?.call(_profile);
    }
    if (mounted) {
      setState(() {});
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(ok ? 'Updated successfully! ✨' : 'Failed to sync profile updates. Saved locally.'),
          backgroundColor: ok ? const Color(0xFF10B981) : Colors.redAccent,
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  void _showFieldEditDialog({
    required String title,
    required String initialValue,
    required Function(String) onSave,
    String? hintText,
  }) {
    final controller = TextEditingController(text: initialValue);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 20,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    title,
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded, color: Color(0xFF64748B)),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                controller: controller,
                autofocus: true,
                decoration: InputDecoration(
                  hintText: hintText ?? 'Enter value',
                  filled: true,
                  fillColor: const Color(0xFFF8FAFC),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: Color(0xFF7C3AED), width: 1.5),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF7C3AED),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  onPressed: () {
                    final text = controller.text.trim();
                    if (text.isNotEmpty) {
                      onSave(text);
                      Navigator.pop(ctx);
                      _saveAndNotify();
                    }
                  },
                  child: const Text('Save Changes', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                ),
              ),
            ],
          ),
        );
      },
    ).whenComplete(() => Future<void>.delayed(const Duration(milliseconds: 350), controller.dispose));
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
          onPressed: () => Navigator.pop(context, _profile),
        ),
        title: _isSearching
            ? TextField(
                controller: _searchController,
                autofocus: true,
                style: const TextStyle(color: Color(0xFF0F172A), fontSize: 16),
                decoration: const InputDecoration(
                  hintText: 'Search About info...',
                  border: InputBorder.none,
                ),
                onChanged: (val) => setState(() {}),
              )
            : const Text(
                'About',
                style: TextStyle(color: Color(0xFF0F172A), fontSize: 18, fontWeight: FontWeight.bold),
              ),
        actions: [
          IconButton(
            icon: Icon(_isSearching ? Icons.close : Icons.search_rounded, color: const Color(0xFF0F172A), size: 22),
            onPressed: () {
              setState(() {
                _isSearching = !_isSearching;
                if (!_isSearching) {
                  _searchController.clear();
                }
              });
            },
          ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert_rounded, color: Color(0xFF0F172A)),
            onSelected: (val) async {
              if (val == 'edit') {
                final updated = await Navigator.push<UserProfileDetails>(
                  context,
                  MaterialPageRoute(
                    builder: (_) => EditProfileScreen(
                      profile: _profile,
                      onSaved: (p) => setState(() => _profile = p),
                    ),
                  ),
                );
                if (updated != null) setState(() => _profile = updated);
              }
            },
            itemBuilder: (ctx) => [
              const PopupMenuItem(
                value: 'edit',
                child: Row(
                  children: [
                    Icon(Icons.edit_note_rounded, color: Color(0xFF7C3AED), size: 20),
                    SizedBox(width: 10),
                    Text('Edit Profile'),
                  ],
                ),
              ),
            ],
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          labelColor: const Color(0xFF7C3AED),
          unselectedLabelColor: const Color(0xFF64748B),
          labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
          unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.w500, fontSize: 13),
          indicatorColor: const Color(0xFF7C3AED),
          indicatorWeight: 2.5,
          tabAlignment: TabAlignment.start,
          tabs: _tabs.map((t) => Tab(text: t)).toList(),
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        physics: const BouncingScrollPhysics(),
        children: [
          _buildOverviewTab(),
          _buildWorkEducationTab(),
          _buildPlacesLivedTab(),
          _buildContactInfoTab(),
          _buildSocialLinksTab(),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // TAB 0: OVERVIEW (Screen 5 from screenshots)
  // ---------------------------------------------------------------------------
  Widget _buildOverviewTab() {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Section: Personal information
          const Text('Personal information', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF0F172A))),
          const SizedBox(height: 8),

          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Column(
              children: [
                _buildInfoItem(
                  icon: Icons.person_rounded,
                  iconBgColor: const Color(0xFFEFF6FF),
                  iconColor: const Color(0xFF2563EB),
                  title: 'Name',
                  value: _profile.name,
                  onEdit: () {
                    _showFieldEditDialog(
                      title: 'Edit Name',
                      initialValue: _profile.name,
                      onSave: (val) => setState(() => _profile.name = val),
                    );
                  },
                ),
                _buildDivider(),
                _buildInfoItem(
                  icon: Icons.wc_rounded,
                  iconBgColor: const Color(0xFFF5F3FF),
                  iconColor: const Color(0xFF7C3AED),
                  title: 'Gender',
                  value: _profile.gender,
                  onEdit: () {
                    _showFieldEditDialog(
                      title: 'Edit Gender',
                      initialValue: _profile.gender,
                      onSave: (val) => setState(() => _profile.gender = val),
                    );
                  },
                ),
                _buildDivider(),
                _buildInfoItem(
                  icon: Icons.cake_rounded,
                  iconBgColor: const Color(0xFFEEF2FF),
                  iconColor: const Color(0xFF4F46E5),
                  title: 'Birthday',
                  value: _profile.birthday,
                  onEdit: () {
                    _showFieldEditDialog(
                      title: 'Edit Birthday',
                      initialValue: _profile.birthday,
                      onSave: (val) => setState(() => _profile.birthday = val),
                    );
                  },
                ),
                _buildDivider(),
                _buildInfoItem(
                  icon: Icons.favorite_rounded,
                  iconBgColor: const Color(0xFFFFF1F2),
                  iconColor: const Color(0xFFE11D48),
                  title: 'Relationship status',
                  value: _profile.relationshipStatus,
                  onEdit: () {
                    _showFieldEditDialog(
                      title: 'Edit Relationship Status',
                      initialValue: _profile.relationshipStatus,
                      onSave: (val) => setState(() => _profile.relationshipStatus = val),
                    );
                  },
                ),
                _buildDivider(),
                _buildInfoItem(
                  icon: Icons.school_rounded,
                  iconBgColor: const Color(0xFFF3E8FF),
                  iconColor: const Color(0xFFA855F7),
                  title: 'Profile category',
                  value: _profile.profileCategory,
                  actionLabel: 'View category',
                  onEdit: () {
                    _showFieldEditDialog(
                      title: 'Edit Profile Category',
                      initialValue: _profile.profileCategory,
                      onSave: (val) => setState(() => _profile.profileCategory = val),
                    );
                  },
                ),
                _buildDivider(),
                _buildInfoItem(
                  icon: Icons.work_rounded,
                  iconBgColor: const Color(0xFFEFF6FF),
                  iconColor: const Color(0xFF0284C7),
                  title: 'Work',
                  value: _profile.work,
                  onEdit: () {
                    _showFieldEditDialog(
                      title: 'Edit Work',
                      initialValue: _profile.work,
                      onSave: (val) => setState(() => _profile.work = val),
                    );
                  },
                ),
                _buildDivider(),
                _buildInfoItem(
                  icon: Icons.menu_book_rounded,
                  iconBgColor: const Color(0xFFF5F3FF),
                  iconColor: const Color(0xFF6366F1),
                  title: 'Education',
                  value: _profile.education,
                  onEdit: () {
                    _showFieldEditDialog(
                      title: 'Edit Education',
                      initialValue: _profile.education,
                      onSave: (val) => setState(() => _profile.education = val),
                    );
                  },
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          // Section: Location & address
          const Text('Location & address', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF0F172A))),
          const SizedBox(height: 8),

          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Column(
              children: [
                _buildInfoItem(
                  icon: Icons.home_rounded,
                  iconBgColor: const Color(0xFFD1FAE5),
                  iconColor: const Color(0xFF059669),
                  title: 'Current address',
                  value: _profile.currentAddress,
                  onEdit: () {
                    _showFieldEditDialog(
                      title: 'Edit Current Address',
                      initialValue: _profile.currentAddress,
                      onSave: (val) => setState(() => _profile.currentAddress = val),
                    );
                  },
                ),
                _buildDivider(),
                _buildInfoItem(
                  icon: Icons.location_on_rounded,
                  iconBgColor: const Color(0xFFFEF3C7),
                  iconColor: const Color(0xFFD97706),
                  title: 'Permanent address',
                  value: _profile.permanentAddress,
                  onEdit: () {
                    _showFieldEditDialog(
                      title: 'Edit Permanent Address',
                      initialValue: _profile.permanentAddress,
                      onSave: (val) => setState(() => _profile.permanentAddress = val),
                    );
                  },
                ),
                _buildDivider(),
                _buildInfoItem(
                  icon: Icons.location_city_rounded,
                  iconBgColor: const Color(0xFFF3E8FF),
                  iconColor: const Color(0xFFA855F7),
                  title: 'Forum live',
                  value: _profile.forumLive,
                  onEdit: () {
                    _showFieldEditDialog(
                      title: 'Edit Forum Live Location',
                      initialValue: _profile.forumLive,
                      onSave: (val) => setState(() => _profile.forumLive = val),
                    );
                  },
                ),
              ],
            ),
          ),

          const SizedBox(height: 30),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // TAB 1: WORK AND EDUCATION (Screen 7 from screenshots)
  // ---------------------------------------------------------------------------
  Widget _buildWorkEducationTab() {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Education Card
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: const BoxDecoration(color: Color(0xFFF3E8FF), shape: BoxShape.circle),
                      child: const Icon(Icons.school_rounded, color: Color(0xFF7C3AED), size: 22),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Education', style: TextStyle(fontSize: 12, color: Color(0xFF64748B), fontWeight: FontWeight.w500)),
                          const SizedBox(height: 2),
                          Text(_profile.education, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Color(0xFF0F172A))),
                          const SizedBox(height: 2),
                          Text(
                            _profile.educationDegree,
                            style: const TextStyle(fontSize: 12.5, color: Color(0xFF475569)),
                          ),
                          const SizedBox(height: 8),
                          InkWell(
                            onTap: () {
                              _showFieldEditDialog(
                                title: 'Edit Education Degree',
                                initialValue: _profile.educationDegree,
                                onSave: (val) => setState(() => _profile.educationDegree = val),
                              );
                            },
                            child: const Text('View details', style: TextStyle(fontSize: 12, color: Color(0xFF7C3AED), fontWeight: FontWeight.bold)),
                          ),
                        ],
                      ),
                    ),
                    _buildPillEditButton(() {
                      _showFieldEditDialog(
                        title: 'Edit University',
                        initialValue: _profile.education,
                        onSave: (val) => setState(() => _profile.education = val),
                      );
                    }),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 12),

          // Work Card
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: const BoxDecoration(color: Color(0xFFEFF6FF), shape: BoxShape.circle),
                  child: const Icon(Icons.work_rounded, color: Color(0xFF0284C7), size: 22),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Work', style: TextStyle(fontSize: 12, color: Color(0xFF64748B), fontWeight: FontWeight.w500)),
                      const SizedBox(height: 2),
                      Text(_profile.work, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Color(0xFF0F172A))),
                      const SizedBox(height: 4),
                      Text(
                        _profile.workNote,
                        style: const TextStyle(fontSize: 12.5, color: Color(0xFF475569), height: 1.4),
                      ),
                    ],
                  ),
                ),
                _buildPillEditButton(() {
                  _showFieldEditDialog(
                    title: 'Edit Work Status',
                    initialValue: _profile.work,
                    onSave: (val) => setState(() => _profile.work = val),
                  );
                }),
              ],
            ),
          ),

          const SizedBox(height: 12),

          // Profile category Card
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: const BoxDecoration(color: Color(0xFFFEF3C7), shape: BoxShape.circle),
                  child: const Icon(Icons.person_outline_rounded, color: Color(0xFFD97706), size: 22),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Profile category', style: TextStyle(fontSize: 12, color: Color(0xFF64748B), fontWeight: FontWeight.w500)),
                      const SizedBox(height: 2),
                      Text(
                        '${_profile.profileCategory} (Technology & Education)',
                        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
                      ),
                    ],
                  ),
                ),
                _buildPillEditButton(() {
                  _showFieldEditDialog(
                    title: 'Edit Profile Category',
                    initialValue: _profile.profileCategory,
                    onSave: (val) => setState(() => _profile.profileCategory = val),
                  );
                }),
              ],
            ),
          ),

          const SizedBox(height: 20),

          // Exact Inspirational Quote Banner from Screenshot 7
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFFEEF2FF), Color(0xFFF5F3FF)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0xFFC7D2FE)),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: const BoxDecoration(
                    color: Color(0xFF4F46E5),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.school_outlined, color: Colors.white, size: 24),
                ),
                const SizedBox(width: 14),
                const Expanded(
                  child: Text(
                    'Education is not the learning\nof facts, but the training of the mind\nto think.',
                    style: TextStyle(
                      fontSize: 12.5,
                      color: Color(0xFF312E81),
                      height: 1.45,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.favorite_border_rounded, color: Color(0xFF6366F1), size: 22),
                  onPressed: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Quote appreciated ❤️')),
                    );
                  },
                ),
              ],
            ),
          ),

          const SizedBox(height: 30),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // TAB 2: PLACES LIVED (Screen 6 from screenshots)
  // ---------------------------------------------------------------------------
  Widget _buildPlacesLivedTab() {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Column(
              children: [
                _buildLocationRow(
                  icon: Icons.location_on_rounded,
                  iconBgColor: const Color(0xFFEFF6FF),
                  iconColor: const Color(0xFF0284C7),
                  title: 'Current location',
                  location: _profile.currentAddress,
                  tag: '(For now)',
                  onEdit: () {
                    _showFieldEditDialog(
                      title: 'Edit Current Location',
                      initialValue: _profile.currentAddress,
                      onSave: (val) => setState(() => _profile.currentAddress = val),
                    );
                  },
                ),
                _buildDivider(),
                _buildLocationRow(
                  icon: Icons.home_rounded,
                  iconBgColor: const Color(0xFFFEF3C7),
                  iconColor: const Color(0xFFD97706),
                  title: 'Permanent location',
                  location: _profile.permanentAddress,
                  tag: '(Lifetime)',
                  onEdit: () {
                    _showFieldEditDialog(
                      title: 'Edit Permanent Location',
                      initialValue: _profile.permanentAddress,
                      onSave: (val) => setState(() => _profile.permanentAddress = val),
                    );
                  },
                ),
                _buildDivider(),
                _buildLocationRow(
                  icon: Icons.apartment_rounded,
                  iconBgColor: const Color(0xFFD1FAE5),
                  iconColor: const Color(0xFF059669),
                  title: 'Forum live',
                  location: _profile.forumLive,
                  tag: '(Where you stay)',
                  onEdit: () {
                    _showFieldEditDialog(
                      title: 'Edit Forum Live Location',
                      initialValue: _profile.forumLive,
                      onSave: (val) => setState(() => _profile.forumLive = val),
                    );
                  },
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          // Exact Graphic Quote Banner from Screenshot 6
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFFFAF5FF), Color(0xFFF3E8FF)],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: const Color(0xFFE9D5FF)),
            ),
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: const BoxDecoration(
                    color: Color(0xFF7C3AED),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.location_on_rounded, color: Colors.white, size: 22),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Different places, same me',
                  style: TextStyle(
                    fontStyle: FontStyle.italic,
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF581C87),
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'From one place to another,\nlife always teaches something new.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12.5,
                    color: Color(0xFF6B21A8),
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 30),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // TAB 3: CONTACT & BASIC INFO
  // ---------------------------------------------------------------------------
  Widget _buildContactInfoTab() {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Contact info', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF0F172A))),
          const SizedBox(height: 8),

          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Column(
              children: [
                _buildInfoItem(
                  icon: Icons.phone_rounded,
                  iconBgColor: const Color(0xFFEFF6FF),
                  iconColor: const Color(0xFF0284C7),
                  title: 'Phone',
                  value: _profile.phone,
                  onEdit: () {
                    _showFieldEditDialog(
                      title: 'Edit Phone',
                      initialValue: _profile.phone,
                      onSave: (val) => setState(() => _profile.phone = val),
                    );
                  },
                ),
                _buildDivider(),
                _buildInfoItem(
                  icon: Icons.mail_rounded,
                  iconBgColor: const Color(0xFFF3E8FF),
                  iconColor: const Color(0xFF7C3AED),
                  title: 'Email',
                  value: _profile.email,
                  onEdit: () {
                    _showFieldEditDialog(
                      title: 'Edit Email',
                      initialValue: _profile.email,
                      onSave: (val) => setState(() => _profile.email = val),
                    );
                  },
                ),
                _buildDivider(),
                _buildInfoItem(
                  icon: Icons.language_rounded,
                  iconBgColor: const Color(0xFFEEF2FF),
                  iconColor: const Color(0xFF4F46E5),
                  title: 'Website',
                  value: _profile.website,
                  onEdit: () {
                    _showFieldEditDialog(
                      title: 'Edit Website',
                      initialValue: _profile.website,
                      onSave: (val) => setState(() => _profile.website = val),
                    );
                  },
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          // Open Full Contact screen button
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                side: const BorderSide(color: Color(0xFF7C3AED)),
              ),
              icon: const Icon(Icons.open_in_new_rounded, color: Color(0xFF7C3AED), size: 18),
              label: const Text('Manage All Contact & Location Info', style: TextStyle(color: Color(0xFF7C3AED), fontWeight: FontWeight.bold)),
              onPressed: () async {
                final updated = await Navigator.push<UserProfileDetails>(
                  context,
                  MaterialPageRoute(
                    builder: (_) => ContactBasicInfoScreen(
                      profile: _profile,
                      onSaved: (p) => setState(() => _profile = p),
                    ),
                  ),
                );
                if (updated != null) setState(() => _profile = updated);
              },
            ),
          ),
          const SizedBox(height: 30),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // TAB 4: SOCIAL LINKS
  // ---------------------------------------------------------------------------
  Widget _buildSocialLinksTab() {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Column(
              children: _profile.socialLinks.entries.map((entry) {
                return Column(
                  children: [
                    _buildInfoItem(
                      icon: Icons.link_rounded,
                      iconBgColor: const Color(0xFFF5F3FF),
                      iconColor: const Color(0xFF7C3AED),
                      title: entry.key.toUpperCase(),
                      value: entry.value,
                      onEdit: () {
                        _showFieldEditDialog(
                          title: 'Edit ${entry.key} Link',
                          initialValue: entry.value,
                          onSave: (val) => setState(() => _profile.socialLinks[entry.key] = val),
                        );
                      },
                    ),
                    const Divider(height: 1, indent: 56, endIndent: 16, color: Color(0xFFF1F5F9)),
                  ],
                );
              }).toList(),
            ),
          ),

          const SizedBox(height: 20),

          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF7C3AED),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              icon: const Icon(Icons.link_rounded, size: 18),
              label: const Text('Manage Social Accounts', style: TextStyle(fontWeight: FontWeight.bold)),
              onPressed: () async {
                final updated = await Navigator.push<UserProfileDetails>(
                  context,
                  MaterialPageRoute(
                    builder: (_) => SocialLinksScreen(
                      profile: _profile,
                      onSaved: (p) => setState(() => _profile = p),
                    ),
                  ),
                );
                if (updated != null) setState(() => _profile = updated);
              },
            ),
          ),
          const SizedBox(height: 30),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // HELPER WIDGETS
  // ---------------------------------------------------------------------------
  bool _matchesSearch(String title, String value) {
    final query = _searchController.text.trim().toLowerCase();
    if (query.isEmpty) return true;
    return title.toLowerCase().contains(query) || value.toLowerCase().contains(query);
  }

  Widget _buildInfoItem({
    required IconData icon,
    required Color iconBgColor,
    required Color iconColor,
    required String title,
    required String value,
    String? actionLabel,
    required VoidCallback onEdit,
  }) {
    if (!_matchesSearch(title, value)) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: iconBgColor, shape: BoxShape.circle),
            child: Icon(icon, color: iconColor, size: 18),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontSize: 11.5, color: Color(0xFF64748B), fontWeight: FontWeight.w500)),
                const SizedBox(height: 2),
                Text(value, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.bold, color: Color(0xFF0F172A))),
              ],
            ),
          ),
          _buildPillEditButton(onEdit, label: actionLabel ?? 'Edit'),
        ],
      ),
    );
  }

  Widget _buildLocationRow({
    required IconData icon,
    required Color iconBgColor,
    required Color iconColor,
    required String title,
    required String location,
    required String tag,
    required VoidCallback onEdit,
  }) {
    if (!_matchesSearch(title, '$location $tag')) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: iconBgColor, shape: BoxShape.circle),
            child: Icon(icon, color: iconColor, size: 18),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontSize: 11.5, color: Color(0xFF64748B), fontWeight: FontWeight.w500)),
                const SizedBox(height: 2),
                Text(location, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.bold, color: Color(0xFF0F172A))),
                const SizedBox(height: 1),
                Text(tag, style: const TextStyle(fontSize: 11, color: Color(0xFF94A3B8))),
              ],
            ),
          ),
          _buildPillEditButton(onEdit),
        ],
      ),
    );
  }

  Widget _buildPillEditButton(VoidCallback onTap, {String label = 'Edit'}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: const Color(0xFFF1F5F9),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFE2E8F0)),
        ),
        child: Text(
          label,
          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF2563EB)),
        ),
      ),
    );
  }

  Widget _buildDivider() {
    return const Divider(height: 1, indent: 56, endIndent: 16, color: Color(0xFFF1F5F9));
  }
}
