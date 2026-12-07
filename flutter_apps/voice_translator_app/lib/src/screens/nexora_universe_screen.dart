import 'dart:math';
import 'package:flutter/material.dart';

import 'hd_camera_screen.dart';
import 'live_stream_broadcast_screen.dart';
import 'signal_chat_list_screen.dart';
import 'voice_room_screen.dart';
import 'deals/secure_deal_shell_screen.dart';

class NexoraUniverseScreen extends StatefulWidget {
  const NexoraUniverseScreen({super.key});

  @override
  State<NexoraUniverseScreen> createState() => _NexoraUniverseScreenState();
}

class _NexoraUniverseScreenState extends State<NexoraUniverseScreen> with SingleTickerProviderStateMixin {
  late AnimationController _orbitController;
  int _selectedTab = 0;
  bool _isLocationOn = true;
  final List<String> _tabs = ['My Universe', 'Timeline', 'Moments', 'Vault', 'Analytics', 'Settings'];

  @override
  void initState() {
    super.initState();
    _orbitController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 15),
    )..repeat();
  }

  @override
  void dispose() {
    _orbitController.dispose();
    super.dispose();
  }

  void _showAiTwinChatModal() {
    final textController = TextEditingController();
    final List<Map<String, String>> messages = [
      {'sender': 'ai', 'text': 'Hello Babu! I am your AI Twin. I emulate your visionary ideas, goals, and communication style. What shall we brainstorm today?'},
      {'sender': 'user', 'text': 'Give me an update on our global community growth.'},
      {'sender': 'ai', 'text': 'Your reach expanded to 23 countries today with high engagement across Bangladesh, UAE, and the UK! Your Trust Score is at a peak of 98.6.'},
    ];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF0F0B26),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                left: 18,
                right: 18,
                top: 16,
                bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(2))),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: const Color(0xFF38BDF8).withValues(alpha: 0.2),
                          border: Border.all(color: const Color(0xFF38BDF8)),
                        ),
                        child: const Icon(Icons.psychology, color: Color(0xFF38BDF8), size: 24),
                      ),
                      const SizedBox(width: 12),
                      const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Babu Sarder • AI Twin (BETA)', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                          Text('Personal Digital Persona', style: TextStyle(color: Color(0xFF38BDF8), fontSize: 11)),
                        ],
                      ),
                      const Spacer(),
                      IconButton(icon: const Icon(Icons.close, color: Colors.white60), onPressed: () => Navigator.pop(ctx)),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Container(
                    constraints: const BoxConstraints(maxHeight: 260),
                    child: ListView.builder(
                      shrinkWrap: true,
                      itemCount: messages.length,
                      itemBuilder: (c, i) {
                        final m = messages[i];
                        final isMe = m['sender'] == 'user';
                        return Align(
                          alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
                          child: Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                            decoration: BoxDecoration(
                              color: isMe ? const Color(0xFF6366F1) : const Color(0xFF1E163B),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: isMe ? Colors.transparent : Colors.white12),
                            ),
                            child: Text(m['text']!, style: const TextStyle(color: Colors.white, fontSize: 12)),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: textController,
                          style: const TextStyle(color: Colors.white, fontSize: 13),
                          decoration: InputDecoration(
                            hintText: 'Talk to your AI Twin...',
                            hintStyle: const TextStyle(color: Colors.white30, fontSize: 12),
                            filled: true,
                            fillColor: const Color(0xFF1E163B),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(20), borderSide: BorderSide.none),
                            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton(
                        style: IconButton.styleFrom(backgroundColor: const Color(0xFF6366F1)),
                        icon: const Icon(Icons.send, color: Colors.white, size: 18),
                        onPressed: () {
                          if (textController.text.trim().isNotEmpty) {
                            final userText = textController.text.trim();
                            textController.clear();
                            setModalState(() {
                              messages.add({'sender': 'user', 'text': userText});
                              messages.add({'sender': 'ai', 'text': 'Synchronized: I have analyzed this thought and updated your Life Insights!'});
                            });
                          }
                        },
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _showSecretVaultModal() {
    final pinController = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF140D2B),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24), side: const BorderSide(color: Color(0xFFA855F7), width: 1.5)),
        title: const Row(
          children: [
            Icon(Icons.lock, color: Color(0xFFA855F7), size: 24),
            SizedBox(width: 8),
            Text('Secret Vault Access', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Enter your 4-digit biometric PIN to unlock your encrypted personal memories & private documents.', style: TextStyle(color: Colors.white70, fontSize: 12)),
            const SizedBox(height: 16),
            TextField(
              controller: pinController,
              keyboardType: TextInputType.number,
              obscureText: true,
              maxLength: 4,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white, fontSize: 24, letterSpacing: 10),
              decoration: InputDecoration(
                filled: true,
                fillColor: const Color(0xFF221646),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel', style: TextStyle(color: Colors.white54))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFA855F7)),
            onPressed: () {
              final pin = pinController.text.trim();
              final messenger = ScaffoldMessenger.of(context);
              messenger.clearSnackBars();
              if (pin == '1234') {
                Navigator.pop(ctx);
                messenger.showSnackBar(
                  const SnackBar(
                    backgroundColor: Color(0xFFA855F7),
                    content: Text('🔓 Secret Vault Unlocked! All memories & files decrypted.'),
                  ),
                );
              } else {
                messenger.showSnackBar(
                  const SnackBar(
                    backgroundColor: Colors.redAccent,
                    content: Text('Incorrect Vault PIN. Enter 4-digit PIN (default: 1234).'),
                  ),
                );
              }
            },
            child: const Text('Unlock', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF03020A),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Top Header Bar matching Image 2
              _buildTopHeader(),
              const SizedBox(height: 20),

              // Central Cosmic Identity Hero: Babu Sarder + Orbiting Badges
              _buildCosmicHero(),
              const SizedBox(height: 24),

              // Top 3 Smart Widgets: Energy Today, AI Twin, Live Location
              _buildSmartWidgetsRow(),
              const SizedBox(height: 20),

              // Interactive Navigation Pills: My Universe, Timeline, Moments, Vault, etc.
              _buildUniverseTabs(),
              const SizedBox(height: 24),

              // 1. Nebula Posts Section
              _buildNebulaPostsCard(),
              const SizedBox(height: 20),

              // 2. Connection Galaxy
              _buildConnectionGalaxyCard(),
              const SizedBox(height: 20),

              // 3. Experience Timeline
              _buildExperienceTimelineCard(),
              const SizedBox(height: 20),

              // 4. Life Control Center (6 Life Metrics & Globe)
              _buildLifeControlCenterCard(),
              const SizedBox(height: 20),

              // 5. Immersive Post Viewer
              _buildImmersivePostViewer(),
              const SizedBox(height: 20),

              // 6. AI Insights About You
              _buildAiInsightsCard(),
              const SizedBox(height: 20),

              // 7. Quick Action Orb
              _buildQuickActionOrb(),
              const SizedBox(height: 20),

              // 8. Secret Vault
              _buildSecretVaultCard(),
              const SizedBox(height: 30),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTopHeader() {
    return Row(
      children: [
        // NEXORA Logo
        ShaderMask(
          shaderCallback: (bounds) => const LinearGradient(
            colors: [Color(0xFF38BDF8), Color(0xFFA855F7), Color(0xFFEC4899)],
          ).createShader(bounds),
          child: const Row(
            children: [
              Icon(Icons.auto_awesome, color: Colors.white, size: 24),
              SizedBox(width: 6),
              Text(
                'NEXORA',
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 20, letterSpacing: 2.0),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        // Search Bar
        Expanded(
          child: Container(
            height: 38,
            decoration: BoxDecoration(
              color: const Color(0xFF140D2B),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.white12),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: const Row(
              children: [
                Icon(Icons.search, color: Colors.white38, size: 18),
                SizedBox(width: 6),
                Expanded(
                  child: Text('Search Nexora...', style: TextStyle(color: Colors.white38, fontSize: 12)),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 10),
        // Notification with Badge (8)
        Stack(
          children: [
            const Icon(Icons.notifications_none, color: Colors.white70, size: 22),
            Positioned(
              right: 0,
              top: 0,
              child: Container(
                padding: const EdgeInsets.all(3),
                decoration: const BoxDecoration(color: Colors.redAccent, shape: BoxShape.circle),
                child: const Text('8', style: TextStyle(color: Colors.white, fontSize: 8, fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
        const SizedBox(width: 8),
        IconButton(
          icon: const Icon(Icons.chat_bubble_outline, color: Colors.white70, size: 20),
          onPressed: () {
            Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const SignalChatListScreen()),
            );
          },
        ),
      ],
    );
  }

  Widget _buildCosmicHero() {
    return Column(
      children: [
        // Orbiting Cosmic Rings Visual with Babu Sarder Center Avatar
        SizedBox(
          height: 240,
          child: AnimatedBuilder(
            animation: _orbitController,
            builder: (context, child) {
              return Stack(
                alignment: Alignment.center,
                children: [
                  // Orbit Ring 1
                  Container(
                    width: 230,
                    height: 230,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: const Color(0xFF6366F1).withValues(alpha: 0.25), width: 1.2),
                    ),
                  ),
                  // Orbit Ring 2
                  Container(
                    width: 180,
                    height: 180,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: const Color(0xFFA855F7).withValues(alpha: 0.35), width: 1.2),
                    ),
                  ),
                  // Center Avatar with Cosmic Glow
                  Container(
                    width: 104,
                    height: 104,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: const RadialGradient(colors: [Color(0xFF818CF8), Color(0xFF4338CA), Color(0xFF1E1B4B)]),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF6366F1).withValues(alpha: 0.6),
                          blurRadius: 28,
                          spreadRadius: 4,
                        ),
                      ],
                    ),
                    padding: const EdgeInsets.all(4),
                    child: const CircleAvatar(
                      backgroundImage: NetworkImage('https://images.unsplash.com/photo-1535713875002-d1d0cf377fde?auto=format&fit=crop&w=300&q=80'),
                    ),
                  ),

                  // 6 Orbiting Planetary Badges: Dreamer, Explorer, Innovator, Learner, Connector, Creator
                  ..._buildOrbitingNodes(_orbitController.value),
                ],
              );
            },
          ),
        ),
        const SizedBox(height: 8),

        // Name & Verified Badge
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text(
              'Babu Sarder',
              style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w900, letterSpacing: 0.5),
            ),
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.all(2),
              decoration: const BoxDecoration(color: Color(0xFF38BDF8), shape: BoxShape.circle),
              child: const Icon(Icons.check, color: Colors.black, size: 12),
            ),
          ],
        ),
        const SizedBox(height: 4),
        const Text(
          'Entrepreneur • Visionary • Community Builder',
          style: TextStyle(color: Color(0xFF94A3B8), fontSize: 13, fontWeight: FontWeight.w500),
        ),
        const SizedBox(height: 16),

        // 4 Metrics: Trust Score, Level, Rank, Global Reach
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: const Color(0xFF110C26),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.white10),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildMetric('Trust Score', '98.6', const Color(0xFF10B981)),
              Container(width: 1, height: 26, color: Colors.white12),
              _buildMetric('Level', '25', const Color(0xFFA855F7)),
              Container(width: 1, height: 26, color: Colors.white12),
              _buildMetric('Nexora Rank', '#108', const Color(0xFFF59E0B)),
              Container(width: 1, height: 26, color: Colors.white12),
              _buildMetric('Global Reach', '23 Countries', const Color(0xFF38BDF8)),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Quote
        const Text(
          '“Building digital ecosystems that empower people worldwide.”',
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.white60, fontSize: 12, fontStyle: FontStyle.italic),
        ),
      ],
    );
  }

  List<Widget> _buildOrbitingNodes(double progress) {
    final nodes = [
      {'title': 'Dreamer', 'icon': Icons.rocket_launch, 'color': const Color(0xFFF43F5E)},
      {'title': 'Explorer', 'icon': Icons.explore, 'color': const Color(0xFF38BDF8)},
      {'title': 'Innovator', 'icon': Icons.lightbulb, 'color': const Color(0xFFFBBF24)},
      {'title': 'Learner', 'icon': Icons.menu_book, 'color': const Color(0xFF818CF8)},
      {'title': 'Connector', 'icon': Icons.people, 'color': const Color(0xFF10B981)},
      {'title': 'Creator', 'icon': Icons.palette, 'color': const Color(0xFFA855F7)},
    ];

    const double radius = 100.0;
    return List.generate(nodes.length, (i) {
      final angle = (i * (2 * pi / nodes.length)) + (progress * 2 * pi);
      final x = radius * cos(angle);
      final y = radius * sin(angle);

      final n = nodes[i];
      return Positioned(
        left: 115 + x - 28,
        top: 120 + y - 18,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: const Color(0xFF1A1238),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: (n['color'] as Color).withValues(alpha: 0.6)),
            boxShadow: [
              BoxShadow(
                color: (n['color'] as Color).withValues(alpha: 0.3),
                blurRadius: 8,
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(n['icon'] as IconData, color: n['color'] as Color, size: 12),
              const SizedBox(width: 4),
              Text(
                n['title'] as String,
                style: TextStyle(color: n['color'] as Color, fontSize: 10, fontWeight: FontWeight.bold),
              ),
            ],
          ),
        ),
      );
    });
  }

  Widget _buildMetric(String label, String value, Color color) {
    return Column(
      children: [
        Text(value, style: TextStyle(color: color, fontSize: 15, fontWeight: FontWeight.w900)),
        const SizedBox(height: 2),
        Text(label, style: const TextStyle(color: Colors.white54, fontSize: 9)),
      ],
    );
  }

  Widget _buildSmartWidgetsRow() {
    return Row(
      children: [
        // Widget 1: Energy Today (87%)
        Expanded(
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFF0F0B24),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: Colors.white12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Energy Today', style: TextStyle(color: Colors.white70, fontSize: 11)),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Stack(
                      alignment: Alignment.center,
                      children: [
                        const SizedBox(
                          width: 44,
                          height: 44,
                          child: CircularProgressIndicator(
                            value: 0.87,
                            strokeWidth: 4,
                            color: Color(0xFF10B981),
                            backgroundColor: Colors.white12,
                          ),
                        ),
                        const Text('87%', style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
                      ],
                    ),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text('You are amazing today! Keep shining ✨', style: TextStyle(color: Color(0xFF10B981), fontSize: 10)),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 10),

        // Widget 2: AI Twin
        Expanded(
          child: GestureDetector(
            onTap: _showAiTwinChatModal,
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF1E1442), Color(0xFF0E0A24)],
                ),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: const Color(0xFF38BDF8).withValues(alpha: 0.4)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('AI Twin', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                        decoration: BoxDecoration(color: const Color(0xFF38BDF8), borderRadius: BorderRadius.circular(6)),
                        child: const Text('BETA', style: TextStyle(color: Colors.black, fontSize: 8, fontWeight: FontWeight.bold)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  const Center(child: Icon(Icons.psychology, color: Color(0xFF38BDF8), size: 28)),
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xFF38BDF8).withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Center(
                      child: Text('Chat with AI Twin', style: TextStyle(color: Color(0xFF38BDF8), fontSize: 9, fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),

        // Widget 3: Live Location
        Expanded(
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFF0F0B24),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: Colors.white12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Live Location', style: TextStyle(color: Colors.white70, fontSize: 11)),
                    SizedBox(
                      height: 20,
                      width: 32,
                      child: Switch(
                        value: _isLocationOn,
                        activeColor: const Color(0xFF10B981),
                        onChanged: (v) => setState(() => _isLocationOn = v),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Icon(
                      Icons.location_on,
                      color: _isLocationOn ? const Color(0xFF10B981) : Colors.white30,
                      size: 20,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        _isLocationOn ? 'Dhaka, BD' : 'Offline',
                        style: TextStyle(
                          color: _isLocationOn ? Colors.white : Colors.white38,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  _isLocationOn ? 'Visible to Network' : 'Hidden Mode',
                  style: TextStyle(
                    color: _isLocationOn ? const Color(0xFF10B981) : Colors.white30,
                    fontSize: 9,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildUniverseTabs() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: List.generate(_tabs.length, (idx) {
          final isSel = _selectedTab == idx;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Text(_tabs[idx], style: TextStyle(color: isSel ? Colors.white : Colors.white60, fontSize: 12)),
              selected: isSel,
              selectedColor: const Color(0xFF6366F1),
              backgroundColor: const Color(0xFF140D2B),
              onSelected: (_) => setState(() => _selectedTab = idx),
            ),
          );
        }),
      ),
    );
  }

  Widget _buildNebulaPostsCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF0F0B24),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.white10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('NEBULA POSTS', style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold, letterSpacing: 1.0)),
              Icon(Icons.info_outline, color: Colors.white38, size: 16),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Stack(
              children: [
                Image.network(
                  'https://images.unsplash.com/photo-1507525428034-b723cf961d3e?auto=format&fit=crop&w=800&q=80',
                  height: 160,
                  width: double.infinity,
                  fit: BoxFit.cover,
                ),
                Positioned(
                  bottom: 12,
                  left: 12,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(12)),
                    child: const Text('“Chasing sunsets and bigger goals.”', style: TextStyle(color: Colors.white, fontSize: 11, fontStyle: FontStyle.italic)),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              icon: const Icon(Icons.auto_awesome, color: Colors.white, size: 16),
              label: const Text('Create Nebula Post', style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold)),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF6366F1),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
              onPressed: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Nebula Post Composer active!')),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildConnectionGalaxyCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF0F0B24),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.white10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('CONNECTION GALAXY', style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold, letterSpacing: 1.0)),
              Icon(Icons.hub, color: Color(0xFF38BDF8), size: 18),
            ],
          ),
          const SizedBox(height: 14),
          Center(
            child: Stack(
              alignment: Alignment.center,
              children: [
                Container(
                  width: 140,
                  height: 140,
                  decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: const Color(0xFF38BDF8).withValues(alpha: 0.3))),
                ),
                const CircleAvatar(
                  radius: 26,
                  backgroundImage: NetworkImage('https://images.unsplash.com/photo-1535713875002-d1d0cf377fde?auto=format&fit=crop&w=200&q=80'),
                ),
                // Orbiting planetary stars
                const Positioned(
                  top: 8,
                  left: 20,
                  child: CircleAvatar(radius: 12, backgroundImage: NetworkImage('https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?auto=format&fit=crop&w=150&q=80')),
                ),
                const Positioned(
                  top: 25,
                  right: 15,
                  child: CircleAvatar(radius: 14, backgroundImage: NetworkImage('https://images.unsplash.com/photo-1494790108377-be9c29b29330?auto=format&fit=crop&w=150&q=80')),
                ),
                const Positioned(
                  bottom: 12,
                  right: 35,
                  child: CircleAvatar(radius: 11, backgroundImage: NetworkImage('https://images.unsplash.com/photo-1500648767791-00dcc994a43e?auto=format&fit=crop&w=150&q=80')),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _GalaxyLegend(color: Color(0xFF10B981), label: 'Close Friends'),
              _GalaxyLegend(color: Color(0xFF38BDF8), label: 'Friends'),
              _GalaxyLegend(color: Color(0xFFA855F7), label: 'Community'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildExperienceTimelineCard() {
    final milestones = [
      {'year': '2024', 'title': 'Launched Nexora App', 'desc': 'Changing the way people connect'},
      {'year': '2023', 'title': 'Digital Entrepreneur', 'desc': 'Built multiple digital products'},
      {'year': '2021', 'title': 'Community Leader', 'desc': 'Empowered 50K+ people globally'},
      {'year': '2019', 'title': 'Content Creator', 'desc': 'Started my digital journey'},
    ];

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF0F0B24),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.white10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('EXPERIENCE TIMELINE', style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold, letterSpacing: 1.0)),
          const SizedBox(height: 14),
          ...milestones.map((m) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(color: const Color(0xFF6366F1), borderRadius: BorderRadius.circular(10)),
                    child: Text(m['year']!, style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(m['title']!, style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold)),
                        Text(m['desc']!, style: const TextStyle(color: Colors.white54, fontSize: 11)),
                      ],
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildLifeControlCenterCard() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [Color(0xFF140B30), Color(0xFF090618)]),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFF818CF8).withValues(alpha: 0.4), width: 1.5),
      ),
      child: Column(
        children: [
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('LIFE CONTROL CENTER', style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold, letterSpacing: 1.0)),
              Icon(Icons.public, color: Color(0xFF818CF8), size: 20),
            ],
          ),
          const SizedBox(height: 16),
          // Holographic City Globe in Center
          Stack(
            alignment: Alignment.center,
            children: [
              Container(
                width: 120,
                height: 120,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const RadialGradient(colors: [Color(0xFF38BDF8), Color(0xFF1E1B4B)]),
                  boxShadow: [
                    BoxShadow(color: const Color(0xFF38BDF8).withValues(alpha: 0.4), blurRadius: 20),
                  ],
                ),
                child: const Icon(Icons.location_city, color: Colors.white, size: 54),
              ),
            ],
          ),
          const SizedBox(height: 16),
          // 6 Dimension Metrics Grid (Screen #2)
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildLifeDimension('Health', '87', '❤️'),
              _buildLifeDimension('Wealth', '+32%', '📈'),
              _buildLifeDimension('Mind', '72%', '🧠'),
              _buildLifeDimension('Impact', '12.5K', '👥'),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [Color(0xFF10B981), Color(0xFF059669)]),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Text('Balance Score: 93%', style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  Widget _buildLifeDimension(String title, String val, String emoji) {
    return Column(
      children: [
        Text(emoji, style: const TextStyle(fontSize: 16)),
        const SizedBox(height: 2),
        Text(val, style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold)),
        Text(title, style: const TextStyle(color: Colors.white54, fontSize: 10)),
      ],
    );
  }

  Widget _buildImmersivePostViewer() {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF0F0B24),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.white10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                const CircleAvatar(radius: 16, backgroundImage: NetworkImage('https://images.unsplash.com/photo-1535713875002-d1d0cf377fde?auto=format&fit=crop&w=150&q=80')),
                const SizedBox(width: 8),
                const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Babu Sarder', style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold)),
                    Text('May 25 • Dhaka', style: TextStyle(color: Colors.white38, fontSize: 10)),
                  ],
                ),
                const Spacer(),
                const Icon(Icons.more_horiz, color: Colors.white54),
              ],
            ),
          ),
          Image.network(
            'https://images.unsplash.com/photo-1518709268805-4e9042af9f23?auto=format&fit=crop&w=800&q=80',
            height: 180,
            width: double.infinity,
            fit: BoxFit.cover,
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('“Sometimes you just have to disconnect to reconnect with your purpose.”', style: TextStyle(color: Colors.white70, fontSize: 12)),
                const SizedBox(height: 8),
                const Row(
                  children: [
                    Icon(Icons.favorite, color: Colors.redAccent, size: 16),
                    SizedBox(width: 4),
                    Text('12.5K', style: TextStyle(color: Colors.white70, fontSize: 11)),
                    SizedBox(width: 14),
                    Icon(Icons.chat_bubble_outline, color: Colors.white70, size: 16),
                    SizedBox(width: 4),
                    Text('1.2K', style: TextStyle(color: Colors.white70, fontSize: 11)),
                    SizedBox(width: 14),
                    Icon(Icons.share, color: Colors.white70, size: 16),
                    SizedBox(width: 4),
                    Text('618', style: TextStyle(color: Colors.white70, fontSize: 11)),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAiInsightsCard() {
    final insights = [
      'You are most productive at night 🌙',
      'Content about motivation gets 4x engagement 📈',
      'You inspire people worldwide with your journey ✨',
      'Leadership & Visionary index: 94% 🚀',
    ];

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF0F0B24),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.white10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('AI INSIGHTS ABOUT YOU', style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold, letterSpacing: 1.0)),
          const SizedBox(height: 12),
          ...insights.map((ins) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  children: [
                    const Icon(Icons.auto_awesome, color: Color(0xFF38BDF8), size: 16),
                    const SizedBox(width: 8),
                    Expanded(child: Text(ins, style: const TextStyle(color: Colors.white70, fontSize: 12))),
                  ],
                ),
              )),
        ],
      ),
    );
  }

  Widget _buildQuickActionOrb() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFF0F0B24),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFEC4899).withValues(alpha: 0.3)),
      ),
      child: Column(
        children: [
          const Text('QUICK ACTION ORB', style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold, letterSpacing: 1.0)),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildOrbItem(Icons.sensors, 'Go Live', const Color(0xFFEF4444), () {
                Navigator.of(context).push(MaterialPageRoute(builder: (_) => const LiveStreamBroadcastScreen(title: 'Nexora Live')));
              }),
              _buildOrbItem(Icons.handshake, 'Deals Escrow', const Color(0xFF10B981), () {
                Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SecureDealShellScreen()));
              }),
              _buildOrbItem(Icons.videocam, 'HD Record', const Color(0xFF38BDF8), () {
                Navigator.of(context).push(MaterialPageRoute(builder: (_) => const HdCameraScreen(initialCaptureMode: 'VIDEO')));
              }),
              _buildOrbItem(Icons.mic, 'Voice Room', const Color(0xFFA855F7), () {
                Navigator.of(context).push(MaterialPageRoute(builder: (_) => const VoiceRoomScreen(roomName: 'Nexora Visionaries')));
              }),
              _buildOrbItem(Icons.lock, 'Secret Vault', const Color(0xFFF59E0B), _showSecretVaultModal),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildOrbItem(IconData icon, String label, Color color, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: color.withValues(alpha: 0.15),
              border: Border.all(color: color, width: 1.5),
            ),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(height: 6),
          Text(label, style: const TextStyle(color: Colors.white70, fontSize: 10, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }

  Widget _buildSecretVaultCard() {
    return GestureDetector(
      onTap: _showSecretVaultModal,
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          gradient: const LinearGradient(colors: [Color(0xFF2E1065), Color(0xFF0F0B24)]),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: const Color(0xFFA855F7).withValues(alpha: 0.5)),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: const BoxDecoration(shape: BoxShape.circle, color: Color(0xFFA855F7)),
              child: const Icon(Icons.shield, color: Colors.white, size: 26),
            ),
            const SizedBox(width: 14),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('SECRET VAULT', style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold)),
                  SizedBox(height: 2),
                  Text('Your encrypted private memory space', style: TextStyle(color: Color(0xFFD8B4FE), fontSize: 11)),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward_ios, color: Colors.white54, size: 14),
          ],
        ),
      ),
    );
  }
}

class _GalaxyLegend extends StatelessWidget {
  final Color color;
  final String label;

  const _GalaxyLegend({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(width: 8, height: 8, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 4),
        Text(label, style: const TextStyle(color: Colors.white60, fontSize: 10)),
      ],
    );
  }
}
