import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app_state.dart';
import '../../models/user_profile_details.dart';

class SocialLinksScreen extends StatefulWidget {
  final UserProfileDetails profile;
  final Function(UserProfileDetails updatedProfile)? onSaved;

  const SocialLinksScreen({
    super.key,
    required this.profile,
    this.onSaved,
  });

  @override
  State<SocialLinksScreen> createState() => _SocialLinksScreenState();
}

class _SocialLinksScreenState extends State<SocialLinksScreen> {
  late UserProfileDetails _profile;
  bool _isSaving = false;

  final List<Map<String, dynamic>> _platforms = [
    {
      'key': 'facebook',
      'name': 'Facebook',
      'defaultHandle': 'facebook.com/yourname',
      'icon': Icons.facebook,
      'color': Color(0xFF1877F2),
      'bgColor': Color(0xFFE7F3FF),
    },
    {
      'key': 'instagram',
      'name': 'Instagram',
      'defaultHandle': 'instagram.com/yourname',
      'icon': Icons.camera_alt_rounded,
      'color': Color(0xFFE1306C),
      'bgColor': Color(0xFFFDE8E8),
    },
    {
      'key': 'youtube',
      'name': 'YouTube',
      'defaultHandle': 'youtube.com/@yourname',
      'icon': Icons.play_circle_fill_rounded,
      'color': Color(0xFFFF0000),
      'bgColor': Color(0xFFFFEBEB),
    },
    {
      'key': 'tiktok',
      'name': 'TikTok',
      'defaultHandle': 'tiktok.com/@yourname',
      'icon': Icons.music_note_rounded,
      'color': Color(0xFF000000),
      'bgColor': Color(0xFFF1F5F9),
    },
    {
      'key': 'linkedin',
      'name': 'LinkedIn',
      'defaultHandle': 'linkedin.com/in/yourname',
      'icon': Icons.business_rounded,
      'color': Color(0xFF0A66C2),
      'bgColor': Color(0xFFE8F4FD),
    },
    {
      'key': 'twitter',
      'name': 'X (Twitter)',
      'defaultHandle': 'x.com/yourname',
      'icon': Icons.alternate_email_rounded,
      'color': Color(0xFF0F172A),
      'bgColor': Color(0xFFF1F5F9),
    },
    {
      'key': 'pinterest',
      'name': 'Pinterest',
      'defaultHandle': 'pinterest.com/yourname',
      'icon': Icons.pin_drop_rounded,
      'color': Color(0xFFBD081C),
      'bgColor': Color(0xFFFEE8E8),
    },
    {
      'key': 'telegram',
      'name': 'Telegram',
      'defaultHandle': 't.me/yourname',
      'icon': Icons.send_rounded,
      'color': Color(0xFF229ED9),
      'bgColor': Color(0xFFE6F5FC),
    },
    {
      'key': 'whatsapp',
      'name': 'WhatsApp',
      'defaultHandle': 'wa.me/yournumber',
      'icon': Icons.chat_rounded,
      'color': Color(0xFF25D366),
      'bgColor': Color(0xFFE7F9EE),
    },
    {
      'key': 'website',
      'name': 'Website',
      'defaultHandle': 'www.yourwebsite.com',
      'icon': Icons.language_rounded,
      'color': Color(0xFF0284C7),
      'bgColor': Color(0xFFE0F2FE),
    },
  ];

  @override
  void initState() {
    super.initState();
    _profile = widget.profile;
  }

  Future<void> _saveAndNotify() async {
    setState(() => _isSaving = true);
    final appState = Provider.of<AppState>(context, listen: false);
    final token = appState.currentUser?.token;
    final userId = appState.currentUser?.userId ?? 'user';

    await _profile.saveLocally(userId);

    bool ok = true;
    if (token != null && token.isNotEmpty && !token.startsWith('demo-')) {
      ok = await appState.api.updateProfile(
        token,
        socialLinksJson: jsonEncode(_profile.socialLinks),
      );
    }

    if (ok) {
      widget.onSaved?.call(_profile);
    }
    if (mounted) {
      setState(() => _isSaving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(ok ? 'Social links saved! 🔗' : 'Failed to sync social links. Saved locally.'),
          backgroundColor: ok ? const Color(0xFF10B981) : Colors.redAccent,
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  void _showEditSocialLinkDialog(String key, String platformName, String currentVal) {
    final controller = TextEditingController(text: currentVal);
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
                    'Edit $platformName Link',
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
                  hintText: 'Enter $platformName URL or handle',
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
                      setState(() {
                        _profile.socialLinks[key] = text;
                      });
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

  void _showAddCustomLinkDialog() {
    final nameController = TextEditingController();
    final urlController = TextEditingController();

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
                  const Text(
                    'Add Social Link',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded, color: Color(0xFF64748B)),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                controller: nameController,
                decoration: InputDecoration(
                  labelText: 'Platform Name',
                  hintText: 'e.g. GitHub, Discord, Twitch',
                  filled: true,
                  fillColor: const Color(0xFFF8FAFC),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: urlController,
                decoration: InputDecoration(
                  labelText: 'URL or Username',
                  hintText: 'e.g. github.com/username',
                  filled: true,
                  fillColor: const Color(0xFFF8FAFC),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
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
                    final name = nameController.text.trim().toLowerCase();
                    final url = urlController.text.trim();
                    if (name.isNotEmpty && url.isNotEmpty) {
                      setState(() {
                        _profile.socialLinks[name] = url;
                      });
                      Navigator.pop(ctx);
                      _saveAndNotify();
                    }
                  },
                  child: const Text('Add Link', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                ),
              ),
            ],
          ),
        );
      },
    ).whenComplete(() {
      nameController.dispose();
      urlController.dispose();
    });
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
          'Social links',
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
          children: [
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Column(
                children: List.generate(_platforms.length, (index) {
                  final p = _platforms[index];
                  final key = p['key'] as String;
                  final name = p['name'] as String;
                  final defaultHandle = p['defaultHandle'] as String;
                  final icon = p['icon'] as IconData;
                  final color = p['color'] as Color;
                  final bgColor = p['bgColor'] as Color;

                  final currentHandle = _profile.socialLinks[key] ?? defaultHandle;

                  return Column(
                    children: [
                      InkWell(
                        onTap: () => _showEditSocialLinkDialog(key, name, currentHandle),
                        borderRadius: BorderRadius.vertical(
                          top: index == 0 ? const Radius.circular(20) : Radius.zero,
                          bottom: index == _platforms.length - 1 ? const Radius.circular(20) : Radius.zero,
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                          child: Row(
                            children: [
                              Container(
                                width: 36,
                                height: 36,
                                decoration: BoxDecoration(
                                  color: bgColor,
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(icon, color: color, size: 20),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      name,
                                      style: const TextStyle(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.bold,
                                        color: Color(0xFF0F172A),
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      currentHandle,
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: Color(0xFF64748B),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const Icon(Icons.chevron_right_rounded, color: Color(0xFF94A3B8), size: 20),
                            ],
                          ),
                        ),
                      ),
                      if (index < _platforms.length - 1)
                        const Divider(height: 1, indent: 64, endIndent: 16, color: Color(0xFFF1F5F9)),
                    ],
                  );
                }),
              ),
            ),

            const SizedBox(height: 20),

            // + Add social link Button matching Screenshot
            SizedBox(
              width: double.infinity,
              height: 48,
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  backgroundColor: const Color(0xFFF5F3FF),
                  side: const BorderSide(color: Color(0xFF7C3AED), width: 1.2),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
                onPressed: _showAddCustomLinkDialog,
                icon: const Icon(Icons.add, color: Color(0xFF7C3AED), size: 20),
                label: const Text(
                  'Add social link',
                  style: TextStyle(
                    color: Color(0xFF7C3AED),
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
              ),
            ),

            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }
}
