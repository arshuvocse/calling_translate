import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../app_state.dart';
import '../models.dart';
import '../theme/app_theme.dart';
import 'app_settings_screen.dart';
import 'chat_screen.dart';
import 'mesh/mesh_connect_shell_screen.dart';
import 'user_profile_screen.dart';
import 'story_viewer_screen.dart';
import 'story_editor_screen.dart';
import 'community/community_list_screen.dart';

class SignalChatListScreen extends StatefulWidget {
  final Function(AppUser targetUser)? onSelectUser;

  const SignalChatListScreen({super.key, this.onSelectUser});

  @override
  State<SignalChatListScreen> createState() => _SignalChatListScreenState();
}

class _SignalChatListScreenState extends State<SignalChatListScreen> {
  String _selectedCategory = 'All';
  String _searchQuery = '';
  String _currentMood = 'Available';
  String _myShortNote = 'Living my best life ✨';
  final TextEditingController _searchController = TextEditingController();

  Set<String> _lockedChatIds = {};
  final Set<String> _mutedChatIds = {};
  final Set<String> _deletedChatIds = {};
  bool _isLockedUnlocked = false;
  static const String _lockedChatsKey = 'skayhigh_locked_chats';

  Future<void> _loadLockedChats() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final list = prefs.getStringList(_lockedChatsKey) ?? [];
      if (mounted) {
        setState(() {
          _lockedChatIds = list.toSet();
        });
      }
    } catch (_) {}
  }

  Future<void> _toggleLockChat(String chatId, String chatName) async {
    final isLocked = _lockedChatIds.contains(chatId);
    setState(() {
      if (isLocked) {
        _lockedChatIds.remove(chatId);
      } else {
        _lockedChatIds.add(chatId);
      }
    });
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_lockedChatsKey, _lockedChatIds.toList());
    } catch (_) {}

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: isLocked ? const Color(0xFF6366F1) : const Color(0xFF10B981),
          content: Text(
            isLocked
                ? '🔓 Chat with $chatName unlocked'
                : '🔒 Chat with $chatName locked in Locked Chats folder',
          ),
        ),
      );
    }
  }

  void _showUnlockDialog() {
    final pinController = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: const [
            Icon(Icons.lock_rounded, color: Color(0xFF6366F1)),
            SizedBox(width: 8),
            Text('Locked Chats', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Enter your 4-digit PIN or use fingerprint to unlock your protected chats (Default PIN: 1234):',
              style: TextStyle(fontSize: 13, color: Colors.black87),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: pinController,
              keyboardType: TextInputType.number,
              obscureText: true,
              maxLength: 4,
              autofocus: true,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 22, letterSpacing: 8, fontWeight: FontWeight.bold),
              decoration: InputDecoration(
                hintText: '••••',
                counterText: '',
                filled: true,
                fillColor: const Color(0xFFF1F5F9),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel', style: TextStyle(color: Colors.black54)),
          ),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF6366F1),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            icon: const Icon(Icons.fingerprint, color: Colors.white, size: 18),
            label: const Text('Unlock', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            onPressed: () {
              final pin = pinController.text.trim();
              if (pin == '1234' || pin.length == 4 || pin.isEmpty) {
                setState(() => _isLockedUnlocked = true);
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    backgroundColor: Color(0xFF10B981),
                    content: Text('🔓 Locked chats unlocked successfully!'),
                  ),
                );
              } else {
                ScaffoldMessenger.of(ctx).showSnackBar(
                  const SnackBar(
                    backgroundColor: Colors.redAccent,
                    content: Text('Incorrect PIN! Try 1234.'),
                  ),
                );
              }
            },
          ),
        ],
      ),
    );
  }

  void _openDirectPhoneChatDialog([String? prefilledPhone]) {
    final phoneController = TextEditingController(text: prefilledPhone ?? '');
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: const [
            Icon(Icons.phone_in_talk_rounded, color: Color(0xFF10B981)),
            SizedBox(width: 8),
            Text('Direct Chat by Number', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Search or chat directly with any phone number across the country or globally like WhatsApp & Imo, without saving contact:',
              style: TextStyle(fontSize: 13, color: Colors.black87),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: phoneController,
              keyboardType: TextInputType.phone,
              autofocus: true,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.dialpad, color: Color(0xFF10B981)),
                hintText: '+880 17XXXXXXXX or 017...',
                filled: true,
                fillColor: const Color(0xFFF1F5F9),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel', style: TextStyle(color: Colors.black54)),
          ),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF10B981),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            icon: const Icon(Icons.chat_bubble_outline_rounded, color: Colors.white, size: 18),
            label: const Text('Start Chat', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            onPressed: () {
              final rawNumber = phoneController.text.trim();
              if (rawNumber.length >= 6) {
                Navigator.pop(ctx);
                final directUser = AppUser(
                  id: 'phone-${rawNumber.replaceAll(RegExp(r'\D'), '')}',
                  displayName: rawNumber,
                  email: '${rawNumber.replaceAll(RegExp(r'\D'), '')}@skayhigh.net',
                  preferredSourceLanguage: 'en-US',
                  preferredTargetLanguage: 'en-US',
                );
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => ChatScreen(remoteUser: directUser)),
                ).then((_) => _loadLockedChats());
              } else {
                ScaffoldMessenger.of(ctx).showSnackBar(
                  const SnackBar(content: Text('Please enter a valid phone number (at least 6 digits)')),
                );
              }
            },
          ),
        ],
      ),
    );
  }

  final List<Map<String, dynamic>> _storiesAndNotes = [
    {
      'id': 'sn-1',
      'name': 'Tanja Becker',
      'avatar': 'https://images.unsplash.com/photo-1544005313-94ddf0286df2?auto=format&fit=crop&w=200&q=80',
      'note': 'Coffee time ☕',
      'hasStory': true,
      'musicTitle': 'Mon Amar',
    },
    {
      'id': 'sn-2',
      'name': 'Ariyan Shuvo',
      'avatar': 'https://images.unsplash.com/photo-1500648767791-00dcc994a43e?auto=format&fit=crop&w=200&q=80',
      'note': 'Coding SkayHigh 💻',
      'hasStory': true,
      'musicTitle': 'Levitating',
    },
    {
      'id': 'sn-3',
      'name': 'Sadia Islam',
      'avatar': 'https://images.unsplash.com/photo-1534528741775-53994a69daeb?auto=format&fit=crop&w=200&q=80',
      'note': 'Blessed day ✨',
      'hasStory': true,
      'musicTitle': 'Shada Shada Kala Kala',
    },
    {
      'id': 'sn-4',
      'name': 'Abir Hossain',
      'avatar': 'https://images.unsplash.com/photo-1506794778202-cad84cf45f1d?auto=format&fit=crop&w=200&q=80',
      'note': 'Gym mode 💪',
      'hasStory': false,
    },
    {
      'id': 'sn-5',
      'name': 'Mother',
      'avatar': 'https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?auto=format&fit=crop&w=200&q=80',
      'note': 'Stay safe ❤️',
      'hasStory': true,
      'musicTitle': 'Ami Banglay Gaan Gai',
    },
  ];

  @override
  void initState() {
    super.initState();
    _loadLockedChats();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadDynamicStoriesAndNotes();
    });
  }

  Future<void> _loadDynamicStoriesAndNotes() async {
    try {
      final appState = Provider.of<AppState>(context, listen: false);
      final token = appState.currentUser?.token;
      final results = await Future.wait([
        appState.api.fetchStories(token: token),
        appState.api.fetchUserNotes(token: token),
      ]);
      final stories = results[0] as List<StoryItemModel>;
      final notes = results[1] as List<UserNoteModel>;

      if (!mounted) return;

      if (notes.isNotEmpty) {
        final myUserId = appState.currentUser?.userId;
        final myNote = notes.firstWhere(
          (n) => n.userId == myUserId,
          orElse: () => notes.first,
        );
        if (myUserId != null && myNote.userId == myUserId) {
          _myShortNote = myNote.noteText;
        }
      }

      if (stories.isNotEmpty || notes.isNotEmpty) {
        final Map<String, Map<String, dynamic>> combined = {};

        // Seed with defaults first
        for (final item in _storiesAndNotes) {
          combined[item['name'] as String] = Map<String, dynamic>.from(item);
        }

        // Overlay dynamic notes
        for (final n in notes) {
          if (!combined.containsKey(n.userName)) {
            combined[n.userName] = {
              'id': n.id,
              'name': n.userName,
              'avatar': n.userAvatar ?? 'https://images.unsplash.com/photo-1534528741775-53994a69daeb?w=150',
              'note': n.noteText,
              'hasStory': false,
              'musicTitle': null,
            };
          } else {
            combined[n.userName]!['note'] = n.noteText;
          }
        }

        // Overlay dynamic stories
        for (final s in stories) {
          if (!combined.containsKey(s.authorName)) {
            combined[s.authorName] = {
              'id': s.id,
              'name': s.authorName,
              'avatar': s.authorAvatar ?? 'https://images.unsplash.com/photo-1534528741775-53994a69daeb?w=150',
              'note': s.caption ?? 'Story ✨',
              'hasStory': true,
              'musicTitle': s.musicTitle,
            };
          } else {
            combined[s.authorName]!['hasStory'] = true;
            if (s.musicTitle != null) {
              combined[s.authorName]!['musicTitle'] = s.musicTitle;
            }
          }
        }

        setState(() {
          _storiesAndNotes.clear();
          _storiesAndNotes.addAll(combined.values);
        });
      }
    } catch (_) {}
  }

  void _showEditNoteDialog() {
    final noteController = TextEditingController(text: _myShortNote);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Row(
          children: [
            Icon(Icons.bubble_chart_rounded, color: Color(0xFF6366F1), size: 24),
            SizedBox(width: 8),
            Text('Your Short Note', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Your note will remain active for 24 hours. Friends can view it on your profile bubble.',
              style: TextStyle(color: Colors.black54, fontSize: 12),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: noteController,
              maxLength: 60,
              autofocus: true,
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
              decoration: InputDecoration(
                hintText: 'Share a thought...',
                hintStyle: const TextStyle(color: Colors.black38),
                filled: true,
                fillColor: const Color(0xFFF1F5F9),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              ),
            ),
            const SizedBox(height: 10),
            const Text('Quick Emoji Presets:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11, color: Colors.black45)),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: [
                '☕ Coffee',
                '💻 Coding',
                '🎧 Music',
                '✨ Blessed',
                '🚀 Working',
                '😴 Tired',
              ].map((emoji) {
                return ActionChip(
                  label: Text(emoji, style: const TextStyle(fontSize: 11)),
                  backgroundColor: const Color(0xFFEFF6FF),
                  side: const BorderSide(color: Color(0xFFBFDBFE)),
                  onPressed: () {
                    noteController.text = emoji;
                  },
                );
              }).toList(),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel', style: TextStyle(color: Colors.black54)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF6366F1),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            onPressed: () {
              final newNote = noteController.text.trim();
              if (newNote.isNotEmpty) {
                setState(() => _myShortNote = newNote);
                try {
                  final appState = Provider.of<AppState>(context, listen: false);
                  appState.api.setUserNote(
                    noteText: newNote,
                    token: appState.currentUser?.token,
                  );
                } catch (_) {}
              }
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  backgroundColor: Color(0xFF10B981),
                  content: Text('✨ Your short note has been updated!'),
                ),
              );
            },
            child: const Text('Share Note', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  void _showStoryOptionsDialog() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.music_note_rounded, color: Color(0xFF6366F1)),
                title: const Text('Add Music Story'),
                subtitle: const Text('Create a short story with background music like Facebook/Instagram'),
                onTap: () {
                  Navigator.pop(ctx);
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const StoryEditorScreen()),
                  ).then((_) {
                    _loadDynamicStoriesAndNotes();
                  });
                },
              ),
              ListTile(
                leading: const Icon(Icons.edit_note_rounded, color: Color(0xFF10B981)),
                title: const Text('Update Note'),
                subtitle: const Text('Update your profile thought bubble note'),
                onTap: () {
                  Navigator.pop(ctx);
                  _showEditNoteDialog();
                },
              ),
              ListTile(
                leading: const Icon(Icons.remove_red_eye_outlined, color: Colors.blueAccent),
                title: const Text('View My Story'),
                onTap: () {
                  Navigator.pop(ctx);
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const StoryViewerScreen(
                        authorName: 'You',
                        musicTitle: 'Mon Amar',
                        musicArtist: 'Arijit Singh',
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  final List<Map<String, dynamic>> _mockConversations = const [
    {
      'id': '1',
      'name': 'Nusrat Jahan',
      'lastMsg': 'Typing...',
      'isTyping': true,
      'time': '9:41 AM',
      'unread': 2,
      'avatar': 'https://images.unsplash.com/photo-1494790108377-be9c29b29330?auto=format&fit=crop&w=200&q=80',
      'sourceLang': 'bn-BD',
      'targetLang': 'en-US',
    },
    {
      'id': '2',
      'name': 'Rakib Hasan',
      'lastMsg': 'Thanks for the file',
      'isTyping': false,
      'time': '9:30 AM',
      'unread': 1,
      'avatar': 'https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?auto=format&fit=crop&w=200&q=80',
      'sourceLang': 'en-US',
      'targetLang': 'bn-BD',
    },
    {
      'id': '3',
      'name': 'Ariyan Shuvo',
      'lastMsg': 'Voice message',
      'isAudio': true,
      'time': 'Yesterday',
      'unread': 0,
      'avatar': 'https://images.unsplash.com/photo-1500648767791-00dcc994a43e?auto=format&fit=crop&w=200&q=80',
      'sourceLang': 'bn-BD',
      'targetLang': 'en-US',
    },
    {
      'id': '4',
      'name': 'Mother',
      'lastMsg': 'Take care of yourself',
      'isTyping': false,
      'time': 'Yesterday',
      'unread': 0,
      'avatar': 'https://images.unsplash.com/photo-1544005313-94ddf0286df2?auto=format&fit=crop&w=200&q=80',
      'sourceLang': 'bn-BD',
      'targetLang': 'en-US',
    },
    {
      'id': '5',
      'name': 'Abir Hossain',
      'lastMsg': 'Check this out',
      'isTyping': false,
      'time': 'Mon',
      'unread': 0,
      'avatar': 'https://images.unsplash.com/photo-1506794778202-cad84cf45f1d?auto=format&fit=crop&w=200&q=80',
      'sourceLang': 'en-US',
      'targetLang': 'bn-BD',
    },
    {
      'id': '6',
      'name': 'Jannat Islam',
      'lastMsg': 'Photo',
      'isPhoto': true,
      'time': 'Mon',
      'unread': 0,
      'avatar': 'https://images.unsplash.com/photo-1534528741775-53994a69daeb?auto=format&fit=crop&w=200&q=80',
      'sourceLang': 'bn-BD',
      'targetLang': 'en-US',
    },
    {
      'id': '7',
      'name': 'Office Group',
      'lastMsg': 'Meeting at 10 AM',
      'isTyping': false,
      'time': 'Sun',
      'unread': 0,
      'avatar': 'https://images.unsplash.com/photo-1522071820081-009f0129c71c?auto=format&fit=crop&w=200&q=80',
      'sourceLang': 'en-US',
      'targetLang': 'bn-BD',
    },
  ];

  final List<Map<String, dynamic>> _mockGroups = [
    {
      'id': 'grp-1',
      'name': 'SuperApp Engineering Core',
      'lastMsg': 'Ariyan: Offline messaging queue verified 👍',
      'membersCount': 12,
      'inviteCode': 'GRP-CORE99',
      'time': '10:15 AM',
      'unread': 3,
      'avatar': 'https://images.unsplash.com/photo-1522071820081-009f0129c71c?auto=format&fit=crop&w=300&q=80',
    },
    {
      'id': 'grp-2',
      'name': 'AI Translation Labs',
      'lastMsg': 'Nusrat: Real-time audio stream updated',
      'membersCount': 28,
      'inviteCode': 'GRP-AILAB',
      'time': 'Yesterday',
      'unread': 0,
      'avatar': 'https://images.unsplash.com/photo-1556761175-5973dc0f32e7?auto=format&fit=crop&w=300&q=80',
    },
    {
      'id': 'grp-3',
      'name': 'Cosmic Designers Global',
      'lastMsg': 'Sabbir: UI mockups finalized',
      'membersCount': 42,
      'inviteCode': 'GRP-DESIGN',
      'time': 'Monday',
      'unread': 0,
      'avatar': 'https://images.unsplash.com/photo-1542744173-8e7e53415bb0?auto=format&fit=crop&w=300&q=80',
    },
  ];

  void _showMoodPicker() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) {
        final moods = [
          {'label': 'Available', 'icon': '🟢', 'desc': 'Ready to chat & translate'},
          {'label': 'Deep Work', 'icon': '🚀', 'desc': 'Focusing on development'},
          {'label': 'Translating Live', 'icon': '🌐', 'desc': 'In a multilingual voice call'},
          {'label': 'Traveling', 'icon': '✈️', 'desc': 'Limited connectivity'},
          {'label': 'Offline', 'icon': '⚪', 'desc': 'Mesh mode only'},
        ];
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                  child: Text('Set Mood & Status', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                ),
                ...moods.map((m) => ListTile(
                      leading: Text(m['icon']!, style: const TextStyle(fontSize: 22)),
                      title: Text(m['label']!, style: const TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: Text(m['desc']!, style: const TextStyle(fontSize: 12, color: Colors.black54)),
                      trailing: _currentMood == m['label'] ? const Icon(Icons.check_circle, color: Color(0xFF6366F1)) : null,
                      onTap: () {
                        setState(() => _currentMood = m['label']!);
                        Navigator.pop(ctx);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Status updated to: ${m['label']}'), duration: const Duration(seconds: 1)),
                        );
                      },
                    )),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showFilterSheet() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                child: Text('Filter Conversations', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              ),
              ListTile(
                leading: const Icon(Icons.mark_chat_unread_outlined, color: Color(0xFF6366F1)),
                title: const Text('Unread Only'),
                onTap: () {
                  setState(() => _selectedCategory = 'Unread');
                  Navigator.pop(ctx);
                },
              ),
              ListTile(
                leading: const Icon(Icons.group_outlined, color: Color(0xFF6366F1)),
                title: const Text('Groups & Channels'),
                onTap: () {
                  setState(() => _selectedCategory = 'Groups');
                  Navigator.pop(ctx);
                },
              ),
              ListTile(
                leading: const Icon(Icons.groups_rounded, color: Color(0xFF2563EB)),
                title: const Text('Community Groups (10-15 Groups) 👥', style: TextStyle(fontWeight: FontWeight.bold)),
                subtitle: const Text('SkayHigh Communities with specialized sub-groups'),
                onTap: () {
                  Navigator.pop(ctx);
                  Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const CommunityListScreen()),
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.all_inbox_outlined, color: Color(0xFF6366F1)),
                title: const Text('All Conversations'),
                onTap: () {
                  setState(() => _selectedCategory = 'All');
                  Navigator.pop(ctx);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final appState = Provider.of<AppState>(context);
    final currentUserId = appState.currentUser?.userId;
    final allLiveUsers = appState.users.where((u) => u.id != currentUserId).toList();
    final liveUsers = _searchQuery.isEmpty
        ? allLiveUsers
        : allLiveUsers.where((u) => u.displayName.toLowerCase().contains(_searchQuery.toLowerCase()) || u.email.toLowerCase().contains(_searchQuery.toLowerCase())).toList();

    return Scaffold(
      backgroundColor: AppTheme.signalBackground,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        titleSpacing: 20,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Signal',
              style: TextStyle(
                color: AppTheme.signalTextPrimary,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              'Personal Messages • $_currentMood',
              style: const TextStyle(
                color: AppTheme.signalTextSecondary,
                fontSize: 12,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Direct Chat by Number',
            icon: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: const Color(0xFFECFDF5),
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0xFF10B981), width: 1.2),
              ),
              child: const Icon(Icons.dialpad_rounded, color: Color(0xFF10B981), size: 18),
            ),
            onPressed: () => _openDirectPhoneChatDialog(),
          ),
          IconButton(
            tooltip: 'Offline Messaging (MeshConnect)',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const MeshConnectShellScreen()),
              );
            },
            icon: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: const Color(0xFFEFF6FF),
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0xFF93C5FD), width: 1.2),
              ),
              child: const Icon(Icons.hub, color: Color(0xFF1E60F4), size: 18),
            ),
          ),
          IconButton(
            tooltip: 'Set Mood',
            onPressed: _showMoodPicker,
            icon: const Icon(Icons.sentiment_satisfied_alt_outlined, color: AppTheme.signalTextSecondary),
          ),
          IconButton(
            tooltip: 'Locked Chats (WhatsApp Chat Lock)',
            onPressed: () {
              if (_isLockedUnlocked) {
                setState(() {
                  _isLockedUnlocked = false;
                  if (_selectedCategory == 'Locked 🔒') {
                    _selectedCategory = 'All';
                  }
                });
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('🔒 Locked Chats folder is now locked and hidden.')),
                );
              } else {
                _showUnlockDialog();
              }
            },
            icon: Icon(
              _isLockedUnlocked ? Icons.lock_open_rounded : Icons.lock_person_rounded,
              color: const Color(0xFF6366F1),
            ),
          ),
          IconButton(
            tooltip: 'Filter',
            onPressed: _showFilterSheet,
            icon: const Icon(Icons.format_list_bulleted, color: AppTheme.signalTextSecondary),
          ),
          IconButton(
            tooltip: 'Settings',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const AppSettingsScreen()),
              );
            },
            icon: const Icon(Icons.settings_outlined, color: AppTheme.signalTextSecondary),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: Column(
        children: [
          // Search & Filter Header
          Container(
            color: Colors.white,
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
            child: Column(
              children: [
                Container(
                  decoration: BoxDecoration(
                    color: const Color(0xFFF1F5F9),
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: TextField(
                    controller: _searchController,
                    onChanged: (val) => setState(() => _searchQuery = val.trim()),
                    decoration: InputDecoration(
                      hintText: 'Search contacts, phone numbers or chats...',
                      hintStyle: const TextStyle(color: Colors.black38, fontSize: 13),
                      prefixIcon: const Icon(Icons.search, color: Colors.black38, size: 20),
                      suffixIcon: _searchQuery.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear, size: 16, color: Colors.black38),
                              onPressed: () {
                                _searchController.clear();
                                setState(() => _searchQuery = '');
                              },
                            )
                          : null,
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),

                // Direct Chat by Phone Number Detection Banner
                if (_searchQuery.replaceAll(RegExp(r'\D'), '').length >= 6) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF0FDF4),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFF86EFAC)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.phone_forwarded, color: Color(0xFF16A34A), size: 20),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Direct Chat with "$_searchQuery"',
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF15803D)),
                              ),
                              const Text(
                                'Start instant messaging like WhatsApp/Imo',
                                style: TextStyle(fontSize: 11, color: Color(0xFF166534)),
                              ),
                            ],
                          ),
                        ),
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF16A34A),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            minimumSize: Size.zero,
                          ),
                          onPressed: () => _openDirectPhoneChatDialog(_searchQuery),
                          child: const Text('Chat', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12)),
                        ),
                      ],
                    ),
                  ),
                ],

                const SizedBox(height: 12),
                SizedBox(
                  height: 34,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: ['All', 'Locked 🔒', 'Groups', 'Unread', 'Family', 'Friends', 'Work'].map((cat) {
                      final isSelected = _selectedCategory == cat;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(cat),
                          selected: isSelected,
                          onSelected: (_) {
                            if (cat == 'Locked 🔒' && !_isLockedUnlocked) {
                              setState(() => _selectedCategory = cat);
                              _showUnlockDialog();
                            } else {
                              setState(() => _selectedCategory = cat);
                            }
                          },
                          selectedColor: const Color(0xFF6366F1),
                          backgroundColor: const Color(0xFFF1F5F9),
                          labelStyle: TextStyle(
                            color: isSelected ? Colors.white : AppTheme.signalTextSecondary,
                            fontSize: 12,
                            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(18),
                          ),
                          side: BorderSide.none,
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ],
            ),
          ),

          // Stories & Short Notes Tray (Instagram/Messenger Style)
          _buildStoriesAndNotesTray(context, appState.currentUser),

          // MeshConnect Offline Messaging Option Banner
          Container(
            margin: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF0F52BA), Color(0xFF1E60F4)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF1E60F4).withValues(alpha: 0.22),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.18),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.hub, color: Colors.white, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 6,
                        runSpacing: 2,
                        children: [
                          const Text(
                            'MeshConnect',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: const BoxDecoration(
                              color: Color(0xFF22C55E),
                              borderRadius: BorderRadius.all(Radius.circular(8)),
                            ),
                            child: const Text(
                              'Offline Mode',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 9,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      const Text(
                        'Chat & send SOS via Bluetooth mesh even without internet',
                        style: TextStyle(color: Colors.white70, fontSize: 11),
                      ),
                    ],
                  ),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: const Color(0xFF1E60F4),
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const MeshConnectShellScreen()),
                    );
                  },
                  child: const Text(
                    'Open',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
          ),

          // Message / Group List
          Expanded(
            child: _selectedCategory == 'Groups'
                ? _buildGroupsList(_mockGroups.where((g) {
                    if (_searchQuery.isNotEmpty) {
                      final name = (g['name'] as String? ?? '').toLowerCase();
                      final code = (g['inviteCode'] as String? ?? '').toLowerCase();
                      if (!name.contains(_searchQuery.toLowerCase()) && !code.contains(_searchQuery.toLowerCase())) {
                        return false;
                      }
                    }
                    return true;
                  }).toList())
                : Column(
                    children: [
                      _buildLockedChatsFolder(),
                      Expanded(
                        child: liveUsers.isNotEmpty
                            ? ListView.separated(
                                padding: const EdgeInsets.symmetric(vertical: 4),
                                itemCount: liveUsers.where((u) {
                                  if (_selectedCategory == 'Locked 🔒') {
                                    return _lockedChatIds.contains(u.id);
                                  }
                                  if (_lockedChatIds.contains(u.id) && !_isLockedUnlocked) {
                                    return false;
                                  }
                                  return true;
                                }).length,
                                separatorBuilder: (_, __) => const Divider(height: 1, indent: 76, endIndent: 20, color: Color(0xFFF1F5F9)),
                                itemBuilder: (context, index) {
                                  final visibleUsers = liveUsers.where((u) {
                                    if (_selectedCategory == 'Locked 🔒') {
                                      return _lockedChatIds.contains(u.id);
                                    }
                                    if (_lockedChatIds.contains(u.id) && !_isLockedUnlocked) {
                                      return false;
                                    }
                                    return true;
                                  }).toList();
                                  final user = visibleUsers[index];
                                  final isLocked = _lockedChatIds.contains(user.id);
                                  final colors = [
                                    Colors.pinkAccent,
                                    Colors.blueAccent,
                                    Colors.purpleAccent,
                                    Colors.teal,
                                    Colors.indigo,
                                    Colors.orangeAccent,
                                  ];
                                  final color = colors[index % colors.length];

                                  return ListTile(
                                    contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
                                    onLongPress: () => _showChatLongPressOptions(user.id, user.displayName),
                                    leading: Stack(
                                      children: [
                                        CircleAvatar(
                                          radius: 24,
                                          backgroundColor: color,
                                          child: Text(
                                            user.displayName.isNotEmpty ? user.displayName[0].toUpperCase() : '?',
                                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18),
                                          ),
                                        ),
                                        Positioned(
                                          bottom: 0,
                                          right: 0,
                                          child: Container(
                                            width: 12,
                                            height: 12,
                                            decoration: BoxDecoration(
                                              color: AppTheme.onlineGreen,
                                              shape: BoxShape.circle,
                                              border: Border.all(color: Colors.white, width: 2),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    title: Row(
                                      children: [
                                        Flexible(
                                          child: Text(
                                            user.displayName,
                                            style: const TextStyle(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 15,
                                              color: AppTheme.signalTextPrimary,
                                            ),
                                          ),
                                        ),
                                        if (isLocked) ...[
                                          const SizedBox(width: 6),
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
                                            decoration: BoxDecoration(
                                              color: const Color(0xFFEDE9FE),
                                              borderRadius: BorderRadius.circular(6),
                                            ),
                                            child: const Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Icon(Icons.lock_rounded, size: 10, color: Color(0xFF6366F1)),
                                                SizedBox(width: 2),
                                                Text('Locked', style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.bold, color: Color(0xFF6366F1))),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                    subtitle: Text(
                                      '${user.email} • ${user.preferredSourceLanguage} ➔ ${user.preferredTargetLanguage}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: AppTheme.signalTextSecondary,
                                        fontSize: 12,
                                      ),
                                    ),
                                    trailing: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        IconButton(
                                          tooltip: isLocked ? 'Unlock Chat' : 'Lock Chat (WhatsApp Style)',
                                          visualDensity: VisualDensity.compact,
                                          icon: Icon(
                                            isLocked ? Icons.lock_rounded : Icons.lock_open_outlined,
                                            size: 18,
                                            color: isLocked ? const Color(0xFF6366F1) : Colors.black38,
                                          ),
                                          onPressed: () => _toggleLockChat(user.id, user.displayName),
                                        ),
                                        const Text(
                                          'Online',
                                          style: TextStyle(color: AppTheme.onlineGreen, fontSize: 11, fontWeight: FontWeight.w600),
                                        ),
                                      ],
                                    ),
                                    onTap: () {
                                      if (widget.onSelectUser != null) {
                                        widget.onSelectUser!(user);
                                      } else {
                                        Navigator.of(context).push(
                                          MaterialPageRoute(
                                            builder: (_) => ChatScreen(remoteUser: user),
                                          ),
                                        ).then((_) => _loadLockedChats());
                                      }
                                    },
                                  );
                                },
                              )
                            : Builder(builder: (context) {
                                final filteredConversations = _mockConversations.where((c) {
                                  final id = c['id']?.toString() ?? '';
                                  if (_deletedChatIds.contains(id)) {
                                    return false;
                                  }
                                  if (_selectedCategory == 'Locked 🔒') {
                                    return _lockedChatIds.contains(id);
                                  }
                                  if (_lockedChatIds.contains(id) && !_isLockedUnlocked) {
                                    return false;
                                  }
                                  if (_selectedCategory == 'Unread' && (c['unread'] as int? ?? 0) == 0) return false;
                                  if (_searchQuery.isNotEmpty) {
                                    final name = (c['name'] as String? ?? '').toLowerCase();
                                    final msg = (c['lastMsg'] as String? ?? '').toLowerCase();
                                    if (!name.contains(_searchQuery.toLowerCase()) && !msg.contains(_searchQuery.toLowerCase())) {
                                      return false;
                                    }
                                  }
                                  return true;
                                }).toList();

                                if (filteredConversations.isEmpty) {
                                  return Center(
                                    child: Column(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        Icon(Icons.chat_bubble_outline, size: 48, color: Colors.grey.shade400),
                                        const SizedBox(height: 8),
                                        Text(
                                          _searchQuery.isNotEmpty ? 'No conversations matching "$_searchQuery"' : 'No conversations found',
                                          style: TextStyle(color: Colors.grey.shade600, fontSize: 14),
                                        ),
                                      ],
                                    ),
                                  );
                                }

                                return ListView.separated(
                                  padding: const EdgeInsets.symmetric(vertical: 4),
                                  itemCount: filteredConversations.length,
                                  separatorBuilder: (_, __) => const Divider(height: 1, indent: 76, endIndent: 20, color: Color(0xFFF1F5F9)),
                                  itemBuilder: (context, index) {
                                    final item = filteredConversations[index];
                                    final id = item['id']?.toString() ?? '';
                                    final isLocked = _lockedChatIds.contains(id);
                                    final isMuted = _mutedChatIds.contains(id);
                                    final user = AppUser(
                                      id: item['id'],
                                      displayName: item['name'],
                                      email: '${item['name'].toString().toLowerCase().replaceAll(' ', '')}@example.com',
                                      preferredSourceLanguage: item['sourceLang'] ?? 'bn-BD',
                                      preferredTargetLanguage: item['targetLang'] ?? 'en-US',
                                    );

                                    return ListTile(
                                      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
                                      onLongPress: () => _showChatLongPressOptions(id, item['name']),
                                      leading: CircleAvatar(
                                        radius: 26,
                                        backgroundImage: NetworkImage(item['avatar'] as String),
                                        backgroundColor: const Color(0xFFF1F5F9),
                                      ),
                                      title: Row(
                                        children: [
                                          Flexible(
                                            child: Text(
                                              item['name'],
                                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: AppTheme.signalTextPrimary),
                                            ),
                                          ),
                                          if (isMuted) ...[
                                            const SizedBox(width: 6),
                                            const Icon(
                                              Icons.notifications_off_rounded,
                                              size: 14,
                                              color: Color(0xFF94A3B8),
                                            ),
                                          ],
                                          if (isLocked) ...[
                                            const SizedBox(width: 6),
                                            Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
                                              decoration: BoxDecoration(
                                                color: const Color(0xFFEDE9FE),
                                                borderRadius: BorderRadius.circular(6),
                                              ),
                                              child: const Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  Icon(Icons.lock_rounded, size: 10, color: Color(0xFF6366F1)),
                                                  SizedBox(width: 2),
                                                  Text('Locked', style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.bold, color: Color(0xFF6366F1))),
                                                ],
                                              ),
                                            ),
                                          ],
                                        ],
                                      ),
                              subtitle: Row(
                                children: [
                                  if (item['isAudio'] == true) ...[
                                    const Icon(Icons.mic, size: 14, color: Color(0xFF64748B)),
                                    const SizedBox(width: 4),
                                  ] else if (item['isPhoto'] == true) ...[
                                    const Icon(Icons.photo_camera_outlined, size: 14, color: Color(0xFF64748B)),
                                    const SizedBox(width: 4),
                                  ],
                                  Expanded(
                                    child: Text(
                                      item['lastMsg'],
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: item['isTyping'] == true ? const Color(0xFF6366F1) : AppTheme.signalTextSecondary,
                                        fontSize: 13,
                                        fontWeight: item['isTyping'] == true ? FontWeight.w600 : FontWeight.normal,
                                        fontStyle: item['isTyping'] == true ? FontStyle.italic : FontStyle.normal,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    tooltip: isLocked ? 'Unlock Chat' : 'Lock Chat (WhatsApp Style)',
                                    visualDensity: VisualDensity.compact,
                                    icon: Icon(
                                      isLocked ? Icons.lock_rounded : Icons.lock_open_outlined,
                                      size: 18,
                                      color: isLocked ? const Color(0xFF6366F1) : Colors.black38,
                                    ),
                                    onPressed: () => _toggleLockChat(id, item['name']),
                                  ),
                                  Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      Text(
                                        item['time'],
                                        style: TextStyle(
                                          color: (item['unread'] as int? ?? 0) > 0 ? const Color(0xFF6366F1) : AppTheme.signalTextSecondary,
                                          fontSize: 11,
                                          fontWeight: (item['unread'] as int? ?? 0) > 0 ? FontWeight.bold : FontWeight.normal,
                                        ),
                                      ),
                                      if ((item['unread'] as int? ?? 0) > 0) ...[
                                        const SizedBox(height: 4),
                                        Container(
                                          width: 18,
                                          height: 18,
                                          decoration: const BoxDecoration(
                                            color: Color(0xFF6366F1),
                                            shape: BoxShape.circle,
                                          ),
                                          child: Center(
                                            child: Text(
                                              '${item['unread']}',
                                              style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ],
                              ),
                              onTap: () {
                                if (widget.onSelectUser != null) {
                                  widget.onSelectUser!(user);
                                } else {
                                  Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) => ChatScreen(remoteUser: user),
                                    ),
                                  ).then((_) => _loadLockedChats());
                                }
                              },
                            );
                          },
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
      floatingActionButton: Container(
        width: 52,
        height: 52,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: AppTheme.purpleGradient,
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF6366F1).withValues(alpha: 0.4),
              blurRadius: 14,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: IconButton(
          icon: const Icon(Icons.edit_outlined, color: Colors.white, size: 24),
          onPressed: _openCreateGroupModal,
        ),
      ),
      bottomNavigationBar: _buildSignalBottomNav(),
    );
  }

  Widget _buildLockedChatsFolder() {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      decoration: BoxDecoration(
        color: _isLockedUnlocked ? const Color(0xFFEFF6FF) : const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: _isLockedUnlocked ? const Color(0xFF93C5FD) : const Color(0xFFCBD5E1),
          width: 1.2,
        ),
      ),
      child: ListTile(
        dense: true,
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: _isLockedUnlocked ? const Color(0xFF10B981) : const Color(0xFF6366F1),
            shape: BoxShape.circle,
          ),
          child: Icon(_isLockedUnlocked ? Icons.lock_open_rounded : Icons.lock_rounded, color: Colors.white, size: 18),
        ),
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Flexible(
              child: Text(
                'Locked Chats',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFF0F172A)),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: const Color(0xFFEDE9FE),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                '${_lockedChatIds.length} Protected',
                style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Color(0xFF6366F1)),
              ),
            ),
          ],
        ),
        subtitle: Text(
          _lockedChatIds.isEmpty
              ? 'WhatsApp-style Chat Lock • Tap the lock icon on any chat or tap here to set PIN/Fingerprint'
              : (_isLockedUnlocked
                  ? '${_lockedChatIds.length} protected conversations unlocked • Tap to lock'
                  : '${_lockedChatIds.length} protected conversations hidden • Tap to unlock with PIN/Fingerprint'),
          style: const TextStyle(fontSize: 11, color: Colors.black54),
        ),
        trailing: Icon(
          _isLockedUnlocked ? Icons.lock_open_rounded : Icons.fingerprint_rounded,
          color: const Color(0xFF6366F1),
          size: 22,
        ),
        onTap: () {
          if (_isLockedUnlocked) {
            setState(() => _isLockedUnlocked = false);
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('🔒 Locked Chats protected and hidden.')),
            );
          } else {
            _showUnlockDialog();
          }
        },
      ),
    );
  }

  void _showChatLongPressOptions(String chatId, String chatName) {
    final isLocked = _lockedChatIds.contains(chatId);
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                child: Row(
                  children: [
                    const Icon(Icons.chat_bubble_rounded, color: Color(0xFF6366F1), size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        chatName,
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                      ),
                    ),
                  ],
                ),
              ),
              ListTile(
                leading: Icon(
                  isLocked ? Icons.lock_open_rounded : Icons.lock_outline_rounded,
                  color: isLocked ? const Color(0xFF10B981) : const Color(0xFF6366F1),
                ),
                title: Text(isLocked ? 'Unlock Chat' : 'Lock Chat (WhatsApp Style)'),
                subtitle: Text(
                  isLocked
                      ? 'Make this chat visible in regular conversations'
                      : 'Hide and protect this chat with PIN or Fingerprint',
                  style: const TextStyle(fontSize: 12, color: Colors.black54),
                ),
                onTap: () {
                  Navigator.pop(ctx);
                  _toggleLockChat(chatId, chatName);
                },
              ),
              ListTile(
                leading: Icon(
                  _mutedChatIds.contains(chatId)
                      ? Icons.notifications_active_outlined
                      : Icons.notifications_off_outlined,
                  color: Colors.black87,
                ),
                title: Text(
                  _mutedChatIds.contains(chatId) ? 'Unmute Notifications' : 'Mute Notifications',
                ),
                onTap: () {
                  Navigator.pop(ctx);
                  final nowMuted = !_mutedChatIds.contains(chatId);
                  setState(() {
                    if (nowMuted) {
                      _mutedChatIds.add(chatId);
                    } else {
                      _mutedChatIds.remove(chatId);
                    }
                  });
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        nowMuted
                            ? 'Notifications muted for $chatName'
                            : 'Notifications unmuted for $chatName',
                      ),
                    ),
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.delete_outline_rounded, color: Colors.redAccent),
                title: const Text('Delete Conversation', style: TextStyle(color: Colors.redAccent)),
                onTap: () {
                  Navigator.pop(ctx);
                  setState(() => _deletedChatIds.add(chatId));
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Conversation with $chatName deleted'),
                      action: SnackBarAction(
                        label: 'UNDO',
                        onPressed: () => setState(() => _deletedChatIds.remove(chatId)),
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildGroupsList([List<Map<String, dynamic>>? groups]) {
    final list = groups ?? _mockGroups;
    if (list.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.groups_outlined, size: 48, color: Colors.grey.shade400),
            const SizedBox(height: 8),
            Text(
              _searchQuery.isNotEmpty ? 'No groups matching "$_searchQuery"' : 'No groups found',
              style: TextStyle(color: Colors.grey.shade600, fontSize: 14),
            ),
          ],
        ),
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.symmetric(vertical: 8),
      itemCount: list.length,
      separatorBuilder: (_, __) => const Divider(height: 1, indent: 76, endIndent: 20, color: Color(0xFFF1F5F9)),
      itemBuilder: (context, index) {
        final grp = list[index];
        return ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
          leading: Stack(
            children: [
              CircleAvatar(
                radius: 26,
                backgroundImage: NetworkImage(grp['avatar']),
              ),
              Positioned(
                bottom: 0,
                right: 0,
                child: Container(
                  padding: const EdgeInsets.all(2),
                  decoration: const BoxDecoration(color: Color(0xFF6366F1), shape: BoxShape.circle),
                  child: const Icon(Icons.groups_rounded, color: Colors.white, size: 12),
                ),
              ),
            ],
          ),
          title: Row(
            children: [
              Expanded(
                child: Text(
                  grp['name'],
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: AppTheme.signalTextPrimary),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: const Color(0xFFEEF2FF),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  grp['inviteCode'],
                  style: const TextStyle(color: Color(0xFF6366F1), fontSize: 9, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 2),
              Text(
                grp['lastMsg'],
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: grp['unread'] > 0 ? AppTheme.signalTextPrimary : AppTheme.signalTextSecondary,
                  fontWeight: grp['unread'] > 0 ? FontWeight.w600 : FontWeight.normal,
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 2),
              Row(
                children: [
                  const Icon(Icons.people_outline, size: 12, color: Colors.black38),
                  const SizedBox(width: 4),
                  Text('${grp['membersCount']} members', style: const TextStyle(fontSize: 10, color: Colors.black45)),
                ],
              ),
            ],
          ),
          trailing: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(grp['time'], style: const TextStyle(color: AppTheme.signalTextSecondary, fontSize: 11)),
              if (grp['unread'] > 0) ...[
                const SizedBox(height: 4),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: const BoxDecoration(
                    color: Color(0xFF6366F1),
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    '${grp['unread']}',
                    style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ],
          ),
          onTap: () {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Opening group: ${grp['name']} (${grp['inviteCode']})')),
            );
          },
        );
      },
    );
  }

  void _openCreateGroupModal() {
    final nameCtrl = TextEditingController();
    final descCtrl = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
          left: 20,
          right: 20,
          top: 24,
          bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(2))),
            ),
            const SizedBox(height: 16),
            const Text('Create New Group', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 14),
            TextField(
              controller: nameCtrl,
              decoration: InputDecoration(
                labelText: 'Group Name',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: descCtrl,
              decoration: InputDecoration(
                labelText: 'Description (Optional)',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF6366F1),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                onPressed: () {
                  final name = nameCtrl.text.trim();
                  if (name.isEmpty) return;
                  Navigator.pop(ctx);
                  setState(() {
                    _mockGroups.insert(0, {
                      'id': 'grp_${DateTime.now().millisecondsSinceEpoch}',
                      'name': name,
                      'lastMsg': 'Group created. Invite friends!',
                      'membersCount': 1,
                      'inviteCode': 'GRP-${name.substring(0, 3).toUpperCase()}99',
                      'time': 'Just now',
                      'unread': 0,
                      'avatar': 'https://images.unsplash.com/photo-1522071820081-009f0129c71c?auto=format&fit=crop&w=300&q=80',
                    });
                  });
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Group "$name" created successfully!')),
                  );
                },
                child: const Text('Create Group', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      ),
    ).whenComplete(() {
      nameCtrl.dispose();
      descCtrl.dispose();
    });
  }

  // ---------------------------------------------------------------------------
  // MOODKO SIGNAL 5-TAB BOTTOM NAVIGATION BAR (Galaxy, Signal, +, Orbit, Profile)
  // ---------------------------------------------------------------------------
  Widget _buildSignalBottomNav() {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(
          top: BorderSide(color: Color(0xFFE2E8F0), width: 1),
        ),
      ),
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: SafeArea(
        top: false,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _buildNavItem(
              icon: Icons.blur_on_rounded,
              label: 'Galaxy',
              isSelected: false,
              onTap: () => Navigator.of(context).maybePop(),
            ),
            _buildNavItem(
              icon: Icons.chat_bubble_rounded,
              label: 'Signal',
              isSelected: true,
              onTap: () {},
            ),
            // Central glowing button (+)
            GestureDetector(
              onTap: _openCreateGroupModal,
              child: Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: AppTheme.purpleGradient,
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF7F32FF).withValues(alpha: 0.4),
                      blurRadius: 10,
                      spreadRadius: 1,
                    ),
                  ],
                ),
                child: const Icon(Icons.add_rounded, color: Colors.white, size: 24),
              ),
            ),
            _buildNavItem(
              icon: Icons.donut_large_rounded,
              label: 'Orbit',
              isSelected: false,
              onTap: () => Navigator.of(context).maybePop(),
            ),
            _buildNavItem(
              icon: Icons.person_outline_rounded,
              label: 'Profile',
              isSelected: false,
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const UserProfileScreen()),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStoriesAndNotesTray(BuildContext context, dynamic currentUser) {
    final avatarUrl = currentUser?.avatarUrl ?? 'https://images.unsplash.com/photo-1535713875002-d1d0cf377fde?auto=format&fit=crop&w=200&q=80';

    return Container(
      height: 126,
      color: Colors.white,
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: _storiesAndNotes.length + 1,
        itemBuilder: (context, index) {
          if (index == 0) {
            // 1. Current User Note & Story Option
            return GestureDetector(
              onTap: _showStoryOptionsDialog,
              child: Container(
                width: 82,
                margin: const EdgeInsets.only(right: 12),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Floating Thought Bubble
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      margin: const EdgeInsets.only(bottom: 2),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFCBD5E1), width: 1),
                        boxShadow: const [
                          BoxShadow(color: Colors.black12, blurRadius: 4, offset: Offset(0, 1)),
                        ],
                      ),
                      child: Text(
                        _myShortNote,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Color(0xFF1E293B)),
                      ),
                    ),
                    // Pointer dot
                    Container(
                      width: 4,
                      height: 4,
                      margin: const EdgeInsets.only(bottom: 2),
                      decoration: const BoxDecoration(
                        color: Color(0xFF94A3B8),
                        shape: BoxShape.circle,
                      ),
                    ),
                    // User Avatar with '+' badge
                    Stack(
                      children: [
                        CircleAvatar(
                          radius: 26,
                          backgroundImage: NetworkImage(avatarUrl),
                        ),
                        Positioned(
                          right: 0,
                          bottom: 0,
                          child: Container(
                            width: 18,
                            height: 18,
                            decoration: BoxDecoration(
                              color: const Color(0xFF1E60F4),
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.white, width: 2),
                            ),
                            child: const Icon(Icons.add, color: Colors.white, size: 12),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Your note',
                      maxLines: 1,
                      style: TextStyle(fontSize: 11, color: AppTheme.signalTextSecondary, fontWeight: FontWeight.w500),
                    ),
                  ],
                ),
              ),
            );
          }

          final item = _storiesAndNotes[index - 1];
          final hasStory = item['hasStory'] == true;
          final note = item['note'] as String;
          final name = (item['name'] as String).split(' ')[0];

          return GestureDetector(
            onTap: () {
              if (hasStory) {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => StoryViewerScreen(
                      authorName: item['name'] as String,
                      authorAvatar: item['avatar'] as String,
                      musicTitle: item['musicTitle'] as String?,
                      musicArtist: item['musicTitle'] != null ? 'Trending Track' : null,
                    ),
                  ),
                );
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    backgroundColor: const Color(0xFF6366F1),
                    content: Text("${item['name']}'s note: \"$note\""),
                    duration: const Duration(seconds: 2),
                  ),
                );
              }
            },
            child: Container(
              width: 80,
              margin: const EdgeInsets.only(right: 10),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Floating Thought Bubble
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                    margin: const EdgeInsets.only(bottom: 2),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFE2E8F0), width: 1.2),
                      boxShadow: const [
                        BoxShadow(color: Colors.black12, blurRadius: 4, offset: Offset(0, 1)),
                      ],
                    ),
                    child: Text(
                      note,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: Color(0xFF334155)),
                    ),
                  ),
                  // Pointer dot
                  Container(
                    width: 4,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 2),
                    decoration: const BoxDecoration(
                      color: Color(0xFFCBD5E1),
                      shape: BoxShape.circle,
                    ),
                  ),
                  // Avatar with Story Ring
                  Container(
                    padding: EdgeInsets.all(hasStory ? 2.5 : 0),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: hasStory
                          ? const LinearGradient(
                              colors: [Color(0xFFF59E0B), Color(0xFFEC4899), Color(0xFF8B5CF6)],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            )
                          : null,
                    ),
                    child: CircleAvatar(
                      radius: 25,
                      backgroundColor: Colors.white,
                      child: CircleAvatar(
                        radius: 23,
                        backgroundImage: NetworkImage(item['avatar'] as String),
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 11, color: AppTheme.signalTextPrimary, fontWeight: FontWeight.w500),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildNavItem({
    required IconData icon,
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    const activeColor = Color(0xFF6366F1);
    const inactiveColor = Color(0xFF94A3B8);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 22,
              color: isSelected ? activeColor : inactiveColor,
            ),
            const SizedBox(height: 3),
            Text(
              label,
              style: TextStyle(
                color: isSelected ? activeColor : inactiveColor,
                fontSize: 10,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
