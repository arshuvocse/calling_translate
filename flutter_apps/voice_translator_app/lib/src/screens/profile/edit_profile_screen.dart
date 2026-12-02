import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app_state.dart';
import '../../config.dart';
import '../../models/user_profile_details.dart';
import '../../services/platform_audio_bridge.dart';
import 'contact_basic_info_screen.dart';
import 'social_links_screen.dart';

class EditProfileScreen extends StatefulWidget {
  final UserProfileDetails profile;
  final Function(UserProfileDetails updatedProfile)? onSaved;

  const EditProfileScreen({
    super.key,
    required this.profile,
    this.onSaved,
  });

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  late UserProfileDetails _profile;
  bool _isSaving = false;

  final List<String> _genders = ['Female', 'Male', 'Custom', 'Prefer not to say'];
  final List<String> _relationshipStatuses = [
    'Single',
    'In a relationship',
    'Engaged',
    'Married',
    'In a civil partnership',
    'In an open relationship',
    'It\'s complicated',
    'Separated',
    'Divorced',
    'Widowed'
  ];
  final List<String> _categories = [
    'Student',
    'Software Engineer',
    'Creator / Influencer',
    'Doctor',
    'Photographer',
    'Artist',
    'Entrepreneur',
    'Educator',
    'Journalist',
    'Musician',
    'Business Person'
  ];

  @override
  void initState() {
    super.initState();
    _profile = widget.profile;
  }

  Future<void> _saveAndNotify() async {
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _isSaving = true);
    final appState = Provider.of<AppState>(context, listen: false);
    final token = appState.currentUser?.token;
    final userId = appState.currentUser?.userId ?? 'user';

    await _profile.saveLocally(userId);
    await appState.updateCurrentUserProfile(
      displayName: _profile.name,
      avatarUrl: _profile.avatarUrl,
    );

    bool apiOk = true;
    if (token != null && token.isNotEmpty && !token.startsWith('demo-')) {
      apiOk = await appState.api.updateProfile(
        token,
        displayName: _profile.name,
        bio: _profile.bio,
        country: _profile.currentAddress,
        avatarUrl: _profile.avatarUrl,
        coverPhotoUrl: _profile.coverPhotoUrl,
        profession: _profile.profileCategory,
        company: _profile.work,
        skillsJson: jsonEncode(_profile.toExtraDataJson()),
        websiteUrl: _profile.website,
      );
    }

    widget.onSaved?.call(_profile);
    if (mounted) {
      setState(() => _isSaving = false);
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            apiOk
                ? 'Profile updated successfully! ✨'
                : 'Saved locally, but failed to sync with server. Please try again.',
          ),
          backgroundColor: apiOk ? const Color(0xFF10B981) : const Color(0xFFEF4444),
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  Future<void> _pickAndUploadImage({required bool isCover}) async {
    final messenger = ScaffoldMessenger.of(context);
    final token = Provider.of<AppState>(context, listen: false).currentUser?.token ?? '';
    setState(() => _isSaving = true);
    final picked = await PlatformAudioBridge.pickAndUploadMediaFile(
      uploadUrl: AppConfig.api('/api/media/upload').toString(),
      token: token,
      accept: 'image/*',
    );
    if (!mounted) return;
    setState(() => _isSaving = false);
    if (picked != null && picked.dataUrl.isNotEmpty) {
      setState(() {
        if (isCover) {
          _profile.coverPhotoUrl = picked.dataUrl;
        } else {
          _profile.avatarUrl = picked.dataUrl;
        }
      });
      await _saveAndNotify();
    } else {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Could not upload image from gallery. Please try again.'),
          backgroundColor: Color(0xFFEF4444),
        ),
      );
    }
  }

  void _showPhotoOptions({required bool isCover}) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.photo_library_rounded, color: Color(0xFF2563EB)),
                title: Text(
                  isCover ? 'Choose Cover Photo from Gallery' : 'Choose Profile Photo from Gallery',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                onTap: () {
                  Navigator.pop(ctx);
                  _pickAndUploadImage(isCover: isCover);
                },
              ),
              ListTile(
                leading: const Icon(Icons.link_rounded, color: Color(0xFF7C3AED)),
                title: Text(isCover ? 'Paste Cover Photo URL' : 'Paste Profile Picture URL'),
                onTap: () {
                  Navigator.pop(ctx);
                  _showTextEditDialog(
                    title: isCover ? 'Update Cover Photo URL' : 'Update Profile Picture URL',
                    initialValue: isCover ? _profile.coverPhotoUrl : _profile.avatarUrl,
                    hintText: 'https://...',
                    onSave: (val) {
                      setState(() {
                        if (isCover) {
                          _profile.coverPhotoUrl = val;
                        } else {
                          _profile.avatarUrl = val;
                        }
                      });
                    },
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showTextEditDialog({
    required String title,
    required String initialValue,
    required Function(String) onSave,
    String? hintText,
    int maxLines = 1,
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
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF0F172A),
                    ),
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
                maxLines: maxLines,
                autofocus: true,
                decoration: InputDecoration(
                  hintText: hintText ?? 'Enter value',
                  filled: true,
                  fillColor: const Color(0xFFF8FAFC),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                  ),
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
                  child: const Text('Save', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                ),
              ),
            ],
          ),
        );
      },
    ).whenComplete(() => controller.dispose());
  }

  void _showSelectionDialog({
    required String title,
    required List<String> options,
    required String selectedValue,
    required Function(String) onSelected,
  }) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 12),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(2)),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  title,
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
                ),
              ),
              const Divider(height: 1),
              Expanded(
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: options.length,
                  itemBuilder: (context, index) {
                    final item = options[index];
                    final isSelected = item.toLowerCase() == selectedValue.toLowerCase();
                    return ListTile(
                      title: Text(
                        item,
                        style: TextStyle(
                          color: isSelected ? const Color(0xFF7C3AED) : const Color(0xFF0F172A),
                          fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                        ),
                      ),
                      trailing: isSelected ? const Icon(Icons.check_circle_rounded, color: Color(0xFF7C3AED)) : null,
                      onTap: () {
                        onSelected(item);
                        Navigator.pop(ctx);
                        _saveAndNotify();
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showDatePickerDialog() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime(2000, 1, 12),
      firstDate: DateTime(1940),
      lastDate: now,
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: Color(0xFF7C3AED),
              onPrimary: Colors.white,
              onSurface: Color(0xFF0F172A),
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      final months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
      final formatted = '${picked.day} ${months[picked.month - 1]} ${picked.year}';
      setState(() {
        _profile.birthday = formatted;
      });
      _saveAndNotify();
    }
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
        title: const Text(
          'Edit profile',
          style: TextStyle(color: Color(0xFF0F172A), fontSize: 18, fontWeight: FontWeight.bold),
        ),
        actions: [
          if (_isSaving)
            const Center(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 16),
                child: SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF7C3AED))),
              ),
            ),
        ],
      ),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Cover Photo Banner + Overlapping Profile Avatar
            Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.bottomCenter,
              children: [
                GestureDetector(
                  onTap: () => _showPhotoOptions(isCover: true),
                  child: Container(
                    height: 150,
                    width: double.infinity,
                    margin: const EdgeInsets.only(bottom: 48),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(18),
                      color: const Color(0xFF1E293B),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(18),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          if (_profile.coverPhotoUrl.isNotEmpty)
                            Image.network(
                              _profile.coverPhotoUrl,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => const Center(
                                child: Icon(Icons.panorama_rounded, size: 48, color: Colors.white38),
                              ),
                            ),
                          Positioned(
                            top: 10,
                            right: 10,
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                              decoration: BoxDecoration(
                                color: Colors.black54,
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.camera_alt_rounded, color: Colors.white, size: 14),
                                  SizedBox(width: 5),
                                  Text(
                                    'Change Cover',
                                    style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                Positioned(
                  bottom: 0,
                  child: GestureDetector(
                    onTap: () => _showPhotoOptions(isCover: false),
                    child: Stack(
                      alignment: Alignment.bottomRight,
                      children: [
                        Container(
                          width: 100,
                          height: 100,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.white,
                            border: Border.all(color: Colors.white, width: 3),
                            boxShadow: [
                              BoxShadow(color: Colors.black.withValues(alpha: 0.12), blurRadius: 10, offset: const Offset(0, 4)),
                            ],
                          ),
                          child: ClipOval(
                            child: Image.network(
                              _profile.avatarUrl,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => const Icon(Icons.person, size: 60, color: Color(0xFF94A3B8)),
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: const Color(0xFF0284C7),
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 2),
                          ),
                          child: const Icon(Icons.camera_alt_rounded, color: Colors.white, size: 16),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 24),

            // SECTION 1: Basic info
            const Text(
              'Basic info',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
            ),
            const SizedBox(height: 8),

            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Column(
                children: [
                  _buildEditRow(
                    icon: Icons.person_rounded,
                    iconBgColor: const Color(0xFFEFF6FF),
                    iconColor: const Color(0xFF2563EB),
                    title: 'Name',
                    value: _profile.name,
                    onTap: () {
                      _showTextEditDialog(
                        title: 'Edit Name',
                        initialValue: _profile.name,
                        onSave: (val) => setState(() => _profile.name = val),
                      );
                    },
                  ),
                  _buildDivider(),
                  _buildEditRow(
                    icon: Icons.short_text_rounded,
                    iconBgColor: const Color(0xFFECFDF5),
                    iconColor: const Color(0xFF10B981),
                    title: 'Bio',
                    value: _profile.bio.isNotEmpty ? _profile.bio : 'Add a short bio',
                    onTap: () {
                      _showTextEditDialog(
                        title: 'Edit Bio',
                        initialValue: _profile.bio,
                        hintText: 'Tell people about yourself...',
                        maxLines: 3,
                        onSave: (val) => setState(() => _profile.bio = val),
                      );
                    },
                  ),
                  _buildDivider(),
                  _buildEditRow(
                    icon: Icons.wc_rounded,
                    iconBgColor: const Color(0xFFF5F3FF),
                    iconColor: const Color(0xFF7C3AED),
                    title: 'Gender',
                    value: _profile.gender,
                    onTap: () {
                      _showSelectionDialog(
                        title: 'Select Gender',
                        options: _genders,
                        selectedValue: _profile.gender,
                        onSelected: (val) => setState(() => _profile.gender = val),
                      );
                    },
                  ),
                  _buildDivider(),
                  _buildEditRow(
                    icon: Icons.cake_rounded,
                    iconBgColor: const Color(0xFFEEF2FF),
                    iconColor: const Color(0xFF4F46E5),
                    title: 'Birthday',
                    value: _profile.birthday,
                    onTap: _showDatePickerDialog,
                  ),
                  _buildDivider(),
                  _buildEditRow(
                    icon: Icons.favorite_rounded,
                    iconBgColor: const Color(0xFFFFF1F2),
                    iconColor: const Color(0xFFE11D48),
                    title: 'Relationship status',
                    value: _profile.relationshipStatus,
                    onTap: () {
                      _showSelectionDialog(
                        title: 'Select Relationship Status',
                        options: _relationshipStatuses,
                        selectedValue: _profile.relationshipStatus,
                        onSelected: (val) => setState(() => _profile.relationshipStatus = val),
                      );
                    },
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // SECTION 2: Work and education
            const Text(
              'Work and education',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
            ),
            const SizedBox(height: 8),

            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Column(
                children: [
                  _buildEditRow(
                    icon: Icons.school_rounded,
                    iconBgColor: const Color(0xFFF3E8FF),
                    iconColor: const Color(0xFFA855F7),
                    title: 'Profile category',
                    value: _profile.profileCategory,
                    onTap: () {
                      _showSelectionDialog(
                        title: 'Select Profile Category',
                        options: _categories,
                        selectedValue: _profile.profileCategory,
                        onSelected: (val) => setState(() => _profile.profileCategory = val),
                      );
                    },
                  ),
                  _buildDivider(),
                  _buildEditRow(
                    icon: Icons.work_rounded,
                    iconBgColor: const Color(0xFFEFF6FF),
                    iconColor: const Color(0xFF0284C7),
                    title: 'Work',
                    value: _profile.work,
                    onTap: () {
                      _showTextEditDialog(
                        title: 'Edit Work & Occupation',
                        initialValue: _profile.work,
                        hintText: 'e.g. Not working, or Software Engineer at Google',
                        onSave: (val) => setState(() => _profile.work = val),
                      );
                    },
                  ),
                  _buildDivider(),
                  _buildEditRow(
                    icon: Icons.menu_book_rounded,
                    iconBgColor: const Color(0xFFF5F3FF),
                    iconColor: const Color(0xFF6366F1),
                    title: 'Education',
                    value: _profile.education,
                    onTap: () {
                      _showTextEditDialog(
                        title: 'Edit Education',
                        initialValue: _profile.education,
                        hintText: 'e.g. Dhaka University (Computer Science)',
                        onSave: (val) => setState(() => _profile.education = val),
                      );
                    },
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // Additional Navigation: Contact Info & Social Links
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Column(
                children: [
                  ListTile(
                    leading: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: const BoxDecoration(
                        color: Color(0xFFEFF6FF),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.contacts_rounded, color: Color(0xFF2563EB), size: 20),
                    ),
                    title: const Text('Contact and basic info', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                    subtitle: const Text('Phone, address, email & places lived', style: TextStyle(fontSize: 12, color: Color(0xFF64748B))),
                    trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 14, color: Color(0xFF94A3B8)),
                    onTap: () async {
                      final updated = await Navigator.push<UserProfileDetails>(
                        context,
                        MaterialPageRoute(
                          builder: (_) => ContactBasicInfoScreen(
                            profile: _profile,
                            onSaved: (p) => setState(() => _profile = p),
                          ),
                        ),
                      );
                      if (updated != null) {
                        setState(() => _profile = updated);
                      }
                    },
                  ),
                  const Divider(height: 1, indent: 56),
                  ListTile(
                    leading: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: const BoxDecoration(
                        color: Color(0xFFF3E8FF),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.link_rounded, color: Color(0xFF7C3AED), size: 20),
                    ),
                    title: const Text('Social links', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                    subtitle: const Text('Facebook, Instagram, YouTube, X, etc.', style: TextStyle(fontSize: 12, color: Color(0xFF64748B))),
                    trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 14, color: Color(0xFF94A3B8)),
                    onTap: () async {
                      final updated = await Navigator.push<UserProfileDetails>(
                        context,
                        MaterialPageRoute(
                          builder: (_) => SocialLinksScreen(
                            profile: _profile,
                            onSaved: (p) => setState(() => _profile = p),
                          ),
                        ),
                      );
                      if (updated != null) {
                        setState(() => _profile = updated);
                      }
                    },
                  ),
                ],
              ),
            ),

            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _buildEditRow({
    required IconData icon,
    required Color iconBgColor,
    required Color iconColor,
    required String title,
    required String value,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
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
                  Text(
                    title,
                    style: const TextStyle(fontSize: 11.5, color: Color(0xFF64748B), fontWeight: FontWeight.w500),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    value,
                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: Color(0xFF94A3B8), size: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildDivider() {
    return const Divider(height: 1, indent: 56, endIndent: 16, color: Color(0xFFF1F5F9));
  }
}
