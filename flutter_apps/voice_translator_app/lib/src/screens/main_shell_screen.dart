import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:signalr_netcore/signalr_client.dart' as signalr;

import '../app_state.dart';
import '../config.dart';
import '../incoming_ringtone.dart';
import '../models.dart';
import '../services/offline_messaging_queue.dart';
import '../theme/app_theme.dart';
import '../widgets/floating_mini_player_overlay.dart';
import '../widgets/group_call_sheets.dart';
import 'home_feed_screen.dart';
import 'live_ai_voice_translator_screen.dart';
import 'shorts_feed_screen.dart';
import 'user_profile_screen.dart';
import 'call_screen.dart';
import 'create_composer_modal.dart';
import 'facebook_style_menu_screen.dart';

class MainShellScreen extends StatefulWidget {
  const MainShellScreen({super.key});

  @override
  State<MainShellScreen> createState() => _MainShellScreenState();
}

class _MainShellScreenState extends State<MainShellScreen> {
  int _currentIndex = 0;
  final ValueNotifier<int> _homeRefreshSignal = ValueNotifier<int>(0);

  // Global SignalR incoming call listener
  signalr.HubConnection? _hub;
  String? _connectedToken;
  Timer? _incomingPollTimer;
  final Set<String> _handledIncomingCallSessionIds = <String>{};
  final Set<String> _handledGroupInviteKeys = <String>{};

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final token = context.watch<AppState>().currentUser?.token;
    if (token == null || token.isEmpty || token.startsWith('demo-')) {
      _disconnectIncomingCalls();
      return;
    }
    if (token != _connectedToken) {
      _connectIncomingCalls(token);
      _startIncomingPoll(token);
    }
  }

  @override
  void dispose() {
    _homeRefreshSignal.dispose();
    _disconnectIncomingCalls();
    super.dispose();
  }

  Future<void> _connectIncomingCalls(String token) async {
    _connectedToken = token;
    await _hub?.stop();

    try {
      final connection = signalr.HubConnectionBuilder()
          .withUrl(
            AppConfig.hub('/hubs/calls'),
            options: signalr.HttpConnectionOptions(
              accessTokenFactory: () async => token,
            ),
          )
          .withAutomaticReconnect()
          .build();

      connection.on('IncomingCall', (args) {
        final map = args?.firstOrNull is Map
            ? Map<Object?, Object?>.from(args!.firstOrNull as Map)
            : <Object?, Object?>{};
        _showIncomingCall(map);
      });

      connection.on('MeetingActionReceived', (args) {
        final map = args?.firstOrNull is Map
            ? Map<Object?, Object?>.from(args!.firstOrNull as Map)
            : <Object?, Object?>{};
        unawaited(
          handleIncomingGroupCallInvite(
            context: context,
            map: map,
            activeInviteRoomIds: _handledGroupInviteKeys,
            isMounted: () => mounted,
          ),
        );
      });

      _hub = connection;
      await connection.start();
    } catch (e) {
      debugPrint('SignalR Hub Connection error: $e');
    }
  }

  void _startIncomingPoll(String token) {
    _incomingPollTimer?.cancel();
    _pollIncomingCalls(token);
    _incomingPollTimer = Timer.periodic(
      const Duration(seconds: 4),
      (_) => _pollIncomingCalls(token),
    );
  }

  Future<void> _pollIncomingCalls(String token) async {
    if (!mounted || _connectedToken != token) return;
    try {
      final api = context.read<AppState>().api;
      if (OfflineMessagingQueue.instance.pendingCount > 0) {
        unawaited(OfflineMessagingQueue.instance.syncPending(api, token));
      }
      final calls = await api.incomingCalls(token);
      for (final call in calls) {
        if (!mounted || _connectedToken != token) return;
        await _showIncomingCall(Map<Object?, Object?>.from(call));
      }
    } catch (_) {
      // Best-effort polling
    }
  }

  void _disconnectIncomingCalls() {
    _incomingPollTimer?.cancel();
    _incomingPollTimer = null;
    unawaited(IncomingRingtone.stop());
    _hub?.stop();
    _hub = null;
    _connectedToken = null;
    _handledIncomingCallSessionIds.clear();
    _handledGroupInviteKeys.clear();
  }

  Future<void> _showIncomingCall(Map<Object?, Object?> map) async {
    if (!mounted) return;
    final state = context.read<AppState>();
    final callerId = _stringValue(map, 'callerUserId');
    final callerName = _stringValue(map, 'callerDisplayName') ?? 'Incoming Caller';
    final sessionId = _stringValue(map, 'callSessionId');
    if (callerId == null || sessionId == null) return;
    if (!_handledIncomingCallSessionIds.add(sessionId)) return;

    final isVideo = _stringValue(map, 'isVideo')?.toLowerCase() == 'true' ||
        map['isVideo'] == true ||
        map['IsVideo'] == true ||
        _stringValue(map, 'callType')?.toLowerCase() == 'video';

    final caller = state.users.firstWhere(
      (x) => x.id == callerId,
      orElse: () => AppUser(
        id: callerId,
        displayName: callerName,
        email: '',
        preferredSourceLanguage: _stringValue(map, 'sourceLanguage') ?? 'bn',
        preferredTargetLanguage: _stringValue(map, 'targetLanguage') ?? 'en',
      ),
    );

    await IncomingRingtone.start();
    if (!mounted) {
      await IncomingRingtone.stop();
      return;
    }

    try {
      await Navigator.of(context).push(
        MaterialPageRoute(
          fullscreenDialog: true,
          builder: (_) => CallScreen.incoming(
            remoteUser: caller,
            incomingCallSessionId: sessionId,
            incomingCallerName: callerName,
            incomingSourceLanguage:
                _stringValue(map, 'sourceLanguage') ?? caller.preferredSourceLanguage,
            incomingTargetLanguage:
                _stringValue(map, 'targetLanguage') ?? caller.preferredTargetLanguage,
            isVideo: isVideo,
          ),
        ),
      );
    } finally {
      await IncomingRingtone.stop();
    }
  }

  String? _stringValue(Map<Object?, Object?> map, String key) {
    if (key.isEmpty) return null;
    final exact = map[key];
    if (exact != null) return exact.toString();
    final pascalKey = key[0].toUpperCase() + key.substring(1);
    final pascal = map[pascalKey];
    if (pascal != null) return pascal.toString();
    final lowerKey = key.toLowerCase();
    for (final entry in map.entries) {
      if (entry.key?.toString().toLowerCase() == lowerKey) {
        return entry.value?.toString();
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final isLight = Theme.of(context).brightness == Brightness.light;
    final scaffoldBg = isLight ? const Color(0xFFF8FAFC) : AppTheme.cosmicBackground;
    final bottomBarBg = isLight ? Colors.white : AppTheme.cosmicCardBg;

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWideWeb = constraints.maxWidth >= 900;
        final railSelectedIndex = switch (_currentIndex) {
          0 => 0,
          1 => 1,
          3 => 2,
          4 => 3,
          _ => 0,
        };

        final mainContent = Stack(
          children: [
            Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: isWideWeb ? 1140 : double.infinity),
                child: IndexedStack(
                  index: _currentIndex,
                  children: [
                    // Tab 0: Home Feed (Moodko Social Interface)
                    HomeFeedScreen(
                      refreshSignal: _homeRefreshSignal,
                      onNavigate: (route, {args}) {
                        if (route == 'translate') {
                          setState(() => _currentIndex = 1);
                        } else if (route == 'create') {
                          CreateComposerModal.show(
                            context,
                            onContentCreated: () => _homeRefreshSignal.value++,
                          );
                        } else if (route == 'shorts') {
                          setState(() => _currentIndex = 3);
                        } else if (route == 'profile') {
                          setState(() => _currentIndex = 4);
                        } else if (route == 'menu') {
                          Navigator.of(context).push(
                            MaterialPageRoute(builder: (_) => const FacebookStyleMenuScreen()),
                          );
                        }
                      },
                    ),
                    // Tab 1: Live AI Voice Translator Studio (Calls, Interpreter, Rooms)
                    const LiveAiVoiceTranslatorScreen(),
                    // Tab 2: Placeholder for Create (triggered via FAB)
                    const SizedBox(),
                    // Tab 3: Shorts Feed (Reels)
                    const ShortsFeedScreen(),
                    // Tab 4: User Profile & Content Hub
                    const UserProfileScreen(),
                  ],
                ),
              ),
            ),
            const FloatingMiniPlayerOverlay(),
          ],
        );

        return PopScope(
          canPop: _currentIndex == 0,
          onPopInvokedWithResult: (didPop, result) {
            if (!didPop && _currentIndex != 0) {
              setState(() => _currentIndex = 0);
            }
          },
          child: Scaffold(
            backgroundColor: scaffoldBg,
            body: isWideWeb
                ? Row(
                    children: [
                      NavigationRail(
                        backgroundColor: bottomBarBg,
                        selectedIndex: railSelectedIndex,
                        labelType: NavigationRailLabelType.all,
                        leading: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          child: FloatingActionButton.small(
                            heroTag: 'web_create_fab',
                            backgroundColor: AppTheme.cosmicAccentPurple,
                            foregroundColor: Colors.white,
                            tooltip: 'Create Post / Video / Live',
                            onPressed: () => CreateComposerModal.show(
                              context,
                              onContentCreated: () => _homeRefreshSignal.value++,
                            ),
                            child: const Icon(Icons.add),
                          ),
                        ),
                        onDestinationSelected: (dest) {
                          setState(() {
                            _currentIndex = switch (dest) {
                              0 => 0,
                              1 => 1,
                              2 => 3,
                              3 => 4,
                              _ => 0,
                            };
                          });
                        },
                        destinations: const [
                          NavigationRailDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home_filled), label: Text('Home')),
                          NavigationRailDestination(icon: Icon(Icons.record_voice_over_outlined), selectedIcon: Icon(Icons.record_voice_over_rounded), label: Text('AI Translate')),
                          NavigationRailDestination(icon: Icon(Icons.bolt_outlined), selectedIcon: Icon(Icons.bolt), label: Text('Shorts')),
                          NavigationRailDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person), label: Text('Profile')),
                        ],
                      ),
                      const VerticalDivider(width: 1, thickness: 1),
                      Expanded(child: mainContent),
                    ],
                  )
                : mainContent,

            // Central Floating Gradient Action Button (Create Modal) on mobile/tablet
            floatingActionButtonLocation: isWideWeb ? null : FloatingActionButtonLocation.centerDocked,
            floatingActionButton: isWideWeb
                ? null
                : Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: isLight
                          ? const LinearGradient(
                              colors: [Color(0xFF00C6FF), Color(0xFF8B5CF6)],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            )
                          : AppTheme.purpleGradient,
                      boxShadow: [
                        BoxShadow(
                          color: isLight
                              ? const Color(0xFF00C6FF).withValues(alpha: 0.4)
                              : AppTheme.cosmicAccentPurple.withValues(alpha: 0.5),
                          blurRadius: 16,
                          spreadRadius: 2,
                        ),
                      ],
                    ),
                    child: IconButton(
                      tooltip: 'Create Post / Video / Live',
                      icon: const Icon(Icons.add, color: Colors.white, size: 30),
                      onPressed: () => CreateComposerModal.show(
                        context,
                        onContentCreated: () => _homeRefreshSignal.value++,
                      ),
                    ),
                  ),

            // 5-Tab Navigation Bar on mobile/tablet
            bottomNavigationBar: isWideWeb
                ? null
                : BottomAppBar(
                    color: bottomBarBg,
                    elevation: isLight ? 8 : 10,
                    shape: const CircularNotchedRectangle(),
                    notchMargin: 8,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(child: _buildNavItem(0, Icons.home_filled, 'Home', isLight: isLight)),
                          Expanded(child: _buildNavItem(1, Icons.record_voice_over_rounded, 'AI Translate', isSpecial: true, isLight: isLight)),
                          const SizedBox(width: 40), // Space for central FAB
                          Expanded(child: _buildNavItem(3, Icons.bolt, 'Shorts', isLight: isLight)),
                          Expanded(child: _buildNavItem(4, Icons.person, 'Profile', isLight: isLight)),
                        ],
                      ),
                    ),
                  ),
          ),
        );
      },
    );
}

  Widget _buildNavItem(int index, IconData icon, String label, {bool isSpecial = false, bool isLight = false}) {
    final isSelected = _currentIndex == index;
    final Color activeColor;
    final Color inactiveColor;

    if (isLight) {
      activeColor = isSpecial ? const Color(0xFF0284C7) : const Color(0xFF2563EB);
      inactiveColor = isSpecial ? const Color(0xFF0284C7).withValues(alpha: 0.8) : const Color(0xFF94A3B8);
    } else {
      activeColor = isSpecial ? AppTheme.cosmicAccentCyan : AppTheme.cosmicAccentPurple;
      inactiveColor = isSpecial ? AppTheme.cosmicAccentCyan.withValues(alpha: 0.7) : Colors.white38;
    }

    return InkWell(
      onTap: () {
        if (index != 2) {
          setState(() => _currentIndex = index);
        }
      },
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                Icon(
                  icon,
                  color: isSelected ? activeColor : inactiveColor,
                  size: isSpecial ? 22 : 21,
                ),
                if (isSpecial)
                  Positioned(
                    top: -2,
                    right: -4,
                    child: Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: isLight ? const Color(0xFF0284C7) : AppTheme.cosmicAccentCyan,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: isSelected ? activeColor : inactiveColor,
                fontSize: 10,
                fontWeight: isSelected || isSpecial ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
