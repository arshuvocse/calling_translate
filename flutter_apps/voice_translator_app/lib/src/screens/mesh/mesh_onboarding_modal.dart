import 'package:flutter/material.dart';

class MeshOnboardingModal extends StatelessWidget {
  final VoidCallback onDismiss;

  const MeshOnboardingModal({super.key, required this.onDismiss});

  static void show(BuildContext context, VoidCallback onDismiss) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => MeshOnboardingModal(
        onDismiss: () {
          Navigator.pop(ctx);
          onDismiss();
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.88,
      decoration: const BoxDecoration(
        color: Color(0xFF0F172A),
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
        image: DecorationImage(
          image: NetworkImage('https://images.unsplash.com/photo-1510312305653-8ed496efae75?auto=format&fit=crop&w=800&q=80'),
          fit: BoxFit.cover,
          colorFilter: ColorFilter.mode(Color(0xD90D2350), BlendMode.darken),
        ),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
          child: Column(
            children: [
              // Top Sheet Handle
              Container(
                width: 44,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white30,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 18),

              // Feature Badges Header matching mockup
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _buildHeaderBadge(Icons.bluetooth, 'Bluetooth\nMesh'),
                  _buildHeaderBadge(Icons.lock_outline, 'End to End\nEncrypted'),
                  _buildHeaderBadge(Icons.groups, 'Nearby\nConnected'),
                  _buildHeaderBadge(Icons.battery_charging_full, 'Low Power\nOptimized'),
                ],
              ),

              const Spacer(),

              // Central Antenna / Camp Illustration
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: const Color(0xFF1E60F4).withValues(alpha: 0.35),
                  shape: BoxShape.circle,
                  border: Border.all(color: const Color(0xFF1E60F4), width: 2),
                ),
                child: const Center(
                  child: Icon(Icons.hub, color: Colors.white, size: 38),
                ),
              ),
              const SizedBox(height: 16),

              const Text(
                'MeshConnect',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 26,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'ইন্টারনেট ছাড়াই সংযুক্ত থাকুন',
                style: TextStyle(
                  color: Color(0xFF93C5FD),
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),

              const SizedBox(height: 24),

              // Description Card
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.white12),
                ),
                child: const Text(
                  'মোবাইল টাওয়ার বা ইন্টারনেট সংযোগ বিচ্ছিন্ন হলেও ব্লুটুথ মেশ নেটওয়ার্কের মাধ্যমে আশপাশের বন্ধুদের সাথে চ্যাট ও জরুরি SOS পাঠান।',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white70, fontSize: 12, height: 1.5),
                ),
              ),

              const Spacer(),

              // Primary Button ("চলুন শুরু করি")
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF1E60F4),
                    elevation: 0,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(25)),
                  ),
                  onPressed: onDismiss,
                  child: const Text(
                    'চলুন শুরু করি',
                    style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // Secondary Button ("আমি নতুন নই, লগইন করুন")
              SizedBox(
                width: double.infinity,
                height: 50,
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: Colors.white38, width: 1.2),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(25)),
                  ),
                  onPressed: onDismiss,
                  child: const Text(
                    'আমি নতুন নই, লগইন করুন',
                    style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w600),
                  ),
                ),
              ),
              const SizedBox(height: 12),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeaderBadge(IconData icon, String label) {
    return Column(
      children: [
        Icon(icon, color: const Color(0xFF60A5FA), size: 20),
        const SizedBox(height: 4),
        Text(
          label,
          textAlign: TextAlign.center,
          style: const TextStyle(color: Colors.white70, fontSize: 9, height: 1.2),
        ),
      ],
    );
  }
}
