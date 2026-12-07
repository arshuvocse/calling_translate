import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../app_state.dart';
import '../models.dart';
import 'story_viewer_screen.dart';

class StorySongItem {
  final String id;
  final String title;
  final String artist;
  final String duration;
  final String albumArt;
  final String genre;
  final bool isTrending;

  const StorySongItem({
    required this.id,
    required this.title,
    required this.artist,
    required this.duration,
    required this.albumArt,
    required this.genre,
    this.isTrending = false,
  });
}

class StoryEditorScreen extends StatefulWidget {
  final String initialImageUrl;
  const StoryEditorScreen({
    super.key,
    this.initialImageUrl = 'https://images.unsplash.com/photo-1506744038136-46273834b3fb?auto=format&fit=crop&w=1080&q=80',
  });

  @override
  State<StoryEditorScreen> createState() => _StoryEditorScreenState();
}

class _StoryEditorScreenState extends State<StoryEditorScreen> with SingleTickerProviderStateMixin {
  late String _currentBgImage;
  StorySongItem? _attachedSong;
  String _captionText = '';
  final TextEditingController _captionController = TextEditingController();
  bool _isPlayingPreview = false;
  int _musicStickerStyle = 0; // 0: Compact Disc & Waveform, 1: Glowing Card, 2: Minimalist Title

  late AnimationController _equalizerController;

  static const List<String> _sampleBackgrounds = [
    'https://images.unsplash.com/photo-1506744038136-46273834b3fb?auto=format&fit=crop&w=1080&q=80',
    'https://images.unsplash.com/photo-1533038590840-1cde6e668a91?auto=format&fit=crop&w=1080&q=80',
    'https://images.unsplash.com/photo-1519046904884-53103b34b206?auto=format&fit=crop&w=1080&q=80',
    'https://images.unsplash.com/photo-1476514525535-07fb3b4ae5f1?auto=format&fit=crop&w=1080&q=80',
  ];

  static const List<StorySongItem> _curatedSongs = [
    StorySongItem(
      id: 'song-1',
      title: 'Mon Amar (Heart & Soul)',
      artist: 'Arijit Singh • Romantic Hit',
      duration: '0:15 / 3:45',
      albumArt: 'https://images.unsplash.com/photo-1514525253161-7a46d19cd819?auto=format&fit=crop&w=200&q=80',
      genre: 'Global Melodic',
      isTrending: true,
    ),
    StorySongItem(
      id: 'song-2',
      title: 'Shada Shada (Black & White Beats)',
      artist: 'Hawa Band • Folk Fusion',
      duration: '0:15 / 4:10',
      albumArt: 'https://images.unsplash.com/photo-1470225620780-dba8ba36b745?auto=format&fit=crop&w=200&q=80',
      genre: 'World Folk',
      isTrending: true,
    ),
    StorySongItem(
      id: 'song-3',
      title: 'Global Anthem (Voices of Unity)',
      artist: 'International Symphony • Classic',
      duration: '0:15 / 3:20',
      albumArt: 'https://images.unsplash.com/photo-1465847899084-d164df4dedc6?auto=format&fit=crop&w=200&q=80',
      genre: 'Inspirational',
      isTrending: true,
    ),
    StorySongItem(
      id: 'song-4',
      title: 'Levitating',
      artist: 'Dua Lipa • Future Nostalgia',
      duration: '0:15 / 3:23',
      albumArt: 'https://images.unsplash.com/photo-1511671782779-c97d3d27a1d4?auto=format&fit=crop&w=200&q=80',
      genre: 'Pop / Dance',
      isTrending: true,
    ),
    StorySongItem(
      id: 'song-5',
      title: 'As It Was',
      artist: 'Harry Styles • Chill Pop',
      duration: '0:15 / 2:47',
      albumArt: 'https://images.unsplash.com/photo-1493225457124-a3eb161ffa5f?auto=format&fit=crop&w=200&q=80',
      genre: 'Indie Pop',
      isTrending: true,
    ),
    StorySongItem(
      id: 'song-6',
      title: 'Habibi Remix (حبيبي)',
      artist: 'Ricky Rich • Arabic Vibes',
      duration: '0:15 / 3:02',
      albumArt: 'https://images.unsplash.com/photo-1508700115892-45ecd05ae2ad?auto=format&fit=crop&w=200&q=80',
      genre: 'Arabic / Urban',
      isTrending: false,
    ),
    StorySongItem(
      id: 'song-7',
      title: 'Golden Hour',
      artist: 'JVKE • Acoustic Sunset',
      duration: '0:15 / 3:29',
      albumArt: 'https://images.unsplash.com/photo-1518609878373-06d740f60d8b?auto=format&fit=crop&w=200&q=80',
      genre: 'Acoustic Soul',
      isTrending: true,
    ),
  ];

  @override
  void initState() {
    super.initState();
    _currentBgImage = widget.initialImageUrl;
    _equalizerController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _captionController.dispose();
    _equalizerController.dispose();
    super.dispose();
  }

  void _openMusicSelectorSheet() {
    String searchFilter = '';
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF1E232F),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (modalCtx, setModalState) {
            final filteredSongs = _curatedSongs.where((s) {
              return s.title.toLowerCase().contains(searchFilter.toLowerCase()) ||
                  s.artist.toLowerCase().contains(searchFilter.toLowerCase()) ||
                  s.genre.toLowerCase().contains(searchFilter.toLowerCase());
            }).toList();

            return Container(
              height: MediaQuery.of(context).size.height * 0.75,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 44,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.white24,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      const Icon(Icons.music_note_rounded, color: Color(0xFF6366F1), size: 24),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          'Add Music',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close, color: Colors.white60),
                        onPressed: () => Navigator.pop(modalCtx),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  // Search Box
                  Container(
                    decoration: BoxDecoration(
                      color: const Color(0xFF2B3245),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    child: TextField(
                      style: const TextStyle(color: Colors.white, fontSize: 14),
                      decoration: const InputDecoration(
                        icon: Icon(Icons.search, color: Colors.white60, size: 20),
                        hintText: 'Search songs, Bengali tracks, artists...',
                        hintStyle: TextStyle(color: Colors.white38, fontSize: 13),
                        border: InputBorder.none,
                      ),
                      onChanged: (val) {
                        setModalState(() {
                          searchFilter = val.trim();
                        });
                      },
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    '🔥 Trending Songs',
                    style: TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Expanded(
                    child: ListView.separated(
                      itemCount: filteredSongs.length,
                      separatorBuilder: (_, __) => const Divider(color: Colors.white10, height: 1),
                      itemBuilder: (context, idx) {
                        final song = filteredSongs[idx];
                        final isSelected = _attachedSong?.id == song.id;
                        return ListTile(
                          contentPadding: const EdgeInsets.symmetric(vertical: 4, horizontal: 4),
                          leading: ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                Image.network(
                                  song.albumArt,
                                  width: 48,
                                  height: 48,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, __, ___) => Container(
                                    width: 48,
                                    height: 48,
                                    color: const Color(0xFF6366F1),
                                    child: const Icon(Icons.music_note, color: Colors.white),
                                  ),
                                ),
                                if (isSelected)
                                  Container(
                                    width: 48,
                                    height: 48,
                                    color: Colors.black45,
                                    child: const Icon(Icons.check, color: Color(0xFF10B981), size: 24),
                                  ),
                              ],
                            ),
                          ),
                          title: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  song.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              if (song.isTrending)
                                Container(
                                  margin: const EdgeInsets.only(left: 6),
                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: Colors.amber.withValues(alpha: 0.2),
                                    borderRadius: BorderRadius.circular(6),
                                    border: Border.all(color: Colors.amber, width: 0.8),
                                  ),
                                  child: const Text(
                                    'Trending',
                                    style: TextStyle(color: Colors.amber, fontSize: 9, fontWeight: FontWeight.bold),
                                  ),
                                ),
                            ],
                          ),
                          subtitle: Text(
                            '${song.artist} • ${song.duration}',
                            style: const TextStyle(color: Colors.white54, fontSize: 12),
                          ),
                          trailing: IconButton(
                            icon: Icon(
                              _isPlayingPreview && isSelected ? Icons.pause_circle_filled : Icons.play_circle_fill,
                              color: const Color(0xFF6366F1),
                              size: 32,
                            ),
                            onPressed: () {
                              setModalState(() {
                                if (isSelected && _isPlayingPreview) {
                                  _isPlayingPreview = false;
                                } else {
                                  _isPlayingPreview = true;
                                }
                              });
                            },
                          ),
                          onTap: () {
                            setState(() {
                              _attachedSong = song;
                              _isPlayingPreview = true;
                            });
                            Navigator.pop(modalCtx);
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                backgroundColor: const Color(0xFF6366F1),
                                content: Text('🎵 "${song.title}" added to your story!'),
                                duration: const Duration(seconds: 2),
                              ),
                            );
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
      },
    );
  }

  void _showCaptionDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1E232F),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Add Story Caption', style: TextStyle(color: Colors.white, fontSize: 16)),
        content: TextField(
          controller: _captionController,
          autofocus: true,
          style: const TextStyle(color: Colors.white),
          decoration: const InputDecoration(
            hintText: 'What are you feeling today?',
            hintStyle: TextStyle(color: Colors.white38),
            enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: Color(0xFF6366F1))),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel', style: TextStyle(color: Colors.white60)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF6366F1)),
            onPressed: () {
              setState(() {
                _captionText = _captionController.text.trim();
              });
              Navigator.pop(ctx);
            },
            child: const Text('Add Text', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  Widget _buildMusicStickerWidget() {
    if (_attachedSong == null) return const SizedBox.shrink();

    return GestureDetector(
      onTap: () {
        setState(() {
          _musicStickerStyle = (_musicStickerStyle + 1) % 3;
        });
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.75),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: Colors.white30, width: 1.2),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF6366F1).withValues(alpha: 0.35),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Rotating or pulsing disc / equalizer
            AnimatedBuilder(
              animation: _equalizerController,
              builder: (context, _) {
                return Container(
                  width: 26,
                  height: 26,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      colors: [Color(0xFFEC4899), Color(0xFF6366F1)],
                    ),
                  ),
                  child: const Icon(Icons.music_note_rounded, color: Colors.white, size: 16),
                );
              },
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    _attachedSong!.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                  Text(
                    _attachedSong!.artist,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 10,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            // Equalizer bars
            AnimatedBuilder(
              animation: _equalizerController,
              builder: (context, _) {
                return Row(
                  children: [
                    _buildBar(14 * _equalizerController.value),
                    const SizedBox(width: 2),
                    _buildBar(18 * (1.0 - _equalizerController.value)),
                    const SizedBox(width: 2),
                    _buildBar(10 * _equalizerController.value),
                  ],
                );
              },
            ),
            const SizedBox(width: 6),
            GestureDetector(
              onTap: () {
                setState(() => _attachedSong = null);
              },
              child: const Icon(Icons.close, color: Colors.white54, size: 16),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBar(double height) {
    return Container(
      width: 3,
      height: (height < 4 ? 4 : height).toDouble(),
      decoration: BoxDecoration(
        color: const Color(0xFF10B981),
        borderRadius: BorderRadius.circular(2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Background Image
          Image.network(
            _currentBgImage,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => Container(
              color: const Color(0xFF0F172A),
              child: const Center(child: Icon(Icons.image, color: Colors.white38, size: 60)),
            ),
          ),

          // Dark Gradient Vignette
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Colors.black.withValues(alpha: 0.5),
                    Colors.transparent,
                    Colors.black.withValues(alpha: 0.7),
                  ],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
              ),
            ),
          ),

          // Attached Caption Text in Center
          if (_captionText.isNotEmpty)
            Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                decoration: BoxDecoration(
                  color: Colors.black54,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.white24),
                ),
                child: Text(
                  _captionText,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    shadows: [Shadow(color: Colors.black, blurRadius: 4)],
                  ),
                ),
              ),
            ),

          // Attached Music Sticker
          if (_attachedSong != null)
            Positioned(
              bottom: 120,
              left: 20,
              right: 20,
              child: Center(child: _buildMusicStickerWidget()),
            ),

          // Top Header Tools (Back, Background changer, Music, Text)
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white),
                    onPressed: () => Navigator.pop(context),
                  ),
                  const Spacer(),
                  // Cycle Background
                  IconButton(
                    tooltip: 'Change Background',
                    icon: const Icon(Icons.shuffle, color: Colors.white),
                    onPressed: () {
                      final nextIdx = (_sampleBackgrounds.indexOf(_currentBgImage) + 1) % _sampleBackgrounds.length;
                      setState(() => _currentBgImage = _sampleBackgrounds[nextIdx]);
                    },
                  ),
                  // Text Button
                  IconButton(
                    tooltip: 'Add Caption',
                    icon: const Icon(Icons.title, color: Colors.white),
                    onPressed: _showCaptionDialog,
                  ),
                  // 🎵 Add Song Button (Facebook Style)
                  Container(
                    margin: const EdgeInsets.only(left: 6),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF6366F1), Color(0xFFEC4899)],
                      ),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: TextButton.icon(
                      icon: const Icon(Icons.music_note_rounded, color: Colors.white, size: 18),
                      label: Text(
                        _attachedSong != null ? 'Change Music' : 'Add Music',
                        style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
                      ),
                      onPressed: _openMusicSelectorSheet,
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Bottom Action Bar: "Share to Story"
          Positioned(
            left: 20,
            right: 20,
            bottom: 30,
            child: SafeArea(
              child: Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF1E60F4),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(28),
                        ),
                        elevation: 6,
                      ),
                      icon: const Icon(Icons.send_rounded, color: Colors.white, size: 18),
                      label: Text(
                        _attachedSong != null ? 'Share Story with Music' : 'Share to Story',
                        style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold),
                      ),
                      onPressed: () async {
                        final songName = _attachedSong?.title ?? 'No music';
                        final appState = Provider.of<AppState>(context, listen: false);
                        final token = appState.currentUser?.token;
                        final isAuthed = token != null && token.isNotEmpty && !token.startsWith('demo-');
                        StoryItemModel? createdStory;
                        try {
                          createdStory = await appState.api.createStory(
                            mediaUrl: _currentBgImage,
                            mediaType: 'image',
                            musicTitle: _attachedSong?.title,
                            musicArtist: _attachedSong?.artist,
                            caption: _captionText.isNotEmpty ? _captionText : null,
                            token: token,
                          );
                        } catch (_) {}

                        if (!context.mounted) return;
                        if (isAuthed && createdStory == null) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              backgroundColor: Colors.redAccent,
                              content: Text('Failed to publish story. Please try again.'),
                            ),
                          );
                          return;
                        }
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            backgroundColor: const Color(0xFF10B981),
                            content: Text('✅ Your story was published successfully! ($songName)'),
                          ),
                        );
                        Navigator.pushReplacement(
                          context,
                          MaterialPageRoute(
                            builder: (_) => StoryViewerScreen(
                              storyId: createdStory?.id,
                              authorName: 'You (Your Story)',
                              storyImages: [_currentBgImage],
                              caption: _captionText.isNotEmpty ? _captionText : null,
                              musicTitle: _attachedSong?.title,
                              musicArtist: _attachedSong?.artist,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
