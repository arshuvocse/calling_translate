import 'package:flutter/material.dart';

class PostReachScreen extends StatefulWidget {
  const PostReachScreen({super.key});

  @override
  State<PostReachScreen> createState() => _PostReachScreenState();
}

class _PostReachScreenState extends State<PostReachScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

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
          'Post Reach',
          style: TextStyle(
            color: Color(0xFF0F172A),
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(48),
          child: Container(
            color: Colors.white,
            child: TabBar(
              controller: _tabController,
              indicatorColor: const Color(0xFF2563EB),
              indicatorWeight: 3,
              labelColor: const Color(0xFF2563EB),
              unselectedLabelColor: const Color(0xFF64748B),
              labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
              tabs: const [
                Tab(text: 'Overview'),
                Tab(text: 'Top Posts'),
                Tab(text: 'Audience'),
              ],
            ),
          ),
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildOverviewTab(),
          _buildTopPostsTab(),
          _buildAudienceTab(),
        ],
      ),
    );
  }

  Widget _buildOverviewTab() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Total Reach Main Card
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFE2E8F0)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.02),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Total Reach',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF64748B),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xFFDCFCE7),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Row(
                      children: [
                        Icon(Icons.arrow_upward, color: Color(0xFF16A34A), size: 12),
                        SizedBox(width: 4),
                        Text(
                          '+21% last 7 days',
                          style: TextStyle(
                            color: Color(0xFF16A34A),
                            fontWeight: FontWeight.bold,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              const Text(
                '12,450',
                style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF0F172A),
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 16),

              // Smooth Area Chart
              SizedBox(
                height: 130,
                width: double.infinity,
                child: CustomPaint(
                  painter: _SmoothReachChartPainter(),
                ),
              ),
              const SizedBox(height: 8),
              const Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Mon', style: TextStyle(color: Color(0xFF94A3B8), fontSize: 11)),
                  Text('Tue', style: TextStyle(color: Color(0xFF94A3B8), fontSize: 11)),
                  Text('Wed', style: TextStyle(color: Color(0xFF94A3B8), fontSize: 11)),
                  Text('Thu', style: TextStyle(color: Color(0xFF94A3B8), fontSize: 11)),
                  Text('Fri', style: TextStyle(color: Color(0xFF94A3B8), fontSize: 11)),
                  Text('Sat', style: TextStyle(color: Color(0xFF94A3B8), fontSize: 11)),
                  Text('Sun', style: TextStyle(color: Color(0xFF94A3B8), fontSize: 11)),
                ],
              ),
            ],
          ),
        ),

        const SizedBox(height: 16),

        // Quick Stats Grid
        Row(
          children: [
            Expanded(child: _buildMetricTile('Impressions', '34.8K', '+18%', Icons.visibility_outlined, const Color(0xFF3B82F6))),
            const SizedBox(width: 12),
            Expanded(child: _buildMetricTile('Engagement', '4,210', '+14%', Icons.thumb_up_alt_outlined, const Color(0xFF10B981))),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(child: _buildMetricTile('Profile Visits', '1,180', '+9%', Icons.person_search_outlined, const Color(0xFFF59E0B))),
            const SizedBox(width: 12),
            Expanded(child: _buildMetricTile('Link Clicks', '540', '+28%', Icons.touch_app_outlined, const Color(0xFF8B5CF6))),
          ],
        ),

        const SizedBox(height: 20),

        // Top Posts Section
        const Text(
          'Top Posts',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: Color(0xFF0F172A),
          ),
        ),
        const SizedBox(height: 10),

        _buildPostPerformanceCard(
          title: 'Beautiful place in Dubai 💙',
          category: 'Travel / Life',
          reach: '8.2K',
          comments: '236',
          imageUrl: 'https://images.unsplash.com/photo-1512453979798-5ea266f8880c?w=150',
        ),
        const SizedBox(height: 10),
        _buildPostPerformanceCard(
          title: 'Morning walk & photography ☕',
          category: 'Photography',
          reach: '5.4K',
          comments: '148',
          imageUrl: 'https://images.unsplash.com/photo-1506744038136-46273834b3fb?w=150',
        ),
        const SizedBox(height: 10),
        _buildPostPerformanceCard(
          title: 'Tech conference highlights 🚀',
          category: 'Technology',
          reach: '3.8K',
          comments: '92',
          imageUrl: 'https://images.unsplash.com/photo-1515187029135-18ee286d815b?w=150',
        ),
      ],
    );
  }

  Widget _buildTopPostsTab() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text(
          'Ranked by Total Impressions & Reach',
          style: TextStyle(color: Color(0xFF64748B), fontSize: 13),
        ),
        const SizedBox(height: 12),
        _buildPostPerformanceCard(
          title: 'Beautiful place in Dubai 💙',
          category: 'Travel / Life',
          reach: '8,240',
          comments: '236',
          imageUrl: 'https://images.unsplash.com/photo-1512453979798-5ea266f8880c?w=150',
        ),
        const SizedBox(height: 10),
        _buildPostPerformanceCard(
          title: 'Morning walk & photography ☕',
          category: 'Photography',
          reach: '5,410',
          comments: '148',
          imageUrl: 'https://images.unsplash.com/photo-1506744038136-46273834b3fb?w=150',
        ),
        const SizedBox(height: 10),
        _buildPostPerformanceCard(
          title: 'Tech conference highlights 🚀',
          category: 'Technology',
          reach: '3,820',
          comments: '92',
          imageUrl: 'https://images.unsplash.com/photo-1515187029135-18ee286d815b?w=150',
        ),
        const SizedBox(height: 10),
        _buildPostPerformanceCard(
          title: 'SkayHigh AI Feature Demo 🔥',
          category: 'Innovation',
          reach: '2,950',
          comments: '64',
          imageUrl: 'https://images.unsplash.com/photo-1518770660439-4636190af475?w=150',
        ),
      ],
    );
  }

  Widget _buildAudienceTab() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Age Demographics', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Color(0xFF0F172A))),
              const SizedBox(height: 14),
              _buildBarRow('18 - 24', 0.38, '38%'),
              const SizedBox(height: 10),
              _buildBarRow('25 - 34', 0.45, '45%'),
              const SizedBox(height: 10),
              _buildBarRow('35 - 44', 0.12, '12%'),
              const SizedBox(height: 10),
              _buildBarRow('45+', 0.05, '5%'),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Top Locations', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Color(0xFF0F172A))),
              const SizedBox(height: 14),
              _buildBarRow('Dhaka, Bangladesh', 0.62, '62%'),
              const SizedBox(height: 10),
              _buildBarRow('Chittagong, Bangladesh', 0.18, '18%'),
              const SizedBox(height: 10),
              _buildBarRow('Sylhet, Bangladesh', 0.12, '12%'),
              const SizedBox(height: 10),
              _buildBarRow('Others', 0.08, '8%'),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildBarRow(String label, double fraction, String percentText) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: const TextStyle(fontSize: 13, color: Color(0xFF334155))),
            Text(percentText, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF0F172A))),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: fraction,
            backgroundColor: const Color(0xFFF1F5F9),
            valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF2563EB)),
            minHeight: 8,
          ),
        ),
      ],
    );
  }

  Widget _buildMetricTile(String label, String value, String growth, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Icon(icon, color: color, size: 20),
              Text(growth, style: const TextStyle(color: Color(0xFF16A34A), fontSize: 11, fontWeight: FontWeight.bold)),
            ],
          ),
          const SizedBox(height: 10),
          Text(value, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Color(0xFF0F172A))),
          const SizedBox(height: 2),
          Text(label, style: const TextStyle(fontSize: 12, color: Color(0xFF64748B))),
        ],
      ),
    );
  }

  Widget _buildPostPerformanceCard({
    required String title,
    required String category,
    required String reach,
    required String comments,
    required String imageUrl,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: Image.network(
              imageUrl,
              width: 52,
              height: 52,
              fit: BoxFit.cover,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFF0F172A)),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(category, style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 12)),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '$reach reach',
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFF2563EB)),
              ),
              const SizedBox(height: 4),
              Text(
                '$comments comments',
                style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SmoothReachChartPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final points = [
      Offset(0, size.height * 0.75),
      Offset(size.width * 0.16, size.height * 0.65),
      Offset(size.width * 0.33, size.height * 0.50),
      Offset(size.width * 0.50, size.height * 0.40),
      Offset(size.width * 0.66, size.height * 0.48),
      Offset(size.width * 0.83, size.height * 0.25),
      Offset(size.width, size.height * 0.15),
    ];

    final path = Path();
    path.moveTo(points[0].dx, points[0].dy);

    for (int i = 0; i < points.length - 1; i++) {
      final p0 = points[i];
      final p1 = points[i + 1];
      final controlPoint = Offset((p0.dx + p1.dx) / 2, (p0.dy + p1.dy) / 2);
      path.quadraticBezierTo(p0.dx, p0.dy, controlPoint.dx, controlPoint.dy);
    }
    path.lineTo(points.last.dx, points.last.dy);

    // Gradient fill under the curve
    final fillPath = Path.from(path)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();

    final fillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          const Color(0xFF2563EB).withValues(alpha: 0.25),
          const Color(0xFF2563EB).withValues(alpha: 0.0),
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));

    canvas.drawPath(fillPath, fillPaint);

    // Stroke line
    final linePaint = Paint()
      ..color = const Color(0xFF2563EB)
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    canvas.drawPath(path, linePaint);

    // Draw peak point dot
    final dotPaint = Paint()..color = const Color(0xFF2563EB);
    final dotInner = Paint()..color = Colors.white;
    canvas.drawCircle(points.last, 6, dotPaint);
    canvas.drawCircle(points.last, 3, dotInner);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

