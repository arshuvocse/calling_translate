import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../api_client.dart';
import '../../app_state.dart';
import '../../models/community_models.dart';
import 'community_home_screen.dart';

class CreateCommunityWizardScreen extends StatefulWidget {
  const CreateCommunityWizardScreen({super.key});

  @override
  State<CreateCommunityWizardScreen> createState() => _CreateCommunityWizardScreenState();
}

class _CreateCommunityWizardScreenState extends State<CreateCommunityWizardScreen> {
  final ApiClient _api = ApiClient();
  int _currentStep = 0; // 0: Details, 1: Limit 10-15, 2: Add First Group, 3: Create Group Form, 4: Group Created Success, 5: Community Live
  bool _isSubmitting = false;

  // Step 1: Community Details (Screen 3)
  final TextEditingController _nameController = TextEditingController(text: 'Travelers United');
  final TextEditingController _descController = TextEditingController(
    text: 'Explore the world together. Share your travel stories, photos and tips.',
  );
  String _selectedCoverUrl = 'https://images.unsplash.com/photo-1464822759023-fed622ff2c3b?auto=format&fit=crop&w=1200&q=80';

  // Step 2: Set Group Limits (Screen 4)
  int _selectedGroupLimit = 12; // 10 to 15

  // Step 3: Add First Group choice (Screen 5)
  String _groupCreationMode = 'create'; // 'create' or 'link'

  // Step 4: Create Group Form (Screen 6)
  final TextEditingController _groupNameController = TextEditingController(text: 'Travel Photography');
  final TextEditingController _groupDescController = TextEditingController(
    text: 'Share amazing travel photos, editing tips and locations.',
  );
  bool _isGroupPublic = true;
  final String _groupIconUrl = 'https://images.unsplash.com/photo-1512453979798-5ea266f8880c?w=200';

  // Resulting created Community
  CommunitySummaryModel? _createdCommunity;
  final List<String> _createdGroupNames = [];

  @override
  void dispose() {
    _nameController.dispose();
    _descController.dispose();
    _groupNameController.dispose();
    _groupDescController.dispose();
    super.dispose();
  }

  void _nextStep() {
    if (_currentStep == 0) {
      if (_nameController.text.trim().isEmpty) {
        _showToast('Please enter a community name.');
        return;
      }
    }
    setState(() => _currentStep++);
  }

  void _prevStep() {
    if (_currentStep > 0) {
      setState(() => _currentStep--);
    } else {
      Navigator.pop(context);
    }
  }

  void _showToast(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(backgroundColor: const Color(0xFF0F172A), content: Text(msg)),
    );
  }

  Future<void> _submitCreateCommunityAndGroup() async {
    if (_groupNameController.text.trim().isEmpty) {
      _showToast('Please enter group name.');
      return;
    }

    setState(() => _isSubmitting = true);
    final appState = Provider.of<AppState>(context, listen: false);

    final result = await _api.createCommunity(
      name: _nameController.text.trim(),
      description: _descController.text.trim(),
      coverImageUrl: _selectedCoverUrl,
      groupLimit: _selectedGroupLimit,
      creatorName: appState.currentUser?.displayName ?? 'Rafiqul Hasan',
      creatorAvatar: null,
      firstGroupName: _groupNameController.text.trim(),
      firstGroupDescription: _groupDescController.text.trim(),
      firstGroupIsPublic: _isGroupPublic,
      token: appState.currentUser?.token,
    );

    if (mounted) {
      setState(() {
        _isSubmitting = false;
        _createdCommunity = result;
        _createdGroupNames.add(_groupNameController.text.trim());
        _currentStep = 4; // Move to Step 7 (Group Created Success)
      });
    }
  }

  Future<void> _addAnotherGroupModal() async {
    final nameCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    bool isPub = true;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 20,
                bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Add Group (${_createdGroupNames.length + 1}/$_selectedGroupLimit)',
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close_rounded, color: Color(0xFF64748B)),
                        onPressed: () => Navigator.pop(ctx),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  const Text('Group Name', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Color(0xFF475569))),
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFCBD5E1)),
                    ),
                    child: TextField(
                      controller: nameCtrl,
                      decoration: const InputDecoration(hintText: 'e.g. Travel Tips, Trip Planning', border: InputBorder.none),
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Text('Description', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Color(0xFF475569))),
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFCBD5E1)),
                    ),
                    child: TextField(
                      controller: descCtrl,
                      decoration: const InputDecoration(hintText: 'Group purpose & discussion topic', border: InputBorder.none),
                    ),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF2563EB),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      onPressed: () async {
                        if (nameCtrl.text.trim().isEmpty) return;
                        if (_createdCommunity != null) {
                          final appState = Provider.of<AppState>(context, listen: false);
                          await _api.addGroupToCommunity(
                            communityId: _createdCommunity!.id,
                            groupName: nameCtrl.text.trim(),
                            description: descCtrl.text.trim(),
                            isPublic: isPub,
                            token: appState.currentUser?.token,
                          );
                        }
                        if (ctx.mounted) {
                          Navigator.pop(ctx);
                        }
                        if (!mounted) return;
                        setState(() {
                          _createdGroupNames.add(nameCtrl.text.trim());
                        });
                        _showToast('Group "${nameCtrl.text.trim()}" added to community!');
                      },
                      child: const Text('Add to Community', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18, color: Color(0xFF0F172A)),
          onPressed: _prevStep,
        ),
        title: Text(
          _getAppBarTitle(),
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          child: _buildCurrentStepContent(),
        ),
      ),
    );
  }

  String _getAppBarTitle() {
    switch (_currentStep) {
      case 0:
        return 'Create Community';
      case 1:
        return 'Set Group Limits';
      case 2:
        return 'Add Group';
      case 3:
        return 'Create Group';
      case 4:
        return 'Group Created';
      case 5:
        return 'Community Live';
      default:
        return 'Community';
    }
  }

  Widget _buildCurrentStepContent() {
    switch (_currentStep) {
      case 0:
        return _buildStep1Details();
      case 1:
        return _buildStep2Limits();
      case 2:
        return _buildStep3FirstGroupMode();
      case 3:
        return _buildStep4CreateGroupForm();
      case 4:
        return _buildStep5GroupCreatedSuccess();
      case 5:
        return _buildStep6CommunityLiveDone();
      default:
        return const SizedBox();
    }
  }

  // ---------------------------------------------------------------------------
  // STEP 1: ADD COMMUNITY DETAILS (Screen 3)
  // ---------------------------------------------------------------------------
  Widget _buildStep1Details() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Cover Photo with Camera Icon
        GestureDetector(
          onTap: () {
            // Pick or cycle image
            setState(() {
              _selectedCoverUrl = 'https://images.unsplash.com/photo-1507525428034-b723cf961d3e?auto=format&fit=crop&w=1200&q=80';
            });
            _showToast('Cover photo selected.');
          },
          child: Container(
            height: 180,
            width: double.infinity,
            decoration: BoxDecoration(
              color: const Color(0xFFF1F5F9),
              borderRadius: BorderRadius.circular(20),
              image: DecorationImage(
                image: NetworkImage(_selectedCoverUrl),
                fit: BoxFit.cover,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.08),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Center(
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.45),
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 2),
                ),
                child: const Icon(Icons.camera_alt_rounded, color: Colors.white, size: 28),
              ),
            ),
          ),
        ),

        const SizedBox(height: 20),

        const Text('Community Name', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Color(0xFF475569))),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFCBD5E1)),
          ),
          child: TextField(
            controller: _nameController,
            decoration: const InputDecoration(
              hintText: 'Enter community name (e.g. Travelers United)',
              border: InputBorder.none,
            ),
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
          ),
        ),

        const SizedBox(height: 16),

        const Text('Description', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Color(0xFF475569))),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFCBD5E1)),
          ),
          child: TextField(
            controller: _descController,
            maxLines: 4,
            decoration: const InputDecoration(
              hintText: 'What is this community about? Share purpose and goals.',
              border: InputBorder.none,
            ),
            style: const TextStyle(fontSize: 14, color: Color(0xFF334155)),
          ),
        ),

        const SizedBox(height: 32),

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
            onPressed: _nextStep,
            child: const Text('Next', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
          ),
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // STEP 2: SET GROUP LIMITS 10-15 (Screen 4)
  // ---------------------------------------------------------------------------
  Widget _buildStep2Limits() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 10),
        Row(
          children: [
            const Text(
              'Number of Groups',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
            ),
            const SizedBox(width: 6),
            Icon(Icons.info_outline_rounded, size: 16, color: Colors.blue.shade600),
          ],
        ),
        const SizedBox(height: 6),
        const Text(
          'You can add 10 to 15 groups in this community.',
          style: TextStyle(fontSize: 13, color: Color(0xFF64748B)),
        ),

        const SizedBox(height: 20),

        // Dropdown selection (10 to 15)
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          decoration: BoxDecoration(
            color: const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFCBD5E1)),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<int>(
              value: _selectedGroupLimit,
              isExpanded: true,
              icon: const Icon(Icons.keyboard_arrow_down_rounded, color: Color(0xFF2563EB)),
              items: [10, 11, 12, 13, 14, 15].map((count) {
                return DropdownMenuItem<int>(
                  value: count,
                  child: Text(
                    '$count Groups',
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
                  ),
                );
              }).toList(),
              onChanged: (val) {
                if (val != null) setState(() => _selectedGroupLimit = val);
              },
            ),
          ),
        ),

        const SizedBox(height: 16),

        // Info box (Matching Screen 4)
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFFEFF6FF),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFBFDBFE)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.info_rounded, color: Color(0xFF2563EB), size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'You can add up to 15 groups in one community. Minimum 10 groups required.',
                  style: TextStyle(fontSize: 13, color: Colors.blue.shade900, height: 1.4),
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 40),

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
            onPressed: _nextStep,
            child: const Text('Next', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
          ),
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // STEP 3: ADD FIRST GROUP (Screen 5)
  // ---------------------------------------------------------------------------
  Widget _buildStep3FirstGroupMode() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        const SizedBox(height: 20),

        // Illustration Icon
        Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: const Color(0xFFEFF6FF),
            shape: BoxShape.circle,
            border: Border.all(color: const Color(0xFFBFDBFE), width: 2),
          ),
          child: const Icon(Icons.group_add_rounded, size: 48, color: Color(0xFF2563EB)),
        ),

        const SizedBox(height: 20),

        const Text(
          'Add a Group',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
        ),
        const SizedBox(height: 6),
        const Text(
          'Create a new group or link an existing one to your community.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 13, color: Color(0xFF64748B)),
        ),

        const SizedBox(height: 32),

        // Option 1: Create New Group
        _buildChoiceCard(
          icon: Icons.add_circle_outline_rounded,
          title: 'Create New Group',
          subtitle: 'Start a new group for this community',
          isSelected: _groupCreationMode == 'create',
          onTap: () => setState(() => _groupCreationMode = 'create'),
        ),

        const SizedBox(height: 12),

        // Option 2: Link Existing Group
        _buildChoiceCard(
          icon: Icons.link_rounded,
          title: 'Link Existing Group',
          subtitle: 'Link a group you already have',
          isSelected: _groupCreationMode == 'link',
          onTap: () => setState(() => _groupCreationMode = 'link'),
        ),

        const SizedBox(height: 40),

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
            onPressed: _nextStep,
            child: const Text('Next', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
          ),
        ),
      ],
    );
  }

  Widget _buildChoiceCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFFEFF6FF) : const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? const Color(0xFF2563EB) : const Color(0xFFE2E8F0),
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: isSelected ? const Color(0xFF2563EB) : const Color(0xFFCBD5E1),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: Colors.white, size: 20),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.bold,
                      color: isSelected ? const Color(0xFF1D4ED8) : const Color(0xFF0F172A),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                  ),
                ],
              ),
            ),
            Icon(
              isSelected ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded,
              color: isSelected ? const Color(0xFF2563EB) : const Color(0xFF94A3B8),
            ),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // STEP 4: CREATE GROUP FORM (Screen 6)
  // ---------------------------------------------------------------------------
  Widget _buildStep4CreateGroupForm() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Group Icon Picker Circle
        Center(
          child: Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              image: DecorationImage(
                image: NetworkImage(_groupIconUrl),
                fit: BoxFit.cover,
              ),
              boxShadow: [
                BoxShadow(color: Colors.black.withValues(alpha: 0.1), blurRadius: 8, offset: const Offset(0, 3)),
              ],
            ),
          ),
        ),

        const SizedBox(height: 20),

        const Text('Group Name', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Color(0xFF475569))),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFCBD5E1)),
          ),
          child: TextField(
            controller: _groupNameController,
            decoration: const InputDecoration(hintText: 'e.g. Travel Photography', border: InputBorder.none),
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
          ),
        ),

        const SizedBox(height: 16),

        const Text('Description', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Color(0xFF475569))),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFCBD5E1)),
          ),
          child: TextField(
            controller: _groupDescController,
            maxLines: 3,
            decoration: const InputDecoration(
              hintText: 'Share amazing travel photos, editing tips and locations.',
              border: InputBorder.none,
            ),
            style: const TextStyle(fontSize: 14, color: Color(0xFF334155)),
          ),
        ),

        const SizedBox(height: 20),

        // Privacy Section
        const Text('Privacy', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Color(0xFF475569))),
        const SizedBox(height: 8),

        RadioListTile<bool>(
          value: true,
          groupValue: _isGroupPublic,
          onChanged: (val) => setState(() => _isGroupPublic = val ?? true),
          activeColor: const Color(0xFF2563EB),
          title: const Text('Public', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFF0F172A))),
          subtitle: const Text('Anyone can join', style: TextStyle(fontSize: 12, color: Color(0xFF64748B))),
          contentPadding: EdgeInsets.zero,
        ),
        RadioListTile<bool>(
          value: false,
          groupValue: _isGroupPublic,
          onChanged: (val) => setState(() => _isGroupPublic = val ?? false),
          activeColor: const Color(0xFF2563EB),
          title: const Text('Private', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFF0F172A))),
          subtitle: const Text('Invite only', style: TextStyle(fontSize: 12, color: Color(0xFF64748B))),
          contentPadding: EdgeInsets.zero,
        ),

        const SizedBox(height: 24),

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
            onPressed: _isSubmitting ? null : _submitCreateCommunityAndGroup,
            child: _isSubmitting
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                  )
                : const Text('Create Group', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
          ),
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // STEP 5: GROUP CREATED SUCCESS (Screen 7 & 8)
  // ---------------------------------------------------------------------------
  Widget _buildStep5GroupCreatedSuccess() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        const SizedBox(height: 24),

        // Green Success Check Badge
        Container(
          width: 90,
          height: 90,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF22C55E), Color(0xFF16A34A)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF16A34A).withValues(alpha: 0.3),
                blurRadius: 18,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: const Center(
            child: Icon(Icons.check_rounded, color: Colors.white, size: 48),
          ),
        ),

        const SizedBox(height: 24),

        const Text(
          'Group Created!',
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
        ),
        const SizedBox(height: 4),
        Text(
          _createdGroupNames.isNotEmpty ? _createdGroupNames.last : 'Travel Photography',
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Color(0xFF2563EB)),
        ),
        const SizedBox(height: 8),
        const Text(
          'This group is now part of your community.\nYou can add more groups (up to 15).',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 13, color: Color(0xFF64748B)),
        ),

        const SizedBox(height: 24),

        // List of groups created so far
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Community Groups', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                  Text(
                    '${_createdGroupNames.length}/$_selectedGroupLimit groups',
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF2563EB)),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              ..._createdGroupNames.asMap().entries.map((entry) {
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      Container(
                        width: 22,
                        height: 22,
                        decoration: BoxDecoration(
                          color: const Color(0xFFEFF6FF),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Center(
                          child: Text(
                            '${entry.key + 1}',
                            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF2563EB)),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text(entry.value, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
                    ],
                  ),
                );
              }),
            ],
          ),
        ),

        const SizedBox(height: 32),

        // Action Buttons: View Group / Go Live & Add Another Group
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF2563EB),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
            onPressed: () => setState(() => _currentStep = 5),
            child: const Text('View Community & Finish', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
          ),
        ),

        const SizedBox(height: 12),

        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              foregroundColor: const Color(0xFF0F172A),
              side: const BorderSide(color: Color(0xFFCBD5E1)),
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
            onPressed: _addAnotherGroupModal,
            icon: const Icon(Icons.add_rounded, size: 20),
            label: const Text('Add Another Group (Repeat)', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
          ),
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // STEP 6: COMMUNITY IS LIVE! (Screen 15)
  // ---------------------------------------------------------------------------
  Widget _buildStep6CommunityLiveDone() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        const SizedBox(height: 30),

        // Live Celebration Graphic
        Container(
          width: 100,
          height: 100,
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
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: const Center(
            child: Icon(Icons.groups_rounded, color: Colors.white, size: 52),
          ),
        ),

        const SizedBox(height: 24),

        const Text(
          'Done! Your community is live',
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
        ),
        const SizedBox(height: 8),
        Text(
          _nameController.text.trim(),
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF2563EB)),
        ),
        const SizedBox(height: 4),
        Text(
          '${_createdGroupNames.length} groups • 1 member',
          style: const TextStyle(fontSize: 13, color: Color(0xFF64748B)),
        ),
        const SizedBox(height: 6),
        const Text(
          'Explore • Share • Grow',
          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Color(0xFF0F172A)),
        ),

        const SizedBox(height: 16),

        const Text(
          "You've successfully created a community with specialized groups. Start engaging and grow together!",
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 13, color: Color(0xFF64748B)),
        ),

        const SizedBox(height: 40),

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
            onPressed: () {
              Navigator.pop(context, _createdCommunity);
              if (_createdCommunity != null) {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => CommunityHomeScreen(communityId: _createdCommunity!.id),
                  ),
                );
              }
            },
            child: const Text('Go to Community', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
          ),
        ),
      ],
    );
  }
}

