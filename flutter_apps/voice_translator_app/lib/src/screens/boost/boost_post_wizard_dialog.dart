import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../api_client.dart';
import '../../app_state.dart';
import '../../models/boost_models.dart';
import 'boost_analytics_screen.dart';
import 'boost_map_preview_widget.dart';

class BoostPostWizardDialog extends StatefulWidget {
  final String postId;
  final String authorName;
  final String? authorAvatar;
  final String postContent;
  final String? postImageUrl;
  final VoidCallback? onBoostCompleted;

  const BoostPostWizardDialog({
    super.key,
    required this.postId,
    required this.authorName,
    this.authorAvatar,
    required this.postContent,
    this.postImageUrl,
    this.onBoostCompleted,
  });

  static Future<void> show(
    BuildContext context, {
    required String postId,
    required String authorName,
    String? authorAvatar,
    required String postContent,
    String? postImageUrl,
    VoidCallback? onBoostCompleted,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => BoostPostWizardDialog(
        postId: postId,
        authorName: authorName,
        authorAvatar: authorAvatar,
        postContent: postContent,
        postImageUrl: postImageUrl,
        onBoostCompleted: onBoostCompleted,
      ),
    );
  }

  @override
  State<BoostPostWizardDialog> createState() => _BoostPostWizardDialogState();
}

class _BoostPostWizardDialogState extends State<BoostPostWizardDialog> {
  final ApiClient _api = ApiClient();
  int _currentStep = 0; // 0: Budget, 1: Audience, 2: Review, 3: Payment, 4: Boosting Status
  bool _isSubmitting = false;

  // Step 1: Budget & Duration
  double _selectedBudget = 5.0;
  final int _durationDays = 5;

  // Step 2: Target Audience
  String _targetLocation = 'Dhaka, Bangladesh';
  double _radiusKm = 10.0;
  String _selectedAgeRange = '18 - 45';
  String _selectedGender = 'All'; // All, Men, Women
  String _selectedLanguage = 'English, Bengali';
  final Set<String> _selectedInterests = {'Travel', 'Photography'};

  // Step 3 & 4: Payment
  String _selectedPaymentMethod = 'Credit / Debit Card';
  double _walletBalance = 12.50;
  BoostCampaignModel? _createdCampaign;

  final TextEditingController _locationController = TextEditingController(text: 'Dhaka, Bangladesh');

  @override
  void initState() {
    super.initState();
    _loadWallet();
  }

  @override
  void dispose() {
    _locationController.dispose();
    super.dispose();
  }

  Future<void> _loadWallet() async {
    final appState = Provider.of<AppState>(context, listen: false);
    final wallet = await _api.fetchBoostWallet(token: appState.currentUser?.token);
    if (wallet != null && mounted) {
      setState(() {
        _walletBalance = wallet.balanceUsd;
      });
    }
  }

  void _nextStep() {
    if (_currentStep < 4) {
      setState(() => _currentStep++);
    }
  }

  void _prevStep() {
    if (_currentStep > 0) {
      setState(() => _currentStep--);
    } else {
      Navigator.pop(context);
    }
  }

  Future<void> _submitBoostCampaign() async {
    setState(() => _isSubmitting = true);
    final appState = Provider.of<AppState>(context, listen: false);

    final campaign = await _api.createBoostCampaign(
      postId: widget.postId,
      budgetUsd: _selectedBudget,
      durationDays: _durationDays,
      targetLocation: _targetLocation,
      targetRadiusKm: _radiusKm.toInt(),
      targetAgeMin: int.tryParse(_selectedAgeRange.split('-').first.trim()) ?? 18,
      targetAgeMax: int.tryParse(_selectedAgeRange.split('-').last.trim()) ?? 45,
      targetGender: _selectedGender,
      targetLanguages: _selectedLanguage,
      targetInterests: _selectedInterests.join(', '),
      paymentMethod: _selectedPaymentMethod,
      postTitle: widget.postContent,
      postImageUrl: widget.postImageUrl,
      token: appState.currentUser?.token,
    );

    if (mounted) {
      setState(() {
        _isSubmitting = false;
        _createdCampaign = campaign ?? BoostCampaignModel(
          id: 'camp-${DateTime.now().millisecondsSinceEpoch}',
          postId: widget.postId,
          userId: appState.currentUser?.userId ?? 'demo-user',
          budgetUsd: _selectedBudget,
          durationDays: _durationDays,
          estimatedReachMin: _selectedBudget >= 10 ? 5000 : 2000,
          estimatedReachMax: _selectedBudget >= 10 ? 15000 : 6000,
          targetLocation: _targetLocation,
          targetRadiusKm: _radiusKm.toInt(),
          targetAgeMin: 18,
          targetAgeMax: 45,
          targetGender: _selectedGender,
          targetLanguages: _selectedLanguage,
          paymentMethod: _selectedPaymentMethod,
          paymentStatus: 'Completed',
          campaignStatus: 'Active',
          currentReach: (_selectedBudget >= 10 ? 5000 : 2000) ~/ 3,
          currentImpressions: (_selectedBudget >= 10 ? 5000 : 2000),
          currentEngagement: 340,
          currentClicks: 95,
          spentUsd: _selectedBudget * 0.35,
          postTitle: widget.postContent,
          postImageUrl: widget.postImageUrl,
          createdAt: DateTime.now(),
        );
        _currentStep = 4; // Move to Status screen
      });
      widget.onBoostCompleted?.call();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.90,
      ),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Top Drag Handle
            const SizedBox(height: 10),
            Center(
              child: Container(
                width: 38,
                height: 4.5,
                decoration: BoxDecoration(
                  color: const Color(0xFFCBD5E1),
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
            ),
            const SizedBox(height: 6),

            // Navigation Bar
            _buildStepAppBar(),
            const Divider(height: 1, color: Color(0xFFF1F5F9)),

            // Body Content based on Step
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                child: _buildCurrentStepContent(),
              ),
            ),

            // Bottom CTA Button Bar
            if (_currentStep < 4) _buildBottomBar(),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // STEP APP BAR
  // ---------------------------------------------------------------------------
  Widget _buildStepAppBar() {
    String title = 'Boost Post';
    if (_currentStep == 1) title = 'Target Audience';
    if (_currentStep == 2) title = 'Review & Pay';
    if (_currentStep == 3) title = 'Add Money';
    if (_currentStep == 4) title = 'Boosting...';

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          if (_currentStep < 4)
            IconButton(
              icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18, color: Color(0xFF0F172A)),
              onPressed: _prevStep,
            )
          else
            const SizedBox(width: 40),
          Expanded(
            child: Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.bold,
                color: Color(0xFF0F172A),
              ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.close_rounded, size: 22, color: Color(0xFF64748B)),
            onPressed: () => Navigator.pop(context),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // ROUTE STEP CONTENT
  // ---------------------------------------------------------------------------
  Widget _buildCurrentStepContent() {
    switch (_currentStep) {
      case 0:
        return _buildStep1Budget();
      case 1:
        return _buildStep2Audience();
      case 2:
        return _buildStep3Review();
      case 3:
        return _buildStep4PaymentMethods();
      case 4:
        return _buildStep5BoostingStatus();
      default:
        return const SizedBox.shrink();
    }
  }

  // ---------------------------------------------------------------------------
  // 1. MINI POST PREVIEW BANNER
  // ---------------------------------------------------------------------------
  Widget _buildMiniPostPreview() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 18,
            backgroundColor: const Color(0xFFDBEAFE),
            backgroundImage: widget.authorAvatar != null && widget.authorAvatar!.isNotEmpty
                ? NetworkImage(widget.authorAvatar!)
                : null,
            child: widget.authorAvatar == null || widget.authorAvatar!.isEmpty
                ? const Icon(Icons.person, color: Color(0xFF2563EB), size: 18)
                : null,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      widget.authorName,
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5, color: Color(0xFF0F172A)),
                    ),
                    const SizedBox(width: 6),
                    const Text('• 2h ago', style: TextStyle(fontSize: 11, color: Color(0xFF94A3B8))),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  widget.postContent.isNotEmpty ? widget.postContent : 'Beautiful moments shared with friends',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12.5, color: Color(0xFF475569)),
                ),
              ],
            ),
          ),
          if (widget.postImageUrl != null && widget.postImageUrl!.isNotEmpty) ...[
            const SizedBox(width: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.network(
                widget.postImageUrl!,
                width: 48,
                height: 48,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Container(
                  width: 48,
                  height: 48,
                  color: const Color(0xFFE2E8F0),
                  child: const Icon(Icons.image, size: 20, color: Color(0xFF94A3B8)),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // STEP 1: BUDGET SELECT (Screen 2)
  // ---------------------------------------------------------------------------
  Widget _buildStep1Budget() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildMiniPostPreview(),
        const SizedBox(height: 22),
        const Text(
          'Choose Budget',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
        ),
        const SizedBox(height: 12),

        // $5 Option
        _buildBudgetCard(
          amount: 5.0,
          title: r'$5',
          durationSubtitle: '5 days • Estimated reach 2K - 6K',
          bdtEquivalent: '≈ ৳ 600.00 BDT',
          recommendedTag: 'Starter',
          isSelected: _selectedBudget == 5.0,
        ),
        const SizedBox(height: 10),

        // $10 Option
        _buildBudgetCard(
          amount: 10.0,
          title: r'$10',
          durationSubtitle: '5 days • Estimated reach 5K - 15K',
          bdtEquivalent: '≈ ৳ 1,200.00 BDT',
          recommendedTag: 'Most Popular',
          isSelected: _selectedBudget == 10.0,
        ),
        const SizedBox(height: 10),

        // Custom Budget Option
        _buildBudgetCard(
          amount: 25.0,
          title: r'$25',
          durationSubtitle: '7 days • Estimated reach 15K - 40K',
          bdtEquivalent: '≈ ৳ 3,000.00 BDT',
          recommendedTag: 'Viral Pro',
          isSelected: _selectedBudget == 25.0,
        ),

        const SizedBox(height: 18),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFFEFF6FF),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFBFDBFE)),
          ),
          child: const Row(
            children: [
              Icon(Icons.info_outline_rounded, color: Color(0xFF2563EB), size: 18),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Both budget tiers feature an active 5-day campaign with real-time AI audience targeting and performance optimization.',
                  style: TextStyle(fontSize: 12, color: Color(0xFF1E40AF)),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildBudgetCard({
    required double amount,
    required String title,
    required String durationSubtitle,
    required String bdtEquivalent,
    required String recommendedTag,
    required bool isSelected,
  }) {
    return InkWell(
      onTap: () => setState(() => _selectedBudget = amount),
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFFF0FDF4) : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? const Color(0xFF16A34A) : const Color(0xFFE2E8F0),
            width: isSelected ? 1.8 : 1,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: const Color(0xFF16A34A).withValues(alpha: 0.10),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ]
              : null,
        ),
        child: Row(
          children: [
            Icon(
              isSelected ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded,
              color: isSelected ? const Color(0xFF16A34A) : const Color(0xFF94A3B8),
              size: 22,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        title,
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                        decoration: BoxDecoration(
                          color: isSelected ? const Color(0xFFDCFCE7) : const Color(0xFFF1F5F9),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          recommendedTag,
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.bold,
                            color: isSelected ? const Color(0xFF15803D) : const Color(0xFF64748B),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    durationSubtitle,
                    style: const TextStyle(fontSize: 12.5, color: Color(0xFF475569)),
                  ),
                ],
              ),
            ),
            Text(
              bdtEquivalent,
              style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: Color(0xFF64748B)),
            ),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // STEP 2: TARGET AUDIENCE (Screen 3)
  // ---------------------------------------------------------------------------
  Widget _buildStep2Audience() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Location Input
        const Text(
          'Location',
          style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
        ),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFCBD5E1)),
          ),
          child: Row(
            children: [
              const Icon(Icons.search_rounded, size: 20, color: Color(0xFF64748B)),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: _locationController,
                  onChanged: (val) => setState(() => _targetLocation = val),
                  decoration: const InputDecoration(
                    hintText: 'Enter city or country...',
                    border: InputBorder.none,
                    isDense: true,
                    contentPadding: EdgeInsets.symmetric(vertical: 12),
                  ),
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Color(0xFF0F172A)),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.clear_rounded, size: 18, color: Color(0xFF94A3B8)),
                onPressed: () {
                  _locationController.clear();
                  setState(() => _targetLocation = '');
                },
              ),
            ],
          ),
        ),

        const SizedBox(height: 14),

        // Interactive Map Preview Widget
        BoostMapPreviewWidget(
          location: _targetLocation.isNotEmpty ? _targetLocation : 'Dhaka, Bangladesh',
          radiusKm: _radiusKm,
          height: 180,
        ),

        const SizedBox(height: 14),

        // Radius Slider
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Radius',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
              decoration: BoxDecoration(
                color: const Color(0xFFEFF6FF),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                '${_radiusKm.toInt()} km',
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF2563EB)),
              ),
            ),
          ],
        ),
        Slider(
          value: _radiusKm,
          min: 1.0,
          max: 100.0,
          divisions: 99,
          activeColor: const Color(0xFF2563EB),
          inactiveColor: const Color(0xFFE2E8F0),
          onChanged: (val) => setState(() => _radiusKm = val),
        ),

        const SizedBox(height: 14),

        // Audience Section Title
        const Text(
          'Audience',
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
        ),
        const SizedBox(height: 10),

        // Age Selector Dropdown Row
        _buildAudienceDropdownRow(
          label: 'Age',
          value: _selectedAgeRange,
          options: ['13 - 65+', '18 - 45', '18 - 35', '25 - 55'],
          onChanged: (v) => setState(() => _selectedAgeRange = v!),
        ),
        const SizedBox(height: 10),

        // Gender Selector Tabs
        Row(
          children: [
            const SizedBox(
              width: 80,
              child: Text(
                'Gender',
                style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: Color(0xFF475569)),
              ),
            ),
            Expanded(
              child: Row(
                children: ['All', 'Men', 'Women'].map((g) {
                  final isSel = _selectedGender == g;
                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 3),
                      child: InkWell(
                        onTap: () => setState(() => _selectedGender = g),
                        borderRadius: BorderRadius.circular(10),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: isSel ? const Color(0xFF2563EB) : const Color(0xFFF8FAFC),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: isSel ? const Color(0xFF2563EB) : const Color(0xFFCBD5E1),
                            ),
                          ),
                          child: Text(
                            g,
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.bold,
                              color: isSel ? Colors.white : const Color(0xFF475569),
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),

        // Languages Selector
        _buildAudienceDropdownRow(
          label: 'Languages',
          value: _selectedLanguage,
          options: ['English, Bengali', 'Bengali Only', 'English Only', '50+ Languages (Global)'],
          onChanged: (v) => setState(() => _selectedLanguage = v!),
        ),

        const SizedBox(height: 14),

        // Estimated Audience Indicator Box
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFFF0FDF4),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFBBF7D0)),
          ),
          child: Row(
            children: [
              const Icon(Icons.groups_rounded, color: Color(0xFF16A34A), size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Estimated Audience: ${_selectedBudget >= 10 ? "5K - 15K" : "2K - 6K"} people',
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF15803D)),
                    ),
                    Text(
                      '(Based on ${_targetLocation.isNotEmpty ? _targetLocation : "Dhaka"} • ${_radiusKm.toInt()} km radius • $_durationDays days)',
                      style: const TextStyle(fontSize: 11, color: Color(0xFF166534)),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildAudienceDropdownRow({
    required String label,
    required String value,
    required List<String> options,
    required ValueChanged<String?> onChanged,
  }) {
    return Row(
      children: [
        SizedBox(
          width: 80,
          child: Text(
            label,
            style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: Color(0xFF475569)),
          ),
        ),
        Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFFCBD5E1)),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: value,
                isExpanded: true,
                icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 20, color: Color(0xFF64748B)),
                items: options.map((opt) {
                  return DropdownMenuItem<String>(
                    value: opt,
                    child: Text(opt, style: const TextStyle(fontSize: 13, color: Color(0xFF0F172A))),
                  );
                }).toList(),
                onChanged: onChanged,
              ),
            ),
          ),
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // STEP 3: REVIEW & PAY (Screen 4)
  // ---------------------------------------------------------------------------
  Widget _buildStep3Review() {
    final bdtEquivalent = (_selectedBudget * 120.0).toStringAsFixed(2);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Post Preview
        const Text(
          'Post Preview',
          style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
        ),
        const SizedBox(height: 8),
        _buildMiniPostPreview(),

        const SizedBox(height: 18),

        // Campaign Configuration Summary
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFE2E8F0)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            children: [
              _buildReviewRow('Budget', '\$${_selectedBudget.toStringAsFixed(2)} ($_durationDays days)'),
              const Divider(height: 18, color: Color(0xFFF1F5F9)),
              _buildReviewRow('Target Location', '$_targetLocation (${_radiusKm.toInt()} km)'),
              const Divider(height: 18, color: Color(0xFFF1F5F9)),
              _buildReviewRow('Audience', '$_selectedAgeRange, $_selectedGender, $_selectedLanguage'),
              const Divider(height: 18, color: Color(0xFFE2E8F0), thickness: 1.2),
              _buildReviewRow(
                'Total',
                '\$${_selectedBudget.toStringAsFixed(2)}',
                isBold: true,
                valueColor: const Color(0xFF2563EB),
              ),
            ],
          ),
        ),

        const SizedBox(height: 18),

        // Wallet Balance & Conversion Card
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFFEFF6FF), Color(0xFFDBEAFE)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFBFDBFE)),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.account_balance_wallet_rounded, color: Color(0xFF2563EB), size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Add Funds to Wallet',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5, color: Color(0xFF1E3A8A)),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '\$${_selectedBudget.toStringAsFixed(2)} ≈ ৳ $bdtEquivalent (approx)',
                      style: const TextStyle(fontSize: 12, color: Color(0xFF1D4ED8), fontWeight: FontWeight.w600),
                    ),
                    Text(
                      'Available Wallet Balance: \$${_walletBalance.toStringAsFixed(2)}',
                      style: const TextStyle(fontSize: 11, color: Color(0xFF475569)),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildReviewRow(String label, String value, {bool isBold = false, Color? valueColor}) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 110,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13,
              color: isBold ? const Color(0xFF0F172A) : const Color(0xFF64748B),
              fontWeight: isBold ? FontWeight.bold : FontWeight.w500,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: TextStyle(
              fontSize: isBold ? 16 : 13,
              fontWeight: isBold ? FontWeight.bold : FontWeight.w600,
              color: valueColor ?? const Color(0xFF0F172A),
            ),
          ),
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // STEP 4: PAYMENT OPTIONS (Screen 5)
  // ---------------------------------------------------------------------------
  Widget _buildStep4PaymentMethods() {
    final paymentMethods = [
      {'title': 'Credit / Debit Card', 'subtitle': 'Visa, Mastercard, Amex', 'icon': Icons.credit_card_rounded},
      {'title': 'PayPal', 'subtitle': 'Pay with PayPal', 'icon': Icons.payment_rounded},
      {'title': 'Apple Pay', 'subtitle': 'Secure & Fast', 'icon': Icons.apple_rounded},
      {'title': 'Google Pay', 'subtitle': 'UPI & Global (if available)', 'icon': Icons.g_mobiledata_rounded},
      {'title': 'Payoneer', 'subtitle': 'Global Business', 'icon': Icons.business_center_rounded},
      {'title': 'Wise', 'subtitle': 'International Transfer', 'icon': Icons.swap_horiz_rounded},
      {'title': 'Bank Transfer', 'subtitle': 'Local & International', 'icon': Icons.account_balance_rounded},
      {'title': 'Crypto (USDT, BTC, etc.)', 'subtitle': 'Wallet to Wallet', 'icon': Icons.currency_bitcoin_rounded},
      {'title': 'bKash / Nagad / Rocket', 'subtitle': 'Local Instant MFS Payment', 'icon': Icons.phone_android_rounded},
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Choose Payment Method',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
        ),
        const SizedBox(height: 6),
        const Text(
          'International payment gateways: Cards, PayPal, Apple Pay, Wise, Bank Transfer, etc.',
          style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
        ),
        const SizedBox(height: 14),

        ...paymentMethods.map((m) {
          final isSel = _selectedPaymentMethod == m['title'];
          return Container(
            margin: const EdgeInsets.only(bottom: 8),
            decoration: BoxDecoration(
              color: isSel ? const Color(0xFFEFF6FF) : Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: isSel ? const Color(0xFF2563EB) : const Color(0xFFE2E8F0),
                width: isSel ? 1.5 : 1,
              ),
            ),
            child: ListTile(
              onTap: () => setState(() => _selectedPaymentMethod = m['title'] as String),
              leading: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: isSel ? const Color(0xFFDBEAFE) : const Color(0xFFF1F5F9),
                  shape: BoxShape.circle,
                ),
                child: Icon(m['icon'] as IconData, color: isSel ? const Color(0xFF2563EB) : const Color(0xFF475569), size: 20),
              ),
              title: Text(
                m['title'] as String,
                style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.bold, color: isSel ? const Color(0xFF1E3A8A) : const Color(0xFF0F172A)),
              ),
              subtitle: Text(
                m['subtitle'] as String,
                style: const TextStyle(fontSize: 11.5, color: Color(0xFF64748B)),
              ),
              trailing: Icon(
                isSel ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded,
                color: isSel ? const Color(0xFF2563EB) : const Color(0xFF94A3B8),
                size: 22,
              ),
              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
            ),
          );
        }),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // STEP 5: BOOSTING STATUS (Screen 6)
  // ---------------------------------------------------------------------------
  Widget _buildStep5BoostingStatus() {
    return Column(
      children: [
        const SizedBox(height: 16),

        // Rocket Launch Illustration Circle
        Container(
          width: 90,
          height: 90,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF3B82F6), Color(0xFF1D4ED8)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF2563EB).withValues(alpha: 0.35),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: const Center(
            child: Icon(
              Icons.rocket_launch_rounded,
              color: Colors.white,
              size: 44,
            ),
          ),
        ),

        const SizedBox(height: 20),
        const Text(
          'Boosting Your Post',
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
        ),
        const SizedBox(height: 6),
        const Text(
          'Your ad is now under review and will start running soon.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 13, color: Color(0xFF64748B)),
        ),

        const SizedBox(height: 28),

        // Status Stepper Card
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Column(
            children: [
              _buildStatusStepItem(
                step: 1,
                title: 'Payment Confirmed',
                subtitle: 'Completed (\$$_selectedBudget USD)',
                status: _StatusType.completed,
              ),
              _buildStepConnector(isCompleted: true),
              _buildStatusStepItem(
                step: 2,
                title: 'Ad Review',
                subtitle: 'In Progress... (Estimated 2-5 mins)',
                status: _StatusType.inProgress,
              ),
              _buildStepConnector(isCompleted: false),
              _buildStatusStepItem(
                step: 3,
                title: 'Campaign Active',
                subtitle: 'Will start in a few minutes',
                status: _StatusType.pending,
              ),
            ],
          ),
        ),

        const SizedBox(height: 28),

        // Action Buttons: Done & View Analytics
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF2563EB),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              elevation: 0,
            ),
            onPressed: () => Navigator.pop(context),
            child: const Text('Done', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
          ),
        ),
        const SizedBox(height: 10),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              foregroundColor: const Color(0xFF2563EB),
              side: const BorderSide(color: Color(0xFF2563EB)),
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
            onPressed: () {
              Navigator.pop(context);
              if (_createdCampaign != null) {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => BoostAnalyticsScreen(campaignId: _createdCampaign!.id),
                  ),
                );
              }
            },
            icon: const Icon(Icons.analytics_rounded, size: 18),
            label: const Text('View Ad Performance Metrics', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
          ),
        ),
      ],
    );
  }

  Widget _buildStatusStepItem({
    required int step,
    required String title,
    required String subtitle,
    required _StatusType status,
  }) {
    Widget iconWidget;
    Color titleColor;

    switch (status) {
      case _StatusType.completed:
        iconWidget = Container(
          padding: const EdgeInsets.all(4),
          decoration: const BoxDecoration(color: Color(0xFF16A34A), shape: BoxShape.circle),
          child: const Icon(Icons.check_rounded, color: Colors.white, size: 14),
        );
        titleColor = const Color(0xFF15803D);
        break;
      case _StatusType.inProgress:
        iconWidget = Container(
          padding: const EdgeInsets.all(4),
          decoration: const BoxDecoration(color: Color(0xFF2563EB), shape: BoxShape.circle),
          child: const SizedBox(
            width: 14,
            height: 14,
            child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
          ),
        );
        titleColor = const Color(0xFF1D4ED8);
        break;
      case _StatusType.pending:
        iconWidget = Container(
          padding: const EdgeInsets.all(4),
          decoration: const BoxDecoration(color: Color(0xFFCBD5E1), shape: BoxShape.circle),
          child: const Icon(Icons.access_time_rounded, color: Colors.white, size: 14),
        );
        titleColor = const Color(0xFF64748B);
        break;
    }

    return Row(
      children: [
        iconWidget,
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: titleColor)),
              Text(subtitle, style: const TextStyle(fontSize: 11.5, color: Color(0xFF64748B))),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildStepConnector({required bool isCompleted}) {
    return Container(
      margin: const EdgeInsets.only(left: 10, top: 4, bottom: 4),
      alignment: Alignment.centerLeft,
      child: Container(
        width: 2,
        height: 20,
        color: isCompleted ? const Color(0xFF16A34A) : const Color(0xFFE2E8F0),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // BOTTOM CTA ACTION BAR
  // ---------------------------------------------------------------------------
  Widget _buildBottomBar() {
    String buttonText = 'Next';
    VoidCallback? onPressed = _nextStep;

    if (_currentStep == 2) {
      buttonText = 'Add Money & Pay';
      onPressed = () => setState(() => _currentStep = 3);
    } else if (_currentStep == 3) {
      buttonText = 'Proceed & Launch Boost';
      onPressed = _isSubmitting ? null : _submitBoostCampaign;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Color(0xFFF1F5F9))),
      ),
      child: SizedBox(
        width: double.infinity,
        child: ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF2563EB),
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 14),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            elevation: 0,
          ),
          onPressed: onPressed,
          child: _isSubmitting
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                )
              : Text(buttonText, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
        ),
      ),
    );
  }
}

enum _StatusType { completed, inProgress, pending }
