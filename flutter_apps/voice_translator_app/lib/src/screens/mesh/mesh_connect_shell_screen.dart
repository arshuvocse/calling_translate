import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app_state.dart';
import '../../services/mesh_network_manager.dart';
import 'mesh_chat_list_screen.dart';
import 'mesh_home_dashboard_screen.dart';
import 'mesh_nearby_radar_screen.dart';
import 'mesh_onboarding_modal.dart';
import 'mesh_profile_screen.dart';
import 'mesh_sos_screen.dart';

class MeshConnectShellScreen extends StatefulWidget {
  final int initialIndex;

  const MeshConnectShellScreen({super.key, this.initialIndex = 0});

  @override
  State<MeshConnectShellScreen> createState() => _MeshConnectShellScreenState();
}

class _MeshConnectShellScreenState extends State<MeshConnectShellScreen> {
  late int _currentIndex;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;

    // Initialize offline state and bind logged-in user identity
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final user = context.read<AppState>().currentUser;
      MeshNetworkManager.instance.ensureInitialized();
      if (user != null) {
        MeshNetworkManager.instance.syncUserIdentity(
          userId: user.userId,
          displayName: user.displayName,
          avatarUrl: user.avatarUrl,
          authToken: user.token,
        );
      }
      MeshOnboardingModal.show(context, () {});
    });
  }

  void _onNavigateTab(int index) {
    setState(() => _currentIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC), // Crisp light theme background
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0.5,
        shadowColor: Colors.black12,
        leading: Builder(
          builder: (ctx) => IconButton(
            icon: const Icon(Icons.menu, color: Color(0xFF1E293B)),
            onPressed: () => Scaffold.of(ctx).openDrawer(),
          ),
        ),
        title: const Row(
          children: [
            Icon(Icons.hub, color: Color(0xFF1E60F4), size: 22),
            SizedBox(width: 8),
            Text(
              'MeshConnect',
              style: TextStyle(
                color: Color(0xFF0F172A),
                fontSize: 18,
                fontWeight: FontWeight.bold,
                letterSpacing: -0.3,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Badge(
              smallSize: 8,
              backgroundColor: Color(0xFFEF4444),
              child: Icon(Icons.notifications_none, color: Color(0xFF475569)),
            ),
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  backgroundColor: Color(0xFF1E60F4),
                  content: Text('Offline broadcast and mesh network are active'),
                ),
              );
            },
          ),
          const SizedBox(width: 4),
        ],
      ),
      drawer: Drawer(
        backgroundColor: Colors.white,
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            DrawerHeader(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFF1E60F4), Color(0xFF1045B0)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: const BoxDecoration(color: Colors.white24, shape: BoxShape.circle),
                    child: const Icon(Icons.hub, color: Colors.white, size: 28),
                  ),
                  const SizedBox(height: 10),
                  const Text('MeshConnect P2P', style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.bold)),
                  const Text('Stay connected without internet', style: TextStyle(color: Colors.white70, fontSize: 12)),
                ],
              ),
            ),
            ListTile(
              leading: const Icon(Icons.bluetooth, color: Color(0xFF1E60F4)),
              title: const Text('Mesh Network Status', style: TextStyle(color: Color(0xFF1E293B), fontWeight: FontWeight.w600)),
              trailing: Switch(
                value: MeshNetworkManager.instance.isMeshActive,
                activeColor: const Color(0xFF10B981),
                onChanged: (val) {
                  setState(() {
                    MeshNetworkManager.instance.toggleMeshNetwork(val);
                  });
                },
              ),
            ),
            ListTile(
              leading: const Icon(Icons.info_outline, color: Color(0xFF64748B)),
              title: const Text('Onboarding Feature Guide', style: TextStyle(color: Color(0xFF1E293B))),
              onTap: () {
                Navigator.pop(context);
                MeshOnboardingModal.show(context, () {});
              },
            ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.cloud_done, color: Color(0xFF10B981)),
              title: const Text('Return to Online Mode', style: TextStyle(color: Color(0xFF10B981), fontWeight: FontWeight.bold)),
              onTap: () {
                Navigator.pop(context);
                Navigator.pop(context);
              },
            ),
          ],
        ),
      ),
      body: IndexedStack(
        index: _currentIndex,
        children: [
          MeshHomeDashboardScreen(onNavigateTab: _onNavigateTab),
          const MeshChatListScreen(),
          const MeshNearbyRadarScreen(),
          const MeshSosScreen(),
          const MeshProfileScreen(),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: Color(0xFFE2E8F0), width: 1)),
        ),
        child: BottomNavigationBar(
          currentIndex: _currentIndex,
          onTap: (index) => setState(() => _currentIndex = index),
          backgroundColor: Colors.white,
          elevation: 0,
          type: BottomNavigationBarType.fixed,
          selectedItemColor: const Color(0xFF1E60F4),
          unselectedItemColor: const Color(0xFF94A3B8),
          selectedLabelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11),
          unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.w500, fontSize: 11),
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.home_filled),
              label: 'Home',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.chat_bubble_outline),
              label: 'Chat',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.groups_outlined),
              label: 'Nearby',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.emergency),
              label: 'SOS',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.person_outline),
              label: 'Profile',
            ),
          ],
        ),
      ),
    );
  }
}
