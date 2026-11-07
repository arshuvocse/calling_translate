import 'package:flutter/material.dart';
import '../../models/user_profile_details.dart';
import 'contact_basic_info_screen.dart';
import 'detailed_about_screen.dart';
import 'edit_profile_screen.dart';
import 'social_links_screen.dart';

/// Modal bottom sheet matching Screen 8 of the Facebook-style profile mockup.
/// Displays quick navigation options with colored icon badges, subtitles,
/// and chevron links to respective profile edit/about screens.
class AboutMeBottomSheet extends StatefulWidget {
  final UserProfileDetails profile;
  final Function(UserProfileDetails updatedProfile)? onUpdated;

  const AboutMeBottomSheet({
    super.key,
    required this.profile,
    this.onUpdated,
  });

  static Future<void> show(
    BuildContext context, {
    required UserProfileDetails profile,
    Function(UserProfileDetails updatedProfile)? onUpdated,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => AboutMeBottomSheet(
        profile: profile,
        onUpdated: onUpdated,
      ),
    );
  }

  @override
  State<AboutMeBottomSheet> createState() => _AboutMeBottomSheetState();
}

class _AboutMeBottomSheetState extends State<AboutMeBottomSheet> {
  late UserProfileDetails _profile;

  @override
  void initState() {
    super.initState();
    _profile = widget.profile;
  }

  void _updateProfile(UserProfileDetails updated) {
    setState(() => _profile = updated);
    widget.onUpdated?.call(updated);
  }

  @override
  Widget build(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);
    final maxHeight = mediaQuery.size.height * 0.90;

    return Container(
      constraints: BoxConstraints(maxHeight: maxHeight),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        boxShadow: [
          BoxShadow(
            color: Color(0x33000000),
            blurRadius: 20,
            offset: Offset(0, -4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Drag handle
          Center(
            child: Container(
              margin: const EdgeInsets.only(top: 10, bottom: 6),
              width: 44,
              height: 4.5,
              decoration: BoxDecoration(
                color: const Color(0xFFCBD5E1),
                borderRadius: BorderRadius.circular(3),
              ),
            ),
          ),

          // Gradient Top Header (Screen 8 matching)
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF2563EB), Color(0xFF4F46E5), Color(0xFF7C3AED)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(22),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x2E4F46E5),
                  blurRadius: 14,
                  offset: Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              children: [
                // Circular White Icon Card
                Container(
                  width: 50,
                  height: 50,
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Color(0x1F000000),
                        blurRadius: 8,
                        offset: Offset(0, 2),
                      ),
                    ],
                  ),
                  child: const Center(
                    child: Icon(
                      Icons.person_rounded,
                      color: Color(0xFF4F46E5),
                      size: 28,
                    ),
                  ),
                ),
                const SizedBox(width: 14),

                // Title & Subtitle
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: const [
                      Text(
                        'About Me',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 19,
                          fontWeight: FontWeight.bold,
                          letterSpacing: -0.3,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Know more about me',
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),

                // Close Button
                InkWell(
                  onTap: () => Navigator.of(context).pop(),
                  borderRadius: BorderRadius.circular(20),
                  child: Container(
                    padding: const EdgeInsets.all(7),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.close_rounded,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Scrollable List of Sections
          Flexible(
            child: ListView(
              shrinkWrap: true,
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
              children: [
                // 1. Personal information
                _buildOptionTile(
                  icon: Icons.person_rounded,
                  iconBg: const Color(0xFF2563EB),
                  title: 'Personal information',
                  subtitle: 'Name, gender, birthday, relationship status',
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => EditProfileScreen(
                          profile: _profile,
                          onSaved: _updateProfile,
                        ),
                      ),
                    );
                  },
                ),
                _buildDivider(),

                // 2. Profile Category
                _buildOptionTile(
                  icon: Icons.school_rounded,
                  iconBg: const Color(0xFF8B5CF6),
                  title: 'Profile Category',
                  subtitle: _profile.profileCategory.isNotEmpty
                      ? _profile.profileCategory
                      : 'Student',
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => EditProfileScreen(
                          profile: _profile,
                          onSaved: _updateProfile,
                        ),
                      ),
                    );
                  },
                ),
                _buildDivider(),

                // 3. Work
                _buildOptionTile(
                  icon: Icons.work_rounded,
                  iconBg: const Color(0xFFF97316),
                  title: 'Work',
                  subtitle: _profile.work.isNotEmpty
                      ? '${_profile.work}${_profile.workNote.isNotEmpty ? ' (${_profile.workNote})' : ''}'
                      : 'Not working (Open to opportunities)',
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => DetailedAboutScreen(
                          profile: _profile,
                          initialTabIndex: 1, // Work and education
                          onSaved: _updateProfile,
                        ),
                      ),
                    );
                  },
                ),
                _buildDivider(),

                // 4. Education
                _buildOptionTile(
                  icon: Icons.menu_book_rounded,
                  iconBg: const Color(0xFF10B981),
                  title: 'Education',
                  subtitle: _profile.education.isNotEmpty
                      ? '${_profile.education}${_profile.educationDegree.isNotEmpty ? ' (${_profile.educationDegree})' : ''}'
                      : 'Dhaka University (Computer Science)',
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => DetailedAboutScreen(
                          profile: _profile,
                          initialTabIndex: 1, // Work and education
                          onSaved: _updateProfile,
                        ),
                      ),
                    );
                  },
                ),
                _buildDivider(),

                // 5. Places Lived
                _buildOptionTile(
                  icon: Icons.location_on_rounded,
                  iconBg: const Color(0xFF0284C7),
                  title: 'Places Lived',
                  subtitle: 'Current, Permanent & Forum live',
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => DetailedAboutScreen(
                          profile: _profile,
                          initialTabIndex: 2, // Places lived
                          onSaved: _updateProfile,
                        ),
                      ),
                    );
                  },
                ),
                _buildDivider(),

                // 6. Contact Info
                _buildOptionTile(
                  icon: Icons.call_rounded,
                  iconBg: const Color(0xFF059669),
                  title: 'Contact Info',
                  subtitle: 'Phone, Email, Website',
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => ContactBasicInfoScreen(
                          profile: _profile,
                          onSaved: _updateProfile,
                        ),
                      ),
                    );
                  },
                ),
                _buildDivider(),

                // 7. Social Links
                _buildOptionTile(
                  icon: Icons.share_rounded,
                  iconBg: const Color(0xFFEC4899),
                  title: 'Social Links',
                  subtitle: 'All your social media links',
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => SocialLinksScreen(
                          profile: _profile,
                          onSaved: _updateProfile,
                        ),
                      ),
                    );
                  },
                ),

                const SizedBox(height: 24),

                // Bottom Tagline & Decorative Underline
                Center(
                  child: Column(
                    children: [
                      Text(
                        "Let's do something amazing together!",
                        style: TextStyle(
                          color: const Color(0xFF4F46E5).withValues(alpha: 0.9),
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          fontStyle: FontStyle.italic,
                          letterSpacing: 0.2,
                        ),
                      ),
                      const SizedBox(height: 6),
                      CustomPaint(
                        size: const Size(120, 8),
                        painter: _DecorativeSquigglePainter(),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOptionTile({
    required IconData icon,
    required Color iconBg,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      splashColor: iconBg.withValues(alpha: 0.08),
      highlightColor: iconBg.withValues(alpha: 0.04),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
        child: Row(
          children: [
            // Icon Badge
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: iconBg.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: Center(
                child: Icon(icon, color: iconBg, size: 20),
              ),
            ),
            const SizedBox(width: 14),

            // Texts
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFF64748B),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),

            // Chevron
            const Icon(
              Icons.chevron_right_rounded,
              color: Color(0xFF94A3B8),
              size: 20,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDivider() {
    return const Padding(
      padding: EdgeInsets.symmetric(horizontal: 12),
      child: Divider(
        height: 1,
        thickness: 0.7,
        color: Color(0xFFF1F5F9),
      ),
    );
  }
}

/// Squiggle decorative wave painter matching bottom tagline in Screen 8
class _DecorativeSquigglePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFF818CF8)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;

    final path = Path();
    path.moveTo(0, size.height / 2);
    final width = size.width;
    final waveLength = width / 4;

    for (double x = 0; x < width; x += waveLength) {
      path.relativeQuadraticBezierTo(
        waveLength / 4,
        -size.height / 2,
        waveLength / 2,
        0,
      );
      path.relativeQuadraticBezierTo(
        waveLength / 4,
        size.height / 2,
        waveLength / 2,
        0,
      );
    }

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
