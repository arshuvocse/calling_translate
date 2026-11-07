import 'package:flutter/material.dart';

class NotificationSettingsScreen extends StatefulWidget {
  const NotificationSettingsScreen({super.key});

  @override
  State<NotificationSettingsScreen> createState() => _NotificationSettingsScreenState();
}

class _NotificationSettingsScreenState extends State<NotificationSettingsScreen> {
  // Notification Channels
  bool _pushNotifications = true;
  bool _emailNotifications = true;
  bool _smsNotifications = false;

  // Preferences
  bool _likesAndReactions = true;
  bool _comments = true;
  bool _mentions = true;
  bool _directMessages = true;
  bool _friendRequests = true;
  bool _liveStreamAlerts = true;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Color(0xFF0F172A)),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Notifications',
          style: TextStyle(
            color: Color(0xFF0F172A),
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(color: const Color(0xFFE2E8F0), height: 1),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Section 1: Notification Channels
          const Text(
            'Channels',
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF64748B)),
          ),
          const SizedBox(height: 8),
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Column(
              children: [
                SwitchListTile(
                  activeColor: const Color(0xFF2563EB),
                  value: _pushNotifications,
                  onChanged: (val) => setState(() => _pushNotifications = val),
                  title: const Text('Push Notifications', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: Color(0xFF0F172A))),
                  subtitle: const Text('Receive notifications on this device', style: TextStyle(fontSize: 12, color: Color(0xFF64748B))),
                ),
                const Divider(height: 1, color: Color(0xFFF1F5F9)),
                SwitchListTile(
                  activeColor: const Color(0xFF2563EB),
                  value: _emailNotifications,
                  onChanged: (val) => setState(() => _emailNotifications = val),
                  title: const Text('Email Notifications', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: Color(0xFF0F172A))),
                  subtitle: const Text('Receive digests and security notices via email', style: TextStyle(fontSize: 12, color: Color(0xFF64748B))),
                ),
                const Divider(height: 1, color: Color(0xFFF1F5F9)),
                SwitchListTile(
                  activeColor: const Color(0xFF2563EB),
                  value: _smsNotifications,
                  onChanged: (val) => setState(() => _smsNotifications = val),
                  title: const Text('SMS Notifications', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: Color(0xFF0F172A))),
                  subtitle: const Text('Important security alerts sent via text message', style: TextStyle(fontSize: 12, color: Color(0xFF64748B))),
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          // Section 2: Notification Preferences
          const Text(
            'Notification Preferences',
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF64748B)),
          ),
          const SizedBox(height: 8),
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Column(
              children: [
                SwitchListTile(
                  activeColor: const Color(0xFF2563EB),
                  value: _likesAndReactions,
                  onChanged: (val) => setState(() => _likesAndReactions = val),
                  title: const Text('Likes & Reactions', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: Color(0xFF0F172A))),
                  subtitle: const Text('When someone likes or reacts to your posts or comments', style: TextStyle(fontSize: 12, color: Color(0xFF64748B))),
                ),
                const Divider(height: 1, color: Color(0xFFF1F5F9)),
                SwitchListTile(
                  activeColor: const Color(0xFF2563EB),
                  value: _comments,
                  onChanged: (val) => setState(() => _comments = val),
                  title: const Text('Comments', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: Color(0xFF0F172A))),
                  subtitle: const Text('When someone comments on your posts or replies to you', style: TextStyle(fontSize: 12, color: Color(0xFF64748B))),
                ),
                const Divider(height: 1, color: Color(0xFFF1F5F9)),
                SwitchListTile(
                  activeColor: const Color(0xFF2563EB),
                  value: _mentions,
                  onChanged: (val) => setState(() => _mentions = val),
                  title: const Text('Mentions', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: Color(0xFF0F172A))),
                  subtitle: const Text('When someone tags or mentions you in posts or stories', style: TextStyle(fontSize: 12, color: Color(0xFF64748B))),
                ),
                const Divider(height: 1, color: Color(0xFFF1F5F9)),
                SwitchListTile(
                  activeColor: const Color(0xFF2563EB),
                  value: _directMessages,
                  onChanged: (val) => setState(() => _directMessages = val),
                  title: const Text('Direct Messages', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: Color(0xFF0F172A))),
                  subtitle: const Text('Messages, calls, and chat requests', style: TextStyle(fontSize: 12, color: Color(0xFF64748B))),
                ),
                const Divider(height: 1, color: Color(0xFFF1F5F9)),
                SwitchListTile(
                  activeColor: const Color(0xFF2563EB),
                  value: _friendRequests,
                  onChanged: (val) => setState(() => _friendRequests = val),
                  title: const Text('Friend Requests & Follows', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: Color(0xFF0F172A))),
                  subtitle: const Text('When someone follows you or sends a friend request', style: TextStyle(fontSize: 12, color: Color(0xFF64748B))),
                ),
                const Divider(height: 1, color: Color(0xFFF1F5F9)),
                SwitchListTile(
                  activeColor: const Color(0xFF2563EB),
                  value: _liveStreamAlerts,
                  onChanged: (val) => setState(() => _liveStreamAlerts = val),
                  title: const Text('Live Stream Alerts', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: Color(0xFF0F172A))),
                  subtitle: const Text('When creators or friends you follow start a live stream', style: TextStyle(fontSize: 12, color: Color(0xFF64748B))),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

