import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class DataStorageScreen extends StatefulWidget {
  const DataStorageScreen({super.key});

  @override
  State<DataStorageScreen> createState() => _DataStorageScreenState();
}

class _DataStorageScreenState extends State<DataStorageScreen> {
  static const _prefsKey = 'skayhigh_data_storage_v1';
  double _cacheSizeMb = 0.0;
  bool _dataSaver = false;
  bool _autoDownloadWifiOnly = true;
  bool _highQualityUploads = true;

  @override
  void initState() {
    super.initState();
    _loadDataPrefs();
  }

  Future<void> _loadDataPrefs() async {
    final currentBytes = PaintingBinding.instance.imageCache.currentSizeBytes;
    try {
      final prefs = await SharedPreferences.getInstance();
      if (mounted) {
        setState(() {
          _dataSaver = prefs.getBool('${_prefsKey}_saver') ?? _dataSaver;
          _autoDownloadWifiOnly = prefs.getBool('${_prefsKey}_wifi') ?? _autoDownloadWifiOnly;
          _highQualityUploads = prefs.getBool('${_prefsKey}_hq') ?? _highQualityUploads;
          _cacheSizeMb = double.parse((currentBytes / (1024 * 1024)).toStringAsFixed(1));
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _cacheSizeMb = double.parse((currentBytes / (1024 * 1024)).toStringAsFixed(1));
        });
      }
    }
  }

  Future<void> _saveDataPrefs() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('${_prefsKey}_saver', _dataSaver);
      await prefs.setBool('${_prefsKey}_wifi', _autoDownloadWifiOnly);
      await prefs.setBool('${_prefsKey}_hq', _highQualityUploads);
    } catch (_) {}
  }

  void _clearCache() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          'Clear Cache?',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Color(0xFF0F172A)),
        ),
        content: Text(
          'This will free up ${_cacheSizeMb.toStringAsFixed(1)} MB by clearing cached media, temporary previews, and web data. Your personal files and account data will not be affected.',
          style: const TextStyle(fontSize: 14, color: Color(0xFF64748B), height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel', style: TextStyle(color: Color(0xFF64748B), fontWeight: FontWeight.w600)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF2563EB),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            onPressed: () {
              Navigator.pop(ctx);
              PaintingBinding.instance.imageCache.clear();
              PaintingBinding.instance.imageCache.clearLiveImages();
              setState(() {
                _cacheSizeMb = 0.0;
              });
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: const Text('Cache cleared successfully! 0.0 MB used.'),
                  behavior: SnackBarBehavior.floating,
                  backgroundColor: const Color(0xFF16A34A),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
              );
            },
            child: const Text('Clear', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  void _requestDataDownload() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          'Download Your Information',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Color(0xFF0F172A)),
        ),
        content: const Text(
          'We will prepare an HTML / JSON archive of your profile, posts, photos, comments, and messages. You will receive an email link with your download file within 24 to 48 hours.',
          style: TextStyle(fontSize: 14, color: Color(0xFF64748B), height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel', style: TextStyle(color: Color(0xFF64748B))),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF2563EB),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            onPressed: () {
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: const Text('Data export requested. We will email you when ready!'),
                  behavior: SnackBarBehavior.floating,
                  backgroundColor: const Color(0xFF2563EB),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
              );
            },
            child: const Text('Request Archive', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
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
          'Data & Storage',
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
          // Storage Overview Card
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFE2E8F0)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.02),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.pie_chart_outline, color: Color(0xFF14B8A6), size: 22),
                    SizedBox(width: 8),
                    Text(
                      'Storage Breakdown',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Color(0xFF0F172A)),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Multi-colored progress bar
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: SizedBox(
                    height: 12,
                    child: Row(
                      children: [
                        Expanded(flex: 25, child: Container(color: const Color(0xFF2563EB))), // App
                        Expanded(flex: 40, child: Container(color: const Color(0xFF8B5CF6))), // Media
                        Expanded(flex: _cacheSizeMb > 0 ? 20 : 0, child: Container(color: const Color(0xFFF59E0B))), // Cache
                        Expanded(flex: 15, child: Container(color: const Color(0xFFE2E8F0))), // Other
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),

                // Legend
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _buildLegendDot(const Color(0xFF2563EB), 'App (68 MB)'),
                    _buildLegendDot(const Color(0xFF8B5CF6), 'Media (184 MB)'),
                    _buildLegendDot(const Color(0xFFF59E0B), 'Cache (${_cacheSizeMb.toStringAsFixed(1)} MB)'),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          const Text(
            'Data Usage',
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFF64748B)),
          ),
          const SizedBox(height: 10),

          // Manage Data switches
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
                  value: _dataSaver,
                  onChanged: (val) {
                    setState(() => _dataSaver = val);
                    _saveDataPrefs();
                  },
                  title: const Text('Data Saver Mode', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: Color(0xFF0F172A))),
                  subtitle: const Text('Lowers video resolution and disables autoplay on cellular data', style: TextStyle(fontSize: 12, color: Color(0xFF64748B))),
                ),
                const Divider(height: 1, color: Color(0xFFF1F5F9)),
                SwitchListTile(
                  activeColor: const Color(0xFF2563EB),
                  value: _autoDownloadWifiOnly,
                  onChanged: (val) {
                    setState(() => _autoDownloadWifiOnly = val);
                    _saveDataPrefs();
                  },
                  title: const Text('Auto-download Media on Wi-Fi Only', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: Color(0xFF0F172A))),
                  subtitle: const Text('Prevents heavy images and videos from consuming cellular data', style: TextStyle(fontSize: 12, color: Color(0xFF64748B))),
                ),
                const Divider(height: 1, color: Color(0xFFF1F5F9)),
                SwitchListTile(
                  activeColor: const Color(0xFF2563EB),
                  value: _highQualityUploads,
                  onChanged: (val) {
                    setState(() => _highQualityUploads = val);
                    _saveDataPrefs();
                  },
                  title: const Text('Upload at Highest Quality', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: Color(0xFF0F172A))),
                  subtitle: const Text('Always upload videos and photos in full original resolution', style: TextStyle(fontSize: 12, color: Color(0xFF64748B))),
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // Clear Cache Card
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEF3C7),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.cleaning_services_outlined, color: Color(0xFFD97706), size: 22),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Clear Cache',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Color(0xFF0F172A)),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _cacheSizeMb > 0
                            ? '${_cacheSizeMb.toStringAsFixed(1)} MB temporary files'
                            : 'Cache is clean (0.0 MB)',
                        style: TextStyle(
                          fontSize: 13,
                          color: _cacheSizeMb > 0 ? const Color(0xFF64748B) : const Color(0xFF16A34A),
                          fontWeight: _cacheSizeMb == 0 ? FontWeight.bold : FontWeight.normal,
                        ),
                      ),
                    ],
                  ),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _cacheSizeMb > 0 ? const Color(0xFF2563EB) : const Color(0xFFE2E8F0),
                    foregroundColor: _cacheSizeMb > 0 ? Colors.white : const Color(0xFF94A3B8),
                    elevation: 0,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  ),
                  onPressed: _cacheSizeMb > 0 ? _clearCache : null,
                  child: const Text('Clear', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                ),
              ],
            ),
          ),

          const SizedBox(height: 12),

          // Download Your Info Card
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEFF6FF),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.cloud_download_outlined, color: Color(0xFF2563EB), size: 22),
                ),
                const SizedBox(width: 14),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Download Your Info',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Color(0xFF0F172A)),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Get a copy of everything you\'ve shared',
                        style: TextStyle(fontSize: 13, color: Color(0xFF64748B)),
                      ),
                    ],
                  ),
                ),
                OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: Color(0xFFCBD5E1)),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  ),
                  onPressed: _requestDataDownload,
                  child: const Text('Download', style: TextStyle(color: Color(0xFF0F172A), fontWeight: FontWeight.bold, fontSize: 13)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLegendDot(Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(width: 8, height: 8, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 6),
        Text(label, style: const TextStyle(fontSize: 12, color: Color(0xFF64748B))),
      ],
    );
  }
}

