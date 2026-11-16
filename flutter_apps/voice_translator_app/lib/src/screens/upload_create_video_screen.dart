import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../api_client.dart';
import '../app_state.dart';
import '../config.dart';
import '../models.dart';
import '../services/platform_audio_bridge.dart';
import '../theme/app_theme.dart';
import 'hd_camera_screen.dart';

class UploadCreateVideoScreen extends StatefulWidget {
  final String initialVideoType; // 'Quick', 'Story', 'Full'
  final String? recordedVideoUrl;
  final String? initialThumbnailUrl;
  final String? activeFilter;

  const UploadCreateVideoScreen({
    super.key,
    this.initialVideoType = 'Quick',
    this.recordedVideoUrl,
    this.initialThumbnailUrl,
    this.activeFilter,
  });

  @override
  State<UploadCreateVideoScreen> createState() => _UploadCreateVideoScreenState();
}

class _UploadCreateVideoScreenState extends State<UploadCreateVideoScreen> {
  final ApiClient _api = ApiClient();
  late String _selectedType; // 'Quick', 'Story', 'Full'
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _descController = TextEditingController();

  String? _videoUrl;
  String? _thumbnailUrl;
  String? _appliedFilter;
  bool _isUploading = false;
  String _selectedCategory = 'Vlog';

  final List<String> _categories = ['Vlog', 'Music', 'Entertainment', 'Education', 'Travel', 'Comedy', 'Tech'];

  final List<String> _thumbnailPresets = [
    'https://images.unsplash.com/photo-1464822759023-fed622ff2c3b?auto=format&fit=crop&w=800&q=80',
    'https://images.unsplash.com/photo-1506744038136-46273834b3fb?auto=format&fit=crop&w=800&q=80',
    'https://images.unsplash.com/photo-1534528741775-53994a69daeb?auto=format&fit=crop&w=800&q=80',
    'https://images.unsplash.com/photo-1511707171634-5f897ff02aa9?auto=format&fit=crop&w=800&q=80',
    'https://images.unsplash.com/photo-1504674900247-0877df9cc836?auto=format&fit=crop&w=800&q=80',
  ];

  @override
  void initState() {
    super.initState();
    _selectedType = widget.initialVideoType;
    _videoUrl = widget.recordedVideoUrl;
    _thumbnailUrl = widget.initialThumbnailUrl;
    _appliedFilter = widget.activeFilter;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descController.dispose();
    super.dispose();
  }

  int _getMaxDurationSeconds() {
    switch (_selectedType) {
      case 'Quick':
        return 90;
      case 'Story':
        return 600;
      default:
        return 3600;
    }
  }

  String _getDurationLabel() {
    switch (_selectedType) {
      case 'Quick':
        return '00:45';
      case 'Story':
        return '04:20';
      default:
        return '18:30';
    }
  }

  Future<void> _pickVideoFromGallery() async {
    final messenger = ScaffoldMessenger.of(context);
    final token = Provider.of<AppState>(context, listen: false).currentUser?.token ?? '';
    setState(() => _isUploading = true);
    final picked = await PlatformAudioBridge.pickAndUploadMediaFile(
      uploadUrl: AppConfig.api('/api/media/upload').toString(),
      token: token,
      accept: 'video/*',
    );
    if (!mounted) return;
    setState(() => _isUploading = false);
    if (picked != null && picked.dataUrl.isNotEmpty) {
      setState(() => _videoUrl = picked.dataUrl);
      messenger.showSnackBar(
        SnackBar(
          backgroundColor: const Color(0xFF10B981),
          content: Text('Video selected & uploaded: ${picked.name}'),
        ),
      );
    } else {
      messenger.showSnackBar(
        const SnackBar(content: Text('Could not upload video from gallery. Please try again.')),
      );
    }
  }

  Future<void> _pickCoverFromGallery(BuildContext modalContext) async {
    final messenger = ScaffoldMessenger.of(context);
    final token = Provider.of<AppState>(context, listen: false).currentUser?.token ?? '';
    Navigator.pop(modalContext);
    setState(() => _isUploading = true);
    final picked = await PlatformAudioBridge.pickAndUploadMediaFile(
      uploadUrl: AppConfig.api('/api/media/upload').toString(),
      token: token,
      accept: 'image/*',
    );
    if (!mounted) return;
    setState(() => _isUploading = false);
    if (picked != null && picked.dataUrl.isNotEmpty) {
      setState(() => _thumbnailUrl = picked.dataUrl);
    } else {
      messenger.showSnackBar(
        const SnackBar(content: Text('Could not upload cover image from gallery.')),
      );
    }
  }

  Future<void> _openHdCamera() async {
    final result = await Navigator.of(context).push<Map<String, dynamic>>(
      MaterialPageRoute(
        builder: (_) => HdCameraScreen(
          initialCaptureMode: 'VIDEO',
          maxVideoDurationSeconds: _getMaxDurationSeconds(),
        ),
      ),
    );

    if (result != null && mounted) {
      setState(() {
        _videoUrl = result['url']?.toString();
        _appliedFilter = result['filter']?.toString();
        if (result['thumbnail'] != null) {
          _thumbnailUrl = result['thumbnail'].toString();
        }
      });
    }
  }

  void _showChangeCoverModal() {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.cosmicCardBg,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) {
        return Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Choose Cover Thumbnail', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              SizedBox(
                height: 100,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: _thumbnailPresets.length,
                  itemBuilder: (c, idx) {
                    final img = _thumbnailPresets[idx];
                    final isSel = _thumbnailUrl == img;
                    return GestureDetector(
                      onTap: () {
                        setState(() => _thumbnailUrl = img);
                        Navigator.pop(ctx);
                      },
                      child: Container(
                        margin: const EdgeInsets.only(right: 10),
                        width: 130,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: isSel ? AppTheme.cosmicAccentPurple : Colors.transparent, width: 2),
                          image: DecorationImage(image: NetworkImage(img), fit: BoxFit.cover),
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.photo_library_outlined, color: AppTheme.cosmicAccentCyan),
                  label: const Text('Choose Cover from Gallery', style: TextStyle(color: Colors.white)),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: AppTheme.cosmicAccentCyan),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                  ),
                  onPressed: () => _pickCoverFromGallery(ctx),
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.camera_alt, color: Colors.white),
                  label: const Text('Capture Custom Cover', style: TextStyle(color: Colors.white)),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: AppTheme.cosmicAccentPurple),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                  ),
                  onPressed: () {
                    Navigator.pop(ctx);
                    _openHdCamera();
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _publishVideo() async {
    final title = _titleController.text.trim();
    if (title.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a video title')),
      );
      return;
    }
    if (_videoUrl == null || _videoUrl!.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a video from gallery or record one first')),
      );
      return;
    }

    setState(() => _isUploading = true);

    final appState = Provider.of<AppState>(context, listen: false);
    final token = appState.currentUser?.token ?? 'guest_token';

    final success = await _api.createVideoUpload(
      token,
      title: title,
      description: _descController.text.trim().isNotEmpty ? _descController.text.trim() : null,
      videoType: _selectedType,
      category: _selectedCategory,
      videoUrl: _videoUrl,
      thumbnailUrl: _thumbnailUrl,
      duration: _getDurationLabel(),
      privacy: 'Public',
      originalLanguage: 'bn',
      tagsJson: '["$_selectedType", "$_selectedCategory"]',
      hashtagsJson: '["#vybe", "#$_selectedType"]',
    );

    if (!mounted) return;
    setState(() => _isUploading = false);

    if (success) {
      appState.addUploadedVideo(
        FullVideoModel(
          id: 'vid-${DateTime.now().millisecondsSinceEpoch}',
          authorId: appState.currentUser?.userId ?? 'me',
          authorName: appState.currentUser?.displayName ?? 'Creator',
          authorAvatar: appState.currentUser?.avatarUrl ?? '',
          title: title,
          description: _descController.text.trim(),
          category: _selectedCategory,
          videoUrl: _videoUrl ?? '',
          thumbnailUrl: _thumbnailUrl ?? '',
          duration: _getDurationLabel(),
          viewsCount: 0,
          likesCount: 0,
          commentsCount: 0,
          sharesCount: 0,
          createdAt: DateTime.now(),
        ),
      );
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppTheme.cosmicAccentPurple,
          content: Row(
            children: [
              const Icon(Icons.check_circle, color: Colors.white),
              const SizedBox(width: 8),
              Text('$_selectedType Video published successfully!'),
            ],
          ),
        ),
      );
      Navigator.pop(context, true);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to publish video. Please check connection.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.cosmicBackground,
      appBar: AppBar(
        backgroundColor: AppTheme.cosmicBackground,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Create Video',
          style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Section 1: Choose Video Type (3 Cards matching Screen #9)
            const Text(
              'Choose Video Type',
              style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _buildTypeCard(
                    type: 'Quick',
                    icon: Icons.bolt,
                    iconColor: Colors.amber,
                    duration: '15-90 sec',
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _buildTypeCard(
                    type: 'Story',
                    icon: Icons.menu_book,
                    iconColor: AppTheme.cosmicAccentCyan,
                    duration: '1-10 min',
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _buildTypeCard(
                    type: 'Full',
                    icon: Icons.movie_creation_outlined,
                    iconColor: AppTheme.cosmicAccentPurple,
                    duration: '10 mins+',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),

            // HD Camera Recorder Callout Box
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppTheme.cosmicCardBg,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppTheme.cosmicCardBorder),
              ),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: AppTheme.purpleGradient,
                    ),
                    child: const Icon(Icons.videocam, color: Colors.white, size: 24),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'HD Camera Video & Live Filters',
                          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _appliedFilter != null
                              ? 'Active filter: ${_appliedFilter!.toUpperCase()}'
                              : 'Record with Beauty, Golden Hour, Noir & more',
                          style: TextStyle(
                            color: _appliedFilter != null ? AppTheme.cosmicAccentCyan : Colors.white54,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.cosmicAccentPurple,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    ),
                    onPressed: _openHdCamera,
                    child: const Text('Record', style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                icon: Icon(
                  _videoUrl != null && _videoUrl!.isNotEmpty
                      ? Icons.check_circle_rounded
                      : Icons.video_library_rounded,
                  color: _videoUrl != null && _videoUrl!.isNotEmpty
                      ? const Color(0xFF10B981)
                      : AppTheme.cosmicAccentCyan,
                ),
                label: Text(
                  _videoUrl != null && _videoUrl!.isNotEmpty
                      ? 'Video Selected — Change from Gallery'
                      : 'Select $_selectedType Video from Gallery',
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                ),
                style: OutlinedButton.styleFrom(
                  side: BorderSide(
                    color: _videoUrl != null && _videoUrl!.isNotEmpty
                        ? const Color(0xFF10B981)
                        : AppTheme.cosmicAccentCyan,
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                onPressed: _isUploading ? null : _pickVideoFromGallery,
              ),
            ),
            const SizedBox(height: 20),

            // Section 2: Add Details
            const Text(
              'Add Details',
              style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _titleController,
              style: const TextStyle(color: Colors.white, fontSize: 14),
              decoration: InputDecoration(
                labelText: 'Title',
                labelStyle: const TextStyle(color: Colors.white60, fontSize: 13),
                hintText: 'Give your video a title',
                hintStyle: const TextStyle(color: Colors.white30, fontSize: 13),
                filled: true,
                fillColor: AppTheme.cosmicCardBg,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _descController,
              maxLines: 3,
              style: const TextStyle(color: Colors.white, fontSize: 13),
              decoration: InputDecoration(
                labelText: 'Description (optional)',
                labelStyle: const TextStyle(color: Colors.white60, fontSize: 13),
                hintText: 'Write something about your video...',
                hintStyle: const TextStyle(color: Colors.white30, fontSize: 13),
                filled: true,
                fillColor: AppTheme.cosmicCardBg,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              ),
            ),
            const SizedBox(height: 12),

            // Category Selector
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Category', style: TextStyle(color: Colors.white70, fontSize: 13)),
                DropdownButton<String>(
                  value: _selectedCategory,
                  dropdownColor: AppTheme.cosmicCardBg,
                  style: const TextStyle(color: AppTheme.cosmicAccentCyan, fontSize: 13),
                  underline: const SizedBox(),
                  items: _categories.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
                  onChanged: (val) {
                    if (val != null) setState(() => _selectedCategory = val);
                  },
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Section 3: Cover Thumbnail (matching Screen #9)
            const Text(
              'Cover Thumbnail',
              style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            Container(
              height: 130,
              width: double.infinity,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppTheme.cosmicCardBorder),
                image: DecorationImage(
                  image: NetworkImage(_thumbnailUrl ?? _thumbnailPresets[0]),
                  fit: BoxFit.cover,
                ),
              ),
              child: Stack(
                children: [
                  Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      gradient: LinearGradient(
                        colors: [Colors.black.withValues(alpha: 0.1), Colors.black.withValues(alpha: 0.7)],
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                      ),
                    ),
                  ),
                  Positioned(
                    bottom: 12,
                    right: 12,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.black87,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      ),
                      icon: const Icon(Icons.camera_alt, color: Colors.white, size: 16),
                      label: const Text('Change', style: TextStyle(color: Colors.white, fontSize: 12)),
                      onPressed: _showChangeCoverModal,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 30),

            // Bottom Full Width Button (Next / Publish)
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.cosmicAccentPurple,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(25)),
                  elevation: 6,
                ),
                onPressed: _isUploading ? null : _publishVideo,
                child: _isUploading
                    ? const CircularProgressIndicator(color: Colors.white)
                    : const Text(
                        'Next',
                        style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold, letterSpacing: 1.0),
                      ),
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildTypeCard({
    required String type,
    required IconData icon,
    required Color iconColor,
    required String duration,
  }) {
    final isSelected = _selectedType == type;

    return GestureDetector(
      onTap: () => setState(() => _selectedType = type),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
        decoration: BoxDecoration(
          color: isSelected ? AppTheme.cosmicAccentPurple.withValues(alpha: 0.15) : AppTheme.cosmicCardBg,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? AppTheme.cosmicAccentPurple : AppTheme.cosmicCardBorder,
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, color: iconColor, size: 18),
                const SizedBox(width: 4),
                Text(
                  type,
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              duration,
              style: TextStyle(
                color: isSelected ? AppTheme.cosmicAccentCyan : Colors.white54,
                fontSize: 10,
              ),
            ),
            const SizedBox(height: 6),
            Icon(
              isSelected ? Icons.check_circle : Icons.radio_button_unchecked,
              color: isSelected ? AppTheme.cosmicAccentPurple : Colors.white30,
              size: 16,
            ),
          ],
        ),
      ),
    );
  }
}
