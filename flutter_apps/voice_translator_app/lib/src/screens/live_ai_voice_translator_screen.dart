import 'package:flutter/material.dart';
import '../widgets/live_interpreter_panel.dart';
import 'package:provider/provider.dart';

import '../app_state.dart';
import '../models.dart';
import '../services/platform_audio_bridge.dart';
import '../theme/app_theme.dart';
import '../widgets/region_language_selector_dialog.dart';
import 'active_rooms_screen.dart';
import 'call_screen.dart';
import 'chat_screen.dart';
import 'voice_room_screen.dart';
import 'video_room_screen.dart';
import 'space_details_screen.dart';

class LiveAiVoiceTranslatorScreen extends StatefulWidget {
  final int initialTabIndex;

  const LiveAiVoiceTranslatorScreen({
    super.key,
    this.initialTabIndex = 0,
  });

  @override
  State<LiveAiVoiceTranslatorScreen> createState() =>
      _LiveAiVoiceTranslatorScreenState();
}

class _LiveAiVoiceTranslatorScreenState
    extends State<LiveAiVoiceTranslatorScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final TextEditingController _searchController = TextEditingController();

  String _searchQuery = '';
  String _sourceLang = 'bn-BD';
  String _targetLang = 'en-US';
  String _syncedUserLangKey = '';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: 3,
      vsync: this,
      initialIndex: widget.initialTabIndex,
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AppState>().loadUsers();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final user = context.watch<AppState>().currentUser;
    if (user != null) {
      final src = user.preferredSourceLanguage.isNotEmpty
          ? user.preferredSourceLanguage
          : 'bn-BD';
      final tgt = user.preferredTargetLanguage.isNotEmpty
          ? user.preferredTargetLanguage
          : 'en-US';
      final key = '$src|$tgt';
      if (key != _syncedUserLangKey) {
        _syncedUserLangKey = key;
        _sourceLang = src;
        _targetLang = tgt;
      }
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _openLanguageSelector() {
    showDialog(
      context: context,
      builder: (context) => RegionLanguageSelectorDialog(
        currentSourceLang: _sourceLang,
        currentTargetLang: _targetLang,
        onSave: (source, target) async {
          final appState = context.read<AppState>();
          final messenger = ScaffoldMessenger.of(context);
          setState(() {
            _sourceLang = source;
            _targetLang = target;
          });
          final saved = await appState.updateLanguagesAndRegion(source, target);
          messenger.showSnackBar(
            SnackBar(
              content: Text(
                saved
                    ? 'Translation Dialect Updated: $source ➔ $target'
                    : 'Saved locally, but server sync failed. Please retry.',
              ),
              backgroundColor: saved ? AppTheme.cosmicAccentPurple : Colors.orange,
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final currentUser = state.currentUser;
    final currentUserId = currentUser?.userId;
    final contacts = state.users.where((x) {
      if (x.id == currentUserId) return false;
      if (_searchQuery.isEmpty) return true;
      final q = _searchQuery.toLowerCase();
      return x.displayName.toLowerCase().contains(q) ||
          x.email.toLowerCase().contains(q);
    }).toList();

    return Scaffold(
      backgroundColor: AppTheme.cosmicBackground,
      appBar: AppBar(
        backgroundColor: AppTheme.cosmicCardBg,
        elevation: 0,
        leading: Navigator.canPop(context)
            ? IconButton(
                icon: const Icon(Icons.arrow_back, color: Colors.white),
                onPressed: () => Navigator.pop(context),
              )
            : null,
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: AppTheme.purpleGradient,
                boxShadow: [
                  BoxShadow(
                    color: AppTheme.cosmicAccentPurple.withValues(alpha: 0.5),
                    blurRadius: 8,
                  ),
                ],
              ),
              child: const Icon(
                Icons.record_voice_over_rounded,
                color: Colors.white,
                size: 18,
              ),
            ),
            const SizedBox(width: 8),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Live AI Voice Translate',
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    '● Real-Time AI Engine',
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: AppTheme.cosmicAccentCyan,
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          // Language selector chip
          GestureDetector(
            onTap: _openLanguageSelector,
            child: Container(
              margin: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: AppTheme.cosmicCardBorder,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppTheme.cosmicAccentCyan.withValues(alpha: 0.5)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.translate, color: AppTheme.cosmicAccentCyan, size: 14),
                  const SizedBox(width: 6),
                  Text(
                    '$_sourceLang ⇄ $_targetLang',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.white70),
            tooltip: 'Refresh Users',
            onPressed: () => state.loadUsers(),
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: AppTheme.cosmicAccentCyan,
          indicatorWeight: 3,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white38,
          labelStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
          tabs: const [
            Tab(icon: Icon(Icons.call, size: 18), text: '1-on-1 AI Call'),
            Tab(icon: Icon(Icons.interpreter_mode, size: 18), text: 'Live Interpreter'),
            Tab(icon: Icon(Icons.groups_rounded, size: 18), text: 'AI Rooms & Spaces'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          // Tab 1: 1-on-1 AI Voice & Video Calling (The core calling translator!)
          _buildCallingContactsTab(context, contacts, state),

          // Tab 2: Live Face-to-Face Speech-to-Speech Interpreter
          _buildLiveInterpreterTab(context),

          // Tab 3: Multi-Party AI Voice & Video Rooms
          _buildRoomsAndSpacesTab(context),
        ],
      ),
    );
  }

  // -------------------------------------------------------------
  // Tab 1: Contacts Calling Directory
  // -------------------------------------------------------------
  Widget _buildCallingContactsTab(
    BuildContext context,
    List<AppUser> contacts,
    AppState state,
  ) {
    return Column(
      children: [
        // Live Engine Status Banner
        Container(
          width: double.infinity,
          margin: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                const Color(0xFF6366F1).withValues(alpha: 0.25),
                const Color(0xFF06B6D4).withValues(alpha: 0.15),
              ],
            ),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppTheme.cosmicAccentCyan.withValues(alpha: 0.3)),
          ),
          child: Row(
            children: [
              const Icon(Icons.graphic_eq, color: AppTheme.cosmicAccentCyan, size: 22),
              const SizedBox(width: 10),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'AI Speech-to-Speech Translation Active',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      'Tap Audio or Video Call on any user to speak with live translation',
                      style: TextStyle(color: Colors.white70, fontSize: 10),
                    ),
                  ],
                ),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.cosmicAccentPurple,
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  minimumSize: Size.zero,
                ),
                onPressed: _openLanguageSelector,
                child: const Text('Change Lang', style: TextStyle(fontSize: 10, color: Colors.white)),
              ),
            ],
          ),
        ),

        // Search Bar
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: TextField(
            controller: _searchController,
            style: const TextStyle(color: Colors.white, fontSize: 13),
            onChanged: (val) => setState(() => _searchQuery = val),
            decoration: InputDecoration(
              hintText: 'Search user to call with live AI translation...',
              hintStyle: const TextStyle(color: Colors.white38, fontSize: 13),
              prefixIcon: const Icon(Icons.search, color: Colors.white38, size: 20),
              filled: true,
              fillColor: AppTheme.cosmicCardBg,
              contentPadding: const EdgeInsets.symmetric(vertical: 10),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: AppTheme.cosmicCardBorder),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: AppTheme.cosmicCardBorder),
              ),
            ),
          ),
        ),

        // Contact List
        Expanded(
          child: RefreshIndicator(
            onRefresh: state.loadUsers,
            color: AppTheme.cosmicAccentCyan,
            child: contacts.isEmpty
                ? ListView(
                    children: [
                      const SizedBox(height: 60),
                      Icon(Icons.people_outline, color: Colors.white.withValues(alpha: 0.3), size: 64),
                      const SizedBox(height: 12),
                      const Center(
                        child: Text(
                          'No contacts found',
                          style: TextStyle(color: Colors.white70, fontSize: 15, fontWeight: FontWeight.bold),
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Center(
                        child: Text(
                          'Register another account to test live translated calls',
                          style: TextStyle(color: Colors.white38, fontSize: 12),
                        ),
                      ),
                      const SizedBox(height: 20),
                      Center(
                        child: OutlinedButton.icon(
                          icon: const Icon(Icons.refresh, size: 16),
                          label: const Text('Reload Users'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppTheme.cosmicAccentCyan,
                            side: const BorderSide(color: AppTheme.cosmicAccentCyan),
                          ),
                          onPressed: state.loadUsers,
                        ),
                      ),
                    ],
                  )
                : ListView.separated(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    itemCount: contacts.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final user = contacts[index];
                      return _buildContactCallCard(context, user);
                    },
                  ),
          ),
        ),
      ],
    );
  }

  Widget _buildContactCallCard(BuildContext context, AppUser user) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppTheme.cosmicCardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.cosmicCardBorder),
      ),
      child: Row(
        children: [
          // Avatar
          Stack(
            children: [
              CircleAvatar(
                radius: 24,
                backgroundColor: AppTheme.cosmicAccentPurple.withValues(alpha: 0.3),
                backgroundImage: (user.avatarUrl != null &&
                        user.avatarUrl!.isNotEmpty &&
                        !user.avatarUrl!.contains('i.pravatar.cc'))
                    ? NetworkImage(user.avatarUrl!)
                    : null,
                child: (user.avatarUrl == null ||
                        user.avatarUrl!.isEmpty ||
                        user.avatarUrl!.contains('i.pravatar.cc'))
                    ? Text(
                        user.displayName.isNotEmpty
                            ? user.displayName.trim()[0].toUpperCase()
                            : 'U',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      )
                    : null,
              ),
              Positioned(
                bottom: 0,
                right: 0,
                child: Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(
                    color: const Color(0xFF10B981),
                    shape: BoxShape.circle,
                    border: Border.all(color: AppTheme.cosmicCardBg, width: 2),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(width: 12),

          // User Info & Language Pair
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  user.displayName,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 2),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: const Color(0xFF6366F1).withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        '${user.preferredSourceLanguage.isNotEmpty ? user.preferredSourceLanguage : "bn"} ➔ ${user.preferredTargetLanguage.isNotEmpty ? user.preferredTargetLanguage : "en"}',
                        style: const TextStyle(
                          color: AppTheme.cosmicAccentCyan,
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Action 1: Live AI Audio Call
          Container(
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF10B981), Color(0xFF059669)],
              ),
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF10B981).withValues(alpha: 0.4),
                  blurRadius: 8,
                ),
              ],
            ),
            child: IconButton(
              icon: const Icon(Icons.call, color: Colors.white, size: 20),
              tooltip: 'Start Live AI Voice Call',
              onPressed: () {
                PlatformAudioBridge.resumeWebAudio();
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => CallScreen.outgoing(
                      remoteUser: user,
                      isVideo: false,
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(width: 8),

          // Action 2: Live AI Video Call
          Container(
            decoration: BoxDecoration(
              gradient: AppTheme.purpleGradient,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: AppTheme.cosmicAccentPurple.withValues(alpha: 0.4),
                  blurRadius: 8,
                ),
              ],
            ),
            child: IconButton(
              icon: const Icon(Icons.videocam, color: Colors.white, size: 20),
              tooltip: 'Start Live AI Video Call',
              onPressed: () {
                PlatformAudioBridge.resumeWebAudio();
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => CallScreen.outgoing(
                      remoteUser: user,
                      isVideo: true,
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(width: 8),

          // Action 3: Translated Chat
          IconButton(
            icon: const Icon(Icons.chat_bubble_outline, color: Colors.white70, size: 20),
            tooltip: 'Live Translated Chat',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => ChatScreen(
                    remoteUser: user,
                    onStartCall: (targetUser, isVideo) {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => CallScreen.outgoing(
                            remoteUser: targetUser,
                            isVideo: isVideo,
                          ),
                        ),
                      );
                    },
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  // -------------------------------------------------------------
  // Tab 2: Live Face-to-Face Speech & Text Interpreter
  // -------------------------------------------------------------
  Widget _buildLiveInterpreterTab(BuildContext context) {
    return LiveInterpreterPanel(
      sourceLang: _sourceLang,
      targetLang: _targetLang,
      onOpenLanguageSelector: _openLanguageSelector,
      onSwapLanguages: () async {
        final appState = context.read<AppState>();
        setState(() {
          final temp = _sourceLang;
          _sourceLang = _targetLang;
          _targetLang = temp;
        });
        await appState.updateLanguagesAndRegion(_sourceLang, _targetLang);
      },
    );
  }

  // -------------------------------------------------------------
  // Tab 3: Multi-Party AI Voice & Video Rooms & Spaces
  // -------------------------------------------------------------
  Widget _buildRoomsAndSpacesTab(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _buildRoomFeatureCard(
          context,
          icon: Icons.graphic_eq,
          iconColor: const Color(0xFF10B981),
          title: '🎙️ AI Voice Room (Clubhouse Style)',
          subtitle: 'Create or join a live multi-speaker audio room with simultaneous speech-to-speech translation.',
          badge: 'Live Audio',
          onTap: () {
            Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const VoiceRoomScreen()),
            );
          },
        ),
        const SizedBox(height: 14),
        _buildRoomFeatureCard(
          context,
          icon: Icons.videocam,
          iconColor: const Color(0xFFF59E0B),
          title: '📹 Multi-Party AI Video Conference',
          subtitle: 'WebRTC video conference room with real-time multi-lingual subtitles and speech translation.',
          badge: 'Video Conference',
          onTap: () {
            Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const VideoRoomScreen()),
            );
          },
        ),
        const SizedBox(height: 14),
        _buildRoomFeatureCard(
          context,
          icon: Icons.grid_view_rounded,
          iconColor: const Color(0xFF8B5CF6),
          title: '🪐 Translation Space Hub',
          subtitle: 'Collaborative spaces with multi-lingual audio logs, active speaker telemetry, and invite codes.',
          badge: 'Universal Space',
          onTap: () {
            Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const SpaceDetailsScreen()),
            );
          },
        ),
        const SizedBox(height: 14),
        _buildRoomFeatureCard(
          context,
          icon: Icons.meeting_room_rounded,
          iconColor: const Color(0xFF10B981),
          title: '🌍 Active Voice & Video Rooms',
          subtitle: 'Browse and join live multi-country translation rooms hosted by global speakers.',
          badge: 'Public Rooms',
          onTap: () {
            Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const ActiveRoomsScreen()),
            );
          },
        ),
      ],
    );
  }

  Widget _buildRoomFeatureCard(
    BuildContext context, {
    required IconData icon,
    required Color iconColor,
    required String title,
    required String subtitle,
    required String badge,
    required VoidCallback onTap,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.cosmicCardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.cosmicCardBorder),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: iconColor.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(icon, color: iconColor, size: 28),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              title,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: iconColor.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              badge,
                              style: TextStyle(
                                color: iconColor,
                                fontSize: 9,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        subtitle,
                        style: const TextStyle(color: Colors.white60, fontSize: 11, height: 1.3),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                const Icon(Icons.arrow_forward_ios, color: Colors.white24, size: 14),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
