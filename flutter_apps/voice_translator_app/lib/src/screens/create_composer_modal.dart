import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../api_client.dart';
import '../app_state.dart';
import '../config.dart';
import '../services/platform_audio_bridge.dart';
import '../theme/app_theme.dart';
import 'hd_camera_screen.dart';
import 'live_stream_broadcast_screen.dart';
import 'upload_create_video_screen.dart';
import 'live_ai_voice_translator_screen.dart';
import 'voice_room_screen.dart';
import 'video_room_screen.dart';
import 'create_unified_post_screen.dart';

class CreateComposerModal extends StatefulWidget {
  const CreateComposerModal({super.key, this.onContentCreated});

  final VoidCallback? onContentCreated;

  static void show(BuildContext context, {VoidCallback? onContentCreated}) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => CreateComposerModal(onContentCreated: onContentCreated),
    );
  }

  @override
  State<CreateComposerModal> createState() => _CreateComposerModalState();
}

class _CreateComposerModalState extends State<CreateComposerModal> {
  final ApiClient _api = ApiClient();

  // Mode: null means Screen #2 (Create Options list), 'Post' means writing a post
  String? _activeComposerMode;

  final TextEditingController _contentController = TextEditingController();
  final TextEditingController _pollOption1 = TextEditingController();
  final TextEditingController _pollOption2 = TextEditingController();
  final TextEditingController _locationController = TextEditingController();

  String _selectedFilter = 'Original';
  String _selectedPrivacy = 'Public';
  String? _attachedImageUrl;
  bool _isPublishing = false;

  final List<String> _filters = ['Original', 'Vintage', 'Warm', 'Cool', 'Cinema', 'Black & White', 'Bright', 'Contrast'];

  @override
  void dispose() {
    _contentController.dispose();
    _pollOption1.dispose();
    _pollOption2.dispose();
    _locationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 16,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      decoration: const BoxDecoration(
        color: AppTheme.cosmicCardBg,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SingleChildScrollView(
        child: _activeComposerMode == 'Post'
            ? _buildPostComposerView(context)
            : _buildCreateOptionsView(context),
      ),
    );
  }

  /// Screen #2: Create Options list matching UI design
  Widget _buildCreateOptionsView(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Center(
          child: Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(2)),
          ),
        ),
        const SizedBox(height: 14),

        // Header: Create & Close icon
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Create',
              style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
            ),
            IconButton(
              icon: const Icon(Icons.close, color: Colors.white70, size: 22),
              onPressed: () => Navigator.pop(context),
            ),
          ],
        ),
        const SizedBox(height: 10),
        // 0. Live AI Voice Translate & Call
        _buildOptionItem(
          icon: Icons.record_voice_over_rounded,
          iconColor: const Color(0xFF06B6D4),
          iconBgColor: const Color(0xFF083344),
          title: 'Live AI Voice Call & Interpreter',
          subtitle: 'Real-time speech-to-speech translated calls',
          onTap: () {
            Navigator.pop(context);
            Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const LiveAiVoiceTranslatorScreen()),
            );
          },
        ),

        // 0b. AI Voice Room
        _buildOptionItem(
          icon: Icons.graphic_eq,
          iconColor: const Color(0xFF10B981),
          iconBgColor: const Color(0xFF0F3B32),
          title: 'Create AI Voice Room',
          subtitle: 'Multi-user audio room with speech translation',
          onTap: () {
            Navigator.pop(context);
            Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const VoiceRoomScreen()),
            );
          },
        ),

        // 0c. AI Video Conference Room
        _buildOptionItem(
          icon: Icons.videocam,
          iconColor: const Color(0xFFF59E0B),
          iconBgColor: const Color(0xFF3B2506),
          title: 'AI Video Conference Room',
          subtitle: 'Multi-party video call with live subtitles',
          onTap: () {
            Navigator.pop(context);
            Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const VideoRoomScreen()),
            );
          },
        ),

        // 1. Post (Normal Post with Filters / Polls)
        _buildOptionItem(
          icon: Icons.edit_note,
          iconColor: const Color(0xFF9D4EDD),
          iconBgColor: const Color(0xFF24143D),
          title: 'Normal Post',
          subtitle: 'Write thoughts, attach photos, or create polls',
          onTap: () async {
            final nav = Navigator.of(context);
            final cb = widget.onContentCreated;
            nav.pop();
            final created = await nav.push<bool>(
              MaterialPageRoute(
                builder: (_) => const CreateUnifiedPostScreen(initialTabIndex: 0),
              ),
            );
            if (created == true) cb?.call();
          },
        ),

        // 2. Video Post (YouTube style with Thumbnail & Drama Episode)
        _buildOptionItem(
          icon: Icons.video_call_rounded,
          iconColor: const Color(0xFFFF4D6D),
          iconBgColor: const Color(0xFF401222),
          title: 'Video Post (Custom Thumbnail)',
          subtitle: 'Upload series drama, episodes & YouTube-style videos',
          onTap: () async {
            final nav = Navigator.of(context);
            final cb = widget.onContentCreated;
            nav.pop();
            final created = await nav.push<bool>(
              MaterialPageRoute(
                builder: (_) => const CreateUnifiedPostScreen(initialTabIndex: 1),
              ),
            );
            if (created == true) cb?.call();
          },
        ),

        // 4. Quick Video (Short video 15-90 sec)
        _buildOptionItem(
          icon: Icons.bolt,
          iconColor: const Color(0xFFFFB703),
          iconBgColor: const Color(0xFF422E06),
          title: 'Quick Video',
          subtitle: 'Short video (15-90 sec)',
          onTap: () async {
            final nav = Navigator.of(context);
            final cb = widget.onContentCreated;
            nav.pop();
            // Open HD Camera with live filters in VIDEO mode (max 90 sec)
            final result = await nav.push<Map<String, dynamic>>(
              MaterialPageRoute(
                builder: (_) => const HdCameraScreen(
                  initialCaptureMode: 'VIDEO',
                  maxVideoDurationSeconds: 90,
                ),
              ),
            );

            if (result != null) {
              final created = await nav.push<bool>(
                MaterialPageRoute(
                  builder: (_) => UploadCreateVideoScreen(
                    initialVideoType: 'Quick',
                    recordedVideoUrl: result['url']?.toString(),
                    initialThumbnailUrl: result['thumbnail']?.toString(),
                    activeFilter: result['filter']?.toString(),
                  ),
                ),
              );
              if (created == true) cb?.call();
            }
          },
        ),

        // 5. Full Video (Long video 10 min+)
        _buildOptionItem(
          icon: Icons.movie_outlined,
          iconColor: const Color(0xFF4CC9F0),
          iconBgColor: const Color(0xFF102A45),
          title: 'Full Video',
          subtitle: 'Long video (10 min+)',
          onTap: () async {
            final nav = Navigator.of(context);
            final cb = widget.onContentCreated;
            nav.pop();
            final created = await nav.push<bool>(
              MaterialPageRoute(
                builder: (_) => const UploadCreateVideoScreen(initialVideoType: 'Full'),
              ),
            );
            if (created == true) cb?.call();
          },
        ),

        // 6. Live (Go live with your audience)
        _buildOptionItem(
          icon: Icons.sensors,
          iconColor: const Color(0xFFF72585),
          iconBgColor: const Color(0xFF450D29),
          title: 'Live',
          subtitle: 'Go live with your audience',
          onTap: () {
            Navigator.pop(context);
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => const LiveStreamBroadcastScreen(title: '🔴 Cosmic Galaxy Real-Time Live Broadcast'),
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildOptionItem({
    required IconData icon,
    required Color iconColor,
    required Color iconBgColor,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: iconBgColor,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(icon, color: iconColor, size: 24),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: const TextStyle(color: Colors.white54, fontSize: 12),
                  ),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward_ios, color: Colors.white24, size: 14),
          ],
        ),
      ),
    );
  }

  /// Post / Thought Composer View
  Widget _buildPostComposerView(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Center(
          child: Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(2)),
          ),
        ),
        const SizedBox(height: 14),

        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.arrow_back, color: Colors.white70, size: 20),
                  onPressed: () => setState(() => _activeComposerMode = null),
                ),
                const Text(
                  'Write Post',
                  style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            DropdownButton<String>(
              value: _selectedPrivacy,
              dropdownColor: AppTheme.cosmicBackground,
              style: const TextStyle(color: AppTheme.cosmicAccentCyan, fontSize: 12),
              underline: const SizedBox(),
              icon: const Icon(Icons.arrow_drop_down, color: AppTheme.cosmicAccentCyan, size: 18),
              items: ['Public', 'Subscribers', 'Friends', 'Only Me']
                  .map((p) => DropdownMenuItem(value: p, child: Text(p)))
                  .toList(),
              onChanged: (val) {
                if (val != null) setState(() => _selectedPrivacy = val);
              },
            ),
          ],
        ),
        const SizedBox(height: 12),

        // Text Content Input
        TextField(
          controller: _contentController,
          maxLines: 4,
          style: const TextStyle(color: Colors.white, fontSize: 14),
          decoration: InputDecoration(
            hintText: 'What\'s on your mind? Share across languages...',
            hintStyle: const TextStyle(color: Colors.white38, fontSize: 13),
            filled: true,
            fillColor: AppTheme.cosmicBackground,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
          ),
        ),
        const SizedBox(height: 12),

        // Photo Attachment Preview
        if (_attachedImageUrl != null) ...[
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Stack(
              children: [
                Image.network(_attachedImageUrl!, height: 160, width: double.infinity, fit: BoxFit.cover),
                Positioned(
                  top: 8,
                  right: 8,
                  child: CircleAvatar(
                    radius: 14,
                    backgroundColor: Colors.black54,
                    child: IconButton(
                      icon: const Icon(Icons.close, color: Colors.white, size: 14),
                      onPressed: () => setState(() => _attachedImageUrl = null),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          const Text('Choose Photo Filter:', style: TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          SizedBox(
            height: 36,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: _filters.length,
              itemBuilder: (context, index) {
                final f = _filters[index];
                final isSel = _selectedFilter == f;
                return Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: ChoiceChip(
                    label: Text(f, style: TextStyle(color: isSel ? Colors.white : Colors.white60, fontSize: 11)),
                    selected: isSel,
                    selectedColor: AppTheme.cosmicAccentPurple,
                    backgroundColor: AppTheme.cosmicBackground,
                    onSelected: (val) => setState(() => _selectedFilter = f),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 12),
        ],

        // Attachment Buttons
        Row(
          children: [
            IconButton(
              icon: const Icon(Icons.camera_alt_outlined, color: AppTheme.cosmicAccentPurple),
              tooltip: 'Open HD Camera',
              onPressed: () async {
                final result = await Navigator.of(context).push<Map<String, dynamic>>(
                  MaterialPageRoute(builder: (_) => const HdCameraScreen()),
                );
                if (result != null && mounted) {
                  setState(() {
                    _attachedImageUrl = result['url']?.toString();
                  });
                }
              },
            ),
            IconButton(
              icon: const Icon(Icons.photo_library_outlined, color: AppTheme.cosmicAccentCyan),
              tooltip: 'Attach Image',
              onPressed: () async {
                final messenger = ScaffoldMessenger.of(context);
                final token = Provider.of<AppState>(context, listen: false).currentUser?.token ?? '';
                setState(() => _isPublishing = true);
                final picked = await PlatformAudioBridge.pickAndUploadMediaFile(
                  uploadUrl: AppConfig.api('/api/media/upload').toString(),
                  token: token,
                  accept: 'image/*',
                );
                if (!mounted) return;
                setState(() => _isPublishing = false);
                if (picked != null && picked.dataUrl.isNotEmpty) {
                  setState(() {
                    _attachedImageUrl = picked.dataUrl;
                  });
                } else {
                  messenger.showSnackBar(
                    const SnackBar(content: Text('Could not attach image from gallery. Please try again.')),
                  );
                }
              },
            ),
            IconButton(
              icon: const Icon(Icons.location_on_outlined, color: Colors.orangeAccent),
              tooltip: 'Add Location',
              onPressed: () {
                setState(() => _locationController.text = '');
              },
            ),
            if (_locationController.text.isNotEmpty)
              Chip(
                label: Text(_locationController.text, style: const TextStyle(color: Colors.white, fontSize: 11)),
                backgroundColor: AppTheme.cosmicBackground,
                onDeleted: () => setState(() => _locationController.clear()),
              ),
          ],
        ),
        const SizedBox(height: 16),

        // Publish Button
        SizedBox(
          width: double.infinity,
          height: 48,
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.cosmicAccentPurple,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
            ),
            onPressed: _isPublishing ? null : _publishContent,
            child: _isPublishing
                ? const CircularProgressIndicator(color: Colors.white)
                : const Text(
                    'POST NOW',
                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14, letterSpacing: 1.2),
                  ),
          ),
        ),
      ],
    );
  }

  Future<void> _publishContent() async {
    final appState = Provider.of<AppState>(context, listen: false);
    final token = appState.currentUser?.token;
    if (token == null) return;

    if (_contentController.text.trim().isEmpty && _attachedImageUrl == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please write something or attach a photo')),
      );
      return;
    }

    setState(() => _isPublishing = true);

    final created = await _api.createPost(
      token,
      content: _contentController.text.trim(),
      imageUrl: _attachedImageUrl,
      postType: 'Post',
      locationName: _locationController.text.isNotEmpty ? _locationController.text : null,
      privacy: _selectedPrivacy,
      filterConfig: _selectedFilter,
      originalLanguage: appState.currentUser?.preferredSourceLanguage ?? 'bn',
    );

    if (mounted) {
      setState(() => _isPublishing = false);
      if (created == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to publish post. Please try again.')),
        );
        return;
      }
      Navigator.pop(context);
      widget.onContentCreated?.call();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Post published successfully!')),
      );
    }
  }
}
