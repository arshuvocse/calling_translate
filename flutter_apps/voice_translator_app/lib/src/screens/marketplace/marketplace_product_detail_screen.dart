import 'package:flutter/material.dart';
import '../../models.dart';
import '../../models/deal_models.dart';
import '../../services/deal_manager_service.dart';
import '../chat_screen.dart';
import '../deals/secure_deal_shell_screen.dart';
import '../user_profile_screen.dart';
import 'marketplace_models.dart';
import 'marketplace_service.dart';

class MarketPlaceProductDetailScreen extends StatefulWidget {
  final MarketListingModel product;

  const MarketPlaceProductDetailScreen({super.key, required this.product});

  @override
  State<MarketPlaceProductDetailScreen> createState() => _MarketPlaceProductDetailScreenState();
}

class _MarketPlaceProductDetailScreenState extends State<MarketPlaceProductDetailScreen> {
  int _activeImageIndex = 0;
  late MarketListingModel _product;

  @override
  void initState() {
    super.initState();
    _product = widget.product;
  }

  @override
  Widget build(BuildContext context) {
    final images = _product.images.isNotEmpty
        ? _product.images
        : ['https://images.unsplash.com/photo-1511707171634-5f897ff02aa9?auto=format&fit=crop&w=800&q=80'];

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0.5,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Color(0xFF0F172A), size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          IconButton(
            icon: Icon(
              _product.isFavorite ? Icons.favorite_rounded : Icons.favorite_border_rounded,
              color: _product.isFavorite ? const Color(0xFFEF4444) : const Color(0xFF0F172A),
            ),
            onPressed: () {
              setState(() {
                _product.isFavorite = !_product.isFavorite;
              });
              MarketPlaceService.instance.toggleFavorite(_product.id);
            },
          ),
          IconButton(
            icon: const Icon(Icons.share_outlined, color: Color(0xFF0F172A)),
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Product link copied to clipboard!')),
              );
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 1. Image Slider Carousel with pagination dots
            Stack(
              children: [
                SizedBox(
                  height: 280,
                  child: PageView.builder(
                    itemCount: images.length,
                    onPageChanged: (index) => setState(() => _activeImageIndex = index),
                    itemBuilder: (context, index) {
                      return Image.network(
                        images[index],
                        fit: BoxFit.cover,
                        width: double.infinity,
                        errorBuilder: (_, __, ___) => Container(
                          color: const Color(0xFFE2E8F0),
                          child: const Center(child: Icon(Icons.image, size: 50, color: Colors.grey)),
                        ),
                      );
                    },
                  ),
                ),
                // Pagination Dots
                if (images.length > 1)
                  Positioned(
                    bottom: 12,
                    left: 0,
                    right: 0,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(images.length, (idx) {
                        final isSel = _activeImageIndex == idx;
                        return Container(
                          margin: const EdgeInsets.symmetric(horizontal: 3),
                          width: isSel ? 16 : 6,
                          height: 6,
                          decoration: BoxDecoration(
                            color: isSel ? const Color(0xFF2563EB) : Colors.white70,
                            borderRadius: BorderRadius.circular(3),
                          ),
                        );
                      }),
                    ),
                  ),
              ],
            ),

            // 2. Product Details Container
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Title
                  Text(
                    _product.title,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                  const SizedBox(height: 8),

                  // Price & Condition Tag
                  Row(
                    children: [
                      Text(
                        _product.formattedPrice,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                          color: Color(0xFF2563EB),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: _product.condition == 'New'
                              ? const Color(0xFF10B981).withValues(alpha: 0.15)
                              : const Color(0xFFF59E0B).withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          _product.condition,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: _product.condition == 'New' ? const Color(0xFF059669) : const Color(0xFFD97706),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),

                  // Location
                  Row(
                    children: [
                      const Icon(Icons.location_on_outlined, color: Color(0xFF64748B), size: 16),
                      const SizedBox(width: 4),
                      Text(
                        _product.location,
                        style: const TextStyle(color: Color(0xFF64748B), fontSize: 13),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Specs Grid Cards (Matching Screen 7 in mockup)
                  if (_product.specs.isNotEmpty) ...[
                    Row(
                      children: _product.specs.entries.take(3).map((e) {
                        return Expanded(
                          child: Container(
                            margin: const EdgeInsets.only(right: 8),
                            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: const Color(0xFFE2E8F0)),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  e.key,
                                  style: const TextStyle(fontSize: 11, color: Color(0xFF64748B)),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  e.value,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
                                ),
                              ],
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 16),
                  ],

                  // Description
                  const Text(
                    'Description',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _product.description,
                    style: const TextStyle(fontSize: 13.5, color: Color(0xFF475569), height: 1.45),
                  ),
                  const SizedBox(height: 20),

                  // Seller Info Card
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 22,
                          backgroundImage: NetworkImage(_product.sellerAvatar),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _product.sellerName,
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFF0F172A)),
                              ),
                              const SizedBox(height: 2),
                              const Text(
                                'Verified Seller • Active 1h ago',
                                style: TextStyle(color: Color(0xFF10B981), fontSize: 11, fontWeight: FontWeight.w600),
                              ),
                            ],
                          ),
                        ),
                        OutlinedButton(
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(builder: (_) => UserProfileScreen(userId: _product.sellerId)),
                            );
                          },
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(color: Color(0xFF2563EB)),
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                          ),
                          child: const Text('Profile', style: TextStyle(color: Color(0xFF2563EB), fontSize: 12)),
                        ),
                      ],
                    ),
                  ),
                  // 🛡️ Secure Deal Fraud Protection Guarantee Card
                  Container(
                    margin: const EdgeInsets.only(top: 16),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFFECFDF5), Color(0xFFF0FDF4)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFF10B981).withValues(alpha: 0.3)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(6),
                              decoration: const BoxDecoration(
                                color: Color(0xFF10B981),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(Icons.verified_user_rounded, color: Colors.white, size: 16),
                            ),
                            const SizedBox(width: 8),
                            const Expanded(
                              child: Text(
                                'প্রতারণামুক্ত নিরাপদ ডিল (Secure Deal Escrow)',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                  color: Color(0xFF065F46),
                                ),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: const Color(0xFF10B981),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Text(
                                '100% সুরক্ষিত',
                                style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'মাঠ পর্যায়ে সরাসরি পণ্য বুঝে পেয়ে পরীক্ষা করার পর আপনার টাকা বিক্রেতার কাছে রিলিজ হবে। পণ্য না পেলে বা কোনো গরমিল থাকলে সাথে সাথে ১০০% রিফান্ড পাবেন।',
                          style: TextStyle(color: Color(0xFF047857), fontSize: 11.5, height: 1.4),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            const Icon(Icons.check_circle, color: Color(0xFF059669), size: 14),
                            const SizedBox(width: 4),
                            const Text('মাঠ পর্যায়ে যাচাই', style: TextStyle(color: Color(0xFF065F46), fontSize: 11, fontWeight: FontWeight.w600)),
                            const SizedBox(width: 12),
                            const Icon(Icons.check_circle, color: Color(0xFF059669), size: 14),
                            const SizedBox(width: 4),
                            const Text('সেফ এসক্রো ডিপোজিট', style: TextStyle(color: Color(0xFF065F46), fontSize: 11, fontWeight: FontWeight.w600)),
                            const Spacer(),
                            GestureDetector(
                              onTap: () => Navigator.of(context).push(
                                MaterialPageRoute(builder: (_) => const SecureDealShellScreen()),
                              ),
                              child: const Text(
                                'পলিসি জানুন >',
                                style: TextStyle(color: Color(0xFF059669), fontSize: 11, fontWeight: FontWeight.bold, decoration: TextDecoration.underline),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 88), // Padding for sticky bottom button
                ],
              ),
            ),
          ],
        ),
      ),
      bottomSheet: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 12, offset: const Offset(0, -3)),
          ],
        ),
        child: SafeArea(
          child: Row(
            children: [
              // 1. Chat Seller Button
              Expanded(
                flex: 1,
                child: SizedBox(
                  height: 48,
                  child: OutlinedButton.icon(
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => ChatScreen(
                            remoteUser: AppUser(
                              id: _product.sellerId,
                              displayName: _product.sellerName,
                              email: '${_product.sellerId}@marketplace.local',
                              preferredSourceLanguage: 'bn',
                              preferredTargetLanguage: 'en',
                              avatarUrl: _product.sellerAvatar,
                            ),
                          ),
                        ),
                      );
                    },
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: Color(0xFF2563EB), width: 1.5),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                    ),
                    icon: const Icon(Icons.chat_bubble_outline_rounded, color: Color(0xFF2563EB), size: 18),
                    label: const Text(
                      'Chat',
                      style: TextStyle(color: Color(0xFF2563EB), fontSize: 13.5, fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),

              // 2. Make Secure Deal (Escrow) Button
              Expanded(
                flex: 2,
                child: SizedBox(
                  height: 48,
                  child: ElevatedButton(
                    onPressed: () => _showInitiateSecureDealModal(context),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF059669),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      elevation: 2,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.shield_rounded, color: Colors.white, size: 20),
                        const SizedBox(width: 6),
                        Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'নিরাপদ ডিল করুন',
                              style: TextStyle(color: Colors.white, fontSize: 12.5, fontWeight: FontWeight.bold),
                            ),
                            Text(
                              'প্রতারণামুক্ত এসক্রো (${_product.formattedPrice})',
                              style: const TextStyle(color: Colors.white70, fontSize: 9.5),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showInitiateSecureDealModal(BuildContext context) {
    String selectedHandover = 'মাঠ পর্যায়ে সরাসরি দেখা করে যাচাই (Direct In-Person)';
    String selectedPayment = 'bKash';
    bool isProcessing = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Container(
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 16,
                bottom: MediaQuery.of(context).viewInsets.bottom + 24,
              ),
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(2)),
                      ),
                    ),
                    const SizedBox(height: 14),

                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: const Color(0xFF059669).withValues(alpha: 0.1),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.shield_rounded, color: Color(0xFF059669), size: 24),
                        ),
                        const SizedBox(width: 12),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'নিরাপদ এসক্রো ডিল (Secure Deal)',
                                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Color(0xFF0F172A)),
                              ),
                              Text(
                                'মাঠ পর্যায়ে প্রতারণা এড়াতে সুরক্ষিত এসক্রো সুরক্ষা',
                                style: TextStyle(fontSize: 11, color: Color(0xFF64748B)),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: Row(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: Image.network(_product.images[0], width: 56, height: 56, fit: BoxFit.cover),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(_product.title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF0F172A)), maxLines: 1),
                                const SizedBox(height: 2),
                                Text('বিক্রেতা: ${_product.sellerName}', style: const TextStyle(fontSize: 11, color: Color(0xFF64748B))),
                                const SizedBox(height: 2),
                                Text(_product.formattedPrice, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFF2563EB))),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFECFDF5),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFF10B981).withValues(alpha: 0.3)),
                      ),
                      child: const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('🛡️ মাঠ পর্যায়ে ডিল যেভাবে কাজ করবে:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Color(0xFF065F46))),
                          SizedBox(height: 6),
                          Text('১. আপনার টাকা Moodko Secure Escrow-তে সুরক্ষিত থাকবে।', style: TextStyle(fontSize: 11, color: Color(0xFF047857))),
                          SizedBox(height: 3),
                          Text('২. বিক্রেতা পণ্য সরাসরি মাঠ পর্যায়ে অথবা কুরিয়ারে আপনার কাছে হস্তান্তর করবে।', style: TextStyle(fontSize: 11, color: Color(0xFF047857))),
                          SizedBox(height: 3),
                          Text('৩. পণ্য হাতে পেয়ে যাচাই করার পর কনফার্ম করলে টাকা বিক্রেতার অ্যাকাউন্টে যাবে।', style: TextStyle(fontSize: 11, color: Color(0xFF047857))),
                          SizedBox(height: 3),
                          Text('৪. কোনো সমস্যা হলে ১০০% টাকা সাথে সাথে ফেরত পাবেন।', style: TextStyle(fontSize: 11, color: Color(0xFF047857))),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    const Text('পণ্য গ্রহণের মাধ্যম নির্বাচন করুন:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5, color: Color(0xFF334155))),
                    const SizedBox(height: 8),
                    Container(
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: Column(
                        children: [
                          RadioListTile<String>(
                            dense: true,
                            title: const Text('সরাসরি মাঠ পর্যায়ে দেখা করে যাচাই (Direct In-Person)', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                            subtitle: const Text('হাতে পণ্য পরীক্ষা করে ওটিপি দিয়ে টাকা রিলিজ করুন', style: TextStyle(fontSize: 10.5, color: Color(0xFF64748B))),
                            value: 'মাঠ পর্যায়ে সরাসরি দেখা করে যাচাই (Direct In-Person)',
                            groupValue: selectedHandover,
                            activeColor: const Color(0xFF059669),
                            onChanged: (val) => setModalState(() => selectedHandover = val!),
                          ),
                          const Divider(height: 1),
                          RadioListTile<String>(
                            dense: true,
                            title: const Text('কুরিয়ার এসক্রো হ্যান্ডওভার (Courier Escrow)', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                            subtitle: const Text('কুরিয়ার থেকে ডেলিভারি নিয়ে ২৪ ঘণ্টার মধ্যে ট্রায়াল', style: TextStyle(fontSize: 10.5, color: Color(0xFF64748B))),
                            value: 'কুরিয়ার এসক্রো হ্যান্ডওভার (Courier Escrow)',
                            groupValue: selectedHandover,
                            activeColor: const Color(0xFF059669),
                            onChanged: (val) => setModalState(() => selectedHandover = val!),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    const Text('এসক্রো ডিপোজিটের মাধ্যম:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5, color: Color(0xFF334155))),
                    const SizedBox(height: 8),
                    Row(
                      children: ['bKash', 'Nagad', 'Rocket', 'Wallet'].map((pm) {
                        final isSel = selectedPayment == pm;
                        return Expanded(
                          child: GestureDetector(
                            onTap: () => setModalState(() => selectedPayment = pm),
                            child: Container(
                              margin: const EdgeInsets.symmetric(horizontal: 3),
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              decoration: BoxDecoration(
                                color: isSel ? const Color(0xFF059669).withValues(alpha: 0.1) : const Color(0xFFF8FAFC),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: isSel ? const Color(0xFF059669) : const Color(0xFFE2E8F0),
                                  width: isSel ? 1.5 : 1,
                                ),
                              ),
                              child: Center(
                                child: Text(
                                  pm,
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: isSel ? FontWeight.bold : FontWeight.w500,
                                    color: isSel ? const Color(0xFF059669) : const Color(0xFF475569),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 20),

                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: ElevatedButton(
                        onPressed: isProcessing
                            ? null
                            : () async {
                                setModalState(() => isProcessing = true);
                                final dealService = DealManagerService();
                                final newDeal = dealService.createDeal(
                                  title: 'মার্কেটপ্লেস ডিল: ${_product.title}',
                                  description: '${_product.description}\nহ্যান্ডওভার: $selectedHandover',
                                  category: 'Marketplace',
                                  role: DealRole.buyer,
                                  amount: _product.price,
                                  counterpartyName: _product.sellerName,
                                  daysDuration: 3,
                                );
                                dealService.fundEscrow(newDeal.id, selectedPayment);

                                Navigator.pop(ctx);

                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    backgroundColor: const Color(0xFF059669),
                                    content: const Row(
                                      children: [
                                        Icon(Icons.verified_user_rounded, color: Colors.white, size: 20),
                                        SizedBox(width: 8),
                                        Expanded(
                                          child: Text(
                                            'নিরাপদ ডিল শুরু হয়েছে! 🛡️ টাকা সুরক্ষিত এসক্রোতে লক রয়েছে।',
                                            style: TextStyle(fontWeight: FontWeight.bold),
                                          ),
                                        ),
                                      ],
                                    ),
                                    action: SnackBarAction(
                                      label: 'ডিল দেখুন',
                                      textColor: Colors.white,
                                      onPressed: () {
                                        Navigator.of(context).push(
                                          MaterialPageRoute(builder: (_) => const SecureDealShellScreen(initialTab: 1)),
                                        );
                                      },
                                    ),
                                  ),
                                );
                              },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF059669),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        child: isProcessing
                            ? const CircularProgressIndicator(color: Colors.white)
                            : Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Icon(Icons.lock_outline_rounded, color: Colors.white, size: 18),
                                  const SizedBox(width: 6),
                                  Text(
                                    'নিরাপদ ডিল নিশ্চিত করুন (${_product.formattedPrice})',
                                    style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold),
                                  ),
                                ],
                              ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}

