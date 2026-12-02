import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../api_client.dart';
import '../../app_state.dart';
import '../../theme/app_theme.dart';

class NotificationSettingsScreen extends StatefulWidget {
  const NotificationSettingsScreen({super.key});

  @override
  State<NotificationSettingsScreen> createState() => _NotificationSettingsScreenState();
}

class _NotificationSettingsScreenState extends State<NotificationSettingsScreen> {
  static const _prefsKey = 'skayhigh_notification_prefs_v1';
  final ApiClient _api = ApiClient();

  bool _pushNotifications = true;
  bool _emailNotifications = true;
  bool _smsNotifications = false;
  bool _likesAndReactions = true;
  bool _comments = true;
  bool _mentions = true;
  bool _directMessages = true;
  bool _friendRequests = true;
  bool _liveStreamAlerts = true;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  void _applyMap(Map<String, dynamic> m) {
    _pushNotifications = m['push'] as bool? ?? _pushNotifications;
    _emailNotifications = m['email'] as bool? ?? _emailNotifications;
    _smsNotifications = m['sms'] as bool? ?? _smsNotifications;
    _likesAndReactions = m['likes'] as bool? ?? _likesAndReactions;
    _comments = m['comments'] as bool? ?? _comments;
    _mentions = m['mentions'] as bool? ?? _mentions;
    _directMessages = m['dm'] as bool? ?? _directMessages;
    _friendRequests = m['friends'] as bool? ?? _friendRequests;
    _liveStreamAlerts = m['live'] as bool? ?? _liveStreamAlerts;
  }

  Map<String, dynamic> _toMap() => {
        'push': _pushNotifications,
        'email': _emailNotifications,
        'sms': _smsNotifications,
        'likes': _likesAndReactions,
        'comments': _comments,
        'mentions': _mentions,
        'dm': _directMessages,
        'friends': _friendRequests,
        'live': _liveStreamAlerts,
      };

  Future<void> _loadSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_prefsKey);
      if (raw != null && raw.isNotEmpty && mounted) {
        setState(() => _applyMap(Map<String, dynamic>.from(jsonDecode(raw) as Map)));
      }
    } catch (_) {}

    if (!mounted) return;
    final token = context.read<AppState>().currentUser?.token;
    if (token == null || token.isEmpty || token.startsWith('demo-')) return;

    final remote = await _api.fetchUserSettings(token);
    final jsonStr = remote?['notificationSettingsJson']?.toString();
    if (jsonStr != null && jsonStr.isNotEmpty && mounted) {
      try {
        setState(() => _applyMap(Map<String, dynamic>.from(jsonDecode(jsonStr) as Map)));
      } catch (_) {}
    }
  }

  Future<void> _saveSettings() async {
    final encoded = jsonEncode(_toMap());
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefsKey, encoded);
    } catch (_) {}

    if (!mounted) return;
    final token = context.read<AppState>().currentUser?.token;
    if (token != null && token.isNotEmpty && !token.startsWith('demo-')) {
      await _api.updateUserSettings(token, {'notificationSettingsJson': encoded});
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.scaffoldBg(context),
      appBar: AppBar(
        backgroundColor: AppTheme.cardBg(context),
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: AppTheme.textPrimary(context)),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Notifications',
          style: TextStyle(
            color: AppTheme.textPrimary(context),
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(color: AppTheme.cardBorderColor(context), height: 1),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Channels',
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppTheme.textSecondary(context)),
          ),
          const SizedBox(height: 8),
          Container(
            decoration: BoxDecoration(
              color: AppTheme.cardBg(context),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppTheme.cardBorderColor(context)),
            ),
            child: Column(
              children: [
                SwitchListTile(
                  activeColor: const Color(0xFF2563EB),
                  value: _pushNotifications,
                  onChanged: (val) {
                    setState(() => _pushNotifications = val);
                    _saveSettings();
                  },
                  title: Text('Push Notifications', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: AppTheme.textPrimary(context))),
                  subtitle: Text('Receive notifications on this device', style: TextStyle(fontSize: 12, color: AppTheme.textSecondary(context))),
                ),
                Divider(height: 1, color: AppTheme.cardBorderColor(context)),
                SwitchListTile(
                  activeColor: const Color(0xFF2563EB),
                  value: _emailNotifications,
                  onChanged: (val) {
                    setState(() => _emailNotifications = val);
                    _saveSettings();
                  },
                  title: Text('Email Notifications', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: AppTheme.textPrimary(context))),
                  subtitle: Text('Receive digests and security notices via email', style: TextStyle(fontSize: 12, color: AppTheme.textSecondary(context))),
                ),
                Divider(height: 1, color: AppTheme.cardBorderColor(context)),
                SwitchListTile(
                  activeColor: const Color(0xFF2563EB),
                  value: _smsNotifications,
                  onChanged: (val) {
                    setState(() => _smsNotifications = val);
                    _saveSettings();
                  },
                  title: Text('SMS Notifications', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: AppTheme.textPrimary(context))),
                  subtitle: Text('Important security alerts sent via text message', style: TextStyle(fontSize: 12, color: AppTheme.textSecondary(context))),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Text(
            'Notification Preferences',
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppTheme.textSecondary(context)),
          ),
          const SizedBox(height: 8),
          Container(
            decoration: BoxDecoration(
              color: AppTheme.cardBg(context),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppTheme.cardBorderColor(context)),
            ),
            child: Column(
              children: [
                SwitchListTile(
                  activeColor: const Color(0xFF2563EB),
                  value: _likesAndReactions,
                  onChanged: (val) {
                    setState(() => _likesAndReactions = val);
                    _saveSettings();
                  },
                  title: Text('Likes & Reactions', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: AppTheme.textPrimary(context))),
                  subtitle: Text('When someone likes or reacts to your posts or comments', style: TextStyle(fontSize: 12, color: AppTheme.textSecondary(context))),
                ),
                Divider(height: 1, color: AppTheme.cardBorderColor(context)),
                SwitchListTile(
                  activeColor: const Color(0xFF2563EB),
                  value: _comments,
                  onChanged: (val) {
                    setState(() => _comments = val);
                    _saveSettings();
                  },
                  title: Text('Comments', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: AppTheme.textPrimary(context))),
                  subtitle: Text('When someone comments on your posts or replies to you', style: TextStyle(fontSize: 12, color: AppTheme.textSecondary(context))),
                ),
                Divider(height: 1, color: AppTheme.cardBorderColor(context)),
                SwitchListTile(
                  activeColor: const Color(0xFF2563EB),
                  value: _mentions,
                  onChanged: (val) {
                    setState(() => _mentions = val);
                    _saveSettings();
                  },
                  title: Text('Mentions', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: AppTheme.textPrimary(context))),
                  subtitle: Text('When someone tags or mentions you in posts or stories', style: TextStyle(fontSize: 12, color: AppTheme.textSecondary(context))),
                ),
                Divider(height: 1, color: AppTheme.cardBorderColor(context)),
                SwitchListTile(
                  activeColor: const Color(0xFF2563EB),
                  value: _directMessages,
                  onChanged: (val) {
                    setState(() => _directMessages = val);
                    _saveSettings();
                  },
                  title: Text('Direct Messages', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: AppTheme.textPrimary(context))),
                  subtitle: Text('Messages, calls, and chat requests', style: TextStyle(fontSize: 12, color: AppTheme.textSecondary(context))),
                ),
                Divider(height: 1, color: AppTheme.cardBorderColor(context)),
                SwitchListTile(
                  activeColor: const Color(0xFF2563EB),
                  value: _friendRequests,
                  onChanged: (val) {
                    setState(() => _friendRequests = val);
                    _saveSettings();
                  },
                  title: Text('Friend Requests & Follows', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: AppTheme.textPrimary(context))),
                  subtitle: Text('When someone follows you or sends a friend request', style: TextStyle(fontSize: 12, color: AppTheme.textSecondary(context))),
                ),
                Divider(height: 1, color: AppTheme.cardBorderColor(context)),
                SwitchListTile(
                  activeColor: const Color(0xFF2563EB),
                  value: _liveStreamAlerts,
                  onChanged: (val) {
                    setState(() => _liveStreamAlerts = val);
                    _saveSettings();
                  },
                  title: Text('Live Stream Alerts', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: AppTheme.textPrimary(context))),
                  subtitle: Text('When creators or friends you follow start a live stream', style: TextStyle(fontSize: 12, color: AppTheme.textSecondary(context))),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
