import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../app_state.dart';
import '../../config.dart';
import '../../services/platform_audio_bridge.dart';
import 'marketplace_models.dart';
import 'marketplace_service.dart';

class MarketPlaceCreateListingScreen extends StatefulWidget {
  final String initialType; // 'Sell' or 'Buy'
  final MarketListingModel? editingListing;

  const MarketPlaceCreateListingScreen({
    super.key,
    this.initialType = 'Sell',
    this.editingListing,
  });

  @override
  State<MarketPlaceCreateListingScreen> createState() => _MarketPlaceCreateListingScreenState();
}

class _MarketPlaceCreateListingScreenState extends State<MarketPlaceCreateListingScreen> {
  late String _selectedType; // 'Buy' or 'Sell'
  String _selectedCategory = 'Mobiles & Tablets';
  String _selectedCondition = 'New';

  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _priceController = TextEditingController();
  final TextEditingController _locationController = TextEditingController(text: 'Dhaka');
  final TextEditingController _descController = TextEditingController();

  final List<String> _selectedPhotos = [];
  bool _isPublishing = false;
  bool _enableSecureDeal = true;

  final List<String> _samplePhotoPresets = [
    'https://images.unsplash.com/photo-1511707171634-5f897ff02aa9?auto=format&fit=crop&w=800&q=80',
    'https://images.unsplash.com/photo-1555041469-a586c61ea9bc?auto=format&fit=crop&w=800&q=80',
    'https://images.unsplash.com/photo-1515372039744-b8f02a3ae446?auto=format&fit=crop&w=800&q=80',
    'https://images.unsplash.com/photo-1496181133206-80ce9b88a853?auto=format&fit=crop&w=800&q=80',
    'https://images.unsplash.com/photo-1551028719-00167b16eac5?auto=format&fit=crop&w=800&q=80',
  ];

  @override
  void initState() {
    super.initState();
    final editing = widget.editingListing;
    if (editing != null) {
      _selectedType = editing.type;
      _selectedCategory = editing.category;
      _selectedCondition = editing.condition;
      _titleController.text = editing.title;
      _priceController.text = editing.price.toStringAsFixed(0);
      _locationController.text = editing.location;
      _descController.text = editing.description;
      _enableSecureDeal = editing.isDealProtected;
      _selectedPhotos.addAll(editing.images);
    } else {
      _selectedType = widget.initialType;
      _selectedPhotos.add(_samplePhotoPresets[0]);
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _priceController.dispose();
    _locationController.dispose();
    _descController.dispose();
    super.dispose();
  }

  Future<void> _handlePostListing() async {
    final title = _titleController.text.trim();
    final priceStr = _priceController.text.trim();
    if (title.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter listing title.')),
      );
      return;
    }

    final price = double.tryParse(priceStr) ?? 0;
    final appState = Provider.of<AppState>(context, listen: false);
    final user = appState.currentUser;

    setState(() => _isPublishing = true);

    final editing = widget.editingListing;
    if (editing != null) {
      final ok = await MarketPlaceService.instance.updateListingRemote(
        editing.id,
        token: user?.token,
        title: title,
        price: price,
        category: _selectedCategory,
        condition: _selectedCondition,
        location: _locationController.text.trim().isNotEmpty ? _locationController.text.trim() : 'Dhaka',
        description: _descController.text.trim().isNotEmpty ? _descController.text.trim() : editing.description,
        images: List<String>.from(_selectedPhotos),
      );
      if (!mounted) return;
      setState(() => _isPublishing = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: ok ? const Color(0xFF10B981) : const Color(0xFFEF4444),
          content: Text(ok ? 'Listing "$title" updated!' : 'Could not update listing.'),
        ),
      );
      if (ok) Navigator.pop(context, true);
      return;
    }

    final newListing = MarketListingModel(
      id: 'market-item-${DateTime.now().millisecondsSinceEpoch}',
      title: title,
      price: price,
      category: _selectedCategory,
      type: _selectedType,
      condition: _selectedCondition,
      location: _locationController.text.trim().isNotEmpty ? _locationController.text.trim() : 'Dhaka',
      description: _descController.text.trim().isNotEmpty
          ? _descController.text.trim()
          : 'High quality verified item available for $_selectedType.',
      images: _selectedPhotos.isNotEmpty
          ? _selectedPhotos
          : [_samplePhotoPresets[0]],
      sellerId: user?.userId ?? 'me',
      sellerName: (user?.displayName.isNotEmpty == true) ? user!.displayName : 'Marketplace Seller',
      sellerAvatar: user?.avatarUrl ?? '',
      specs: {
        'Condition': _selectedCondition,
        'Type': _selectedType,
        'Category': _selectedCategory,
      },
      isDealProtected: _enableSecureDeal,
      createdAt: DateTime.now(),
    );

    final ok = await MarketPlaceService.instance.createListingRemote(
      newListing,
      token: user?.token,
    );

    if (!mounted) return;
    setState(() => _isPublishing = false);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: ok ? const Color(0xFF10B981) : const Color(0xFFEF4444),
        content: Text(
          ok
              ? 'Listing "$title" posted successfully!'
              : 'Could not publish listing to server. Please verify sign-in and retry.',
        ),
      ),
    );

    if (ok) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final categories = MarketPlaceService.instance.categories;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0.5,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Color(0xFF0F172A), size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          widget.editingListing != null ? 'Edit Listing' : 'New Listing',
          style: const TextStyle(color: Color(0xFF0F172A), fontSize: 18, fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 1. Toggle Buy / Sell
            Container(
              decoration: BoxDecoration(
                color: const Color(0xFFE2E8F0),
                borderRadius: BorderRadius.circular(12),
              ),
              padding: const EdgeInsets.all(3),
              child: Row(
                children: [
                  Expanded(
                    child: InkWell(
                      onTap: () => setState(() => _selectedType = 'Buy'),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        decoration: BoxDecoration(
                          color: _selectedType == 'Buy' ? const Color(0xFF2563EB) : Colors.transparent,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Center(
                          child: Text(
                            'Buy',
                            style: TextStyle(
                              color: _selectedType == 'Buy' ? Colors.white : const Color(0xFF64748B),
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: InkWell(
                      onTap: () => setState(() => _selectedType = 'Sell'),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        decoration: BoxDecoration(
                          color: _selectedType == 'Sell' ? const Color(0xFF2563EB) : Colors.transparent,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Center(
                          child: Text(
                            'Sell',
                            style: TextStyle(
                              color: _selectedType == 'Sell' ? Colors.white : const Color(0xFF64748B),
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // 2. Category Dropdown
            const Text('Category', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF334155))),
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFCBD5E1)),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: categories.any((c) => c.name.replaceAll('\n', ' ') == _selectedCategory)
                      ? _selectedCategory
                      : categories.first.name.replaceAll('\n', ' '),
                  isExpanded: true,
                  items: categories.map((cat) {
                    final cleanName = cat.name.replaceAll('\n', ' ');
                    return DropdownMenuItem(value: cleanName, child: Text(cleanName));
                  }).toList(),
                  onChanged: (val) {
                    if (val != null) setState(() => _selectedCategory = val);
                  },
                ),
              ),
            ),
            const SizedBox(height: 16),

            // 3. Title / "What are you looking for?"
            Text(
              _selectedType == 'Buy' ? 'What are you looking for?' : 'Product Title',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF334155)),
            ),
            const SizedBox(height: 6),
            TextField(
              controller: _titleController,
              decoration: InputDecoration(
                hintText: _selectedType == 'Buy' ? 'e.g. iPhone 13, sofa, laptop...' : 'e.g. iPhone 13 Pro Max 256GB',
                hintStyle: const TextStyle(color: Color(0xFF94A3B8), fontSize: 13),
                filled: true,
                fillColor: Colors.white,
                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFCBD5E1))),
                enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFCBD5E1))),
              ),
            ),
            const SizedBox(height: 16),

            // 4. Price (৳)
            const Text('Price (৳)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF334155))),
            const SizedBox(height: 6),
            TextField(
              controller: _priceController,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                hintText: '0',
                hintStyle: const TextStyle(color: Color(0xFF94A3B8), fontSize: 13),
                prefixText: '৳ ',
                prefixStyle: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
                filled: true,
                fillColor: Colors.white,
                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFCBD5E1))),
                enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFCBD5E1))),
              ),
            ),
            const SizedBox(height: 16),

            // 5. Location
            const Text('Location', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF334155))),
            const SizedBox(height: 6),
            TextField(
              controller: _locationController,
              decoration: InputDecoration(
                hintText: 'e.g. Dhaka',
                hintStyle: const TextStyle(color: Color(0xFF94A3B8), fontSize: 13),
                prefixIcon: const Icon(Icons.location_on_outlined, color: Color(0xFF64748B), size: 20),
                filled: true,
                fillColor: Colors.white,
                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFCBD5E1))),
                enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFCBD5E1))),
              ),
            ),
            const SizedBox(height: 16),

            // 6. Description
            const Text('Description', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF334155))),
            const SizedBox(height: 6),
            TextField(
              controller: _descController,
              maxLines: 3,
              decoration: InputDecoration(
                hintText: 'Add details about your item (condition, features, reason for selling)...',
                hintStyle: const TextStyle(color: Color(0xFF94A3B8), fontSize: 13),
                filled: true,
                fillColor: Colors.white,
                contentPadding: const EdgeInsets.all(12),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFCBD5E1))),
                enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFCBD5E1))),
              ),
            ),
            const SizedBox(height: 16),

            // 7. Photos Box (0/10)
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Photos', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF334155))),
                Text('${_selectedPhotos.length}/10', style: const TextStyle(color: Color(0xFF64748B), fontSize: 12)),
              ],
            ),
            const SizedBox(height: 6),
            SizedBox(
              height: 90,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  // Add Photo Button
                  InkWell(
                    onTap: () async {
                      final token = Provider.of<AppState>(context, listen: false).currentUser?.token ?? '';
                      final picked = await PlatformAudioBridge.pickAndUploadMediaFile(
                        uploadUrl: AppConfig.api('/api/media/upload').toString(),
                        token: token,
                        accept: 'image/*',
                      );
                      if (!mounted) return;
                      if (picked != null && picked.dataUrl.isNotEmpty) {
                        setState(() {
                          if (_selectedPhotos.length < 10) {
                            _selectedPhotos.add(picked.dataUrl);
                          }
                        });
                      } else if (_selectedPhotos.length < _samplePhotoPresets.length) {
                        setState(() {
                          _selectedPhotos.add(_samplePhotoPresets[_selectedPhotos.length]);
                        });
                      }
                    },
                    child: Container(
                      width: 90,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFCBD5E1), style: BorderStyle.solid),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: const [
                          Icon(Icons.camera_alt_outlined, color: Color(0xFF2563EB), size: 26),
                          SizedBox(height: 4),
                          Text('Add photos', style: TextStyle(color: Color(0xFF2563EB), fontSize: 11, fontWeight: FontWeight.bold)),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  // Selected Photos preview
                  ..._selectedPhotos.map((url) {
                    return Container(
                      width: 90,
                      margin: const EdgeInsets.only(right: 8),
                      child: Stack(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: Image.network(url, width: 90, height: 90, fit: BoxFit.cover),
                          ),
                          Positioned(
                            top: 4,
                            right: 4,
                            child: GestureDetector(
                              onTap: () => setState(() => _selectedPhotos.remove(url)),
                              child: Container(
                                padding: const EdgeInsets.all(3),
                                decoration: const BoxDecoration(color: Colors.black54, shape: BoxShape.circle),
                                child: const Icon(Icons.close, color: Colors.white, size: 14),
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // 8. Condition Dropdown
            const Text('Condition', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF334155))),
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFCBD5E1)),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: _selectedCondition,
                  isExpanded: true,
                  items: ['New', 'Used'].map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
                  onChanged: (val) {
                    if (val != null) setState(() => _selectedCondition = val);
                  },
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Secure Deal Escrow Switch
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF0FDF4),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFF10B981).withValues(alpha: 0.3)),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: const BoxDecoration(
                      color: Color(0xFF10B981),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.shield_rounded, color: Colors.white, size: 18),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: const [
                        Text(
                          'Secure Deal Escrow Protection',
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF065F46)),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Buyer verifies item in-person before releasing escrow funds. Boosts buyer trust 10x.',
                          style: TextStyle(fontSize: 10.5, color: Color(0xFF047857)),
                        ),
                      ],
                    ),
                  ),
                  Switch.adaptive(
                    value: _enableSecureDeal,
                    activeColor: const Color(0xFF10B981),
                    onChanged: (val) => setState(() => _enableSecureDeal = val),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // 9. Post Listing Button
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: _isPublishing ? null : _handlePostListing,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF2563EB),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: _isPublishing
                    ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                    : const Text('Post Listing', style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold)),
              ),
            ),
            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }
}
