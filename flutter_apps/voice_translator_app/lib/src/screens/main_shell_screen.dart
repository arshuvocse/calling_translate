import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:signalr_netcore/signalr_client.dart' as signalr;

import '../app_state.dart';
import '../config.dart';
import '../incoming_ringtone.dart';
import '../models.dart';
import '../theme/app_theme.dart';
import '../widgets/floating_mini_player_overlay.dart';
import 'home_feed_screen.dart';
import 'live_ai_voice_translator_screen.dart';
import 'shorts_feed_screen.dart';
import 'user_profile_screen.dart';
import 'call_screen.dart';
import 'create_composer_modal.dart';

class MainShellScreen extends StatefulWidget {
  const MainShellScreen({super.key});

  @override
  State<MainShellScreen> createState() => _MainShellScreenState();
}

class _MainShellScreenState extends State<MainShellScreen> {
  int _currentIndex = 0;

  // Global SignalR incoming call listener
  signalr.HubConnection? _hub;
  String? _connectedToken;
  Timer? _incomingPollTimer;
  final Set<String> _handledIncomingCallSessionIds = <String>{};

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final token = context.watch<AppState>().currentUser?.token;
    if (token == null) {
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
              transport: signalr.HttpTransportType.WebSockets,
              skipNegotiation: true,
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
      final calls = await context.read<AppState>().api.incomingCalls(token);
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
  }

  Future<void> _showIncomingCall(Map<Object?, Object?> map) async {
    if (!mounted) return;
    final state = context.read<AppState>();
    final callerId = _stringValue(map, 'callerUserId');
    final callerName = _stringValue(map, 'callerDisplayName') ?? 'Incoming Caller';
    final sessionId = _stringValue(map, 'callSessionId');
    if (callerId == null || sessionId == null) return;
    if (!_handledIncomingCallSessionIds.add(sessionId)) return;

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

    final bool? accepted;
    try {
      accepted = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (context) => AlertDialog(
          backgroundColor: AppTheme.cosmicCardBg,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: const BorderSide(color: AppTheme.cosmicAccentCyan, width: 1.5),
          ),
          title: Row(
            children: [
              const Icon(Icons.ring_volume, color: AppTheme.cosmicAccentCyan),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  callerName,
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Incoming Live AI Voice Translated Call',
                style: TextStyle(color: Colors.white70, fontSize: 13),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppTheme.cosmicAccentPurple.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  '${caller.preferredSourceLanguage} ⇄ ${caller.preferredTargetLanguage}',
                  style: const TextStyle(color: AppTheme.cosmicAccentCyan, fontSize: 11, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Decline', style: TextStyle(color: Colors.redAccent)),
            ),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF10B981),
              ),
              onPressed: () => Navigator.of(context).pop(true),
              icon: const Icon(Icons.call, size: 18),
              label: const Text('Accept Call'),
            ),
          ],
        ),
      );
    } finally {
      await IncomingRingtone.stop();
    }

    if (!mounted) return;
    if (accepted == true) {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => CallScreen.incoming(
            remoteUser: caller,
            incomingCallSessionId: sessionId,
            incomingCallerName: callerName,
            incomingSourceLanguage:
                _stringValue(map, 'sourceLanguage') ?? caller.preferredSourceLanguage,
            incomingTargetLanguage:
                _stringValue(map, 'targetLanguage') ?? caller.preferredTargetLanguage,
          ),
        ),
      );
    } else {
      await _hub?.invoke('RejectCall', args: [sessionId]);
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

    return PopScope(
      canPop: _currentIndex == 0,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && _currentIndex != 0) {
          setState(() => _currentIndex = 0);
        }
      },
      child: Scaffold(
        backgroundColor: scaffoldBg,
        body: Stack(
          children: [
            IndexedStack(
              index: _currentIndex,
              children: [
                // Tab 0: Home Feed (Moodko Social Interface)
                HomeFeedScreen(
                  onNavigate: (route, {args}) {
                    if (route == 'translate') {
                      setState(() => _currentIndex = 1);
                    } else if (route == 'create') {
                      CreateComposerModal.show(context);
                    } else if (route == 'shorts') {
                      setState(() => _currentIndex = 3);
                    } else if (route == 'profile') {
                      setState(() => _currentIndex = 4);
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
          const FloatingMiniPlayerOverlay(),
        ],
      ),

      // Central Floating Gradient Action Button (Create Modal)
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      floatingActionButton: Container(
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
          icon: const Icon(Icons.add, color: Colors.white, size: 30),
          onPressed: () => CreateComposerModal.show(context),
        ),
      ),

      // 5-Tab Navigation Bar with Live AI Voice Translate prominently featured
      bottomNavigationBar: BottomAppBar(
        color: bottomBarBg,
        elevation: isLight ? 8 : 10,
        shape: const CircularNotchedRectangle(),
        notchMargin: 8,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildNavItem(0, Icons.home_filled, 'Home', isLight: isLight),
              _buildNavItem(1, Icons.record_voice_over_rounded, 'AI Translate', isSpecial: true, isLight: isLight),
              const SizedBox(width: 44), // Space for central FAB
              _buildNavItem(3, Icons.bolt, 'Shorts', isLight: isLight),
              _buildNavItem(4, Icons.person, 'Profile', isLight: isLight),
            ],
          ),
        ),
      ),
    ),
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
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                Icon(
                  icon,
                  color: isSelected ? activeColor : inactiveColor,
                  size: isSpecial ? 24 : 22,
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
