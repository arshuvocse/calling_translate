import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app_state.dart';
import '../../models/user_profile_details.dart';
import '../../services/global_countries_data.dart';
import 'social_links_screen.dart';

class ContactBasicInfoScreen extends StatefulWidget {
  final UserProfileDetails profile;
  final Function(UserProfileDetails updatedProfile)? onSaved;

  const ContactBasicInfoScreen({
    super.key,
    required this.profile,
    this.onSaved,
  });

  @override
  State<ContactBasicInfoScreen> createState() => _ContactBasicInfoScreenState();
}

class _ContactBasicInfoScreenState extends State<ContactBasicInfoScreen> {
  late UserProfileDetails _profile;
  bool _isSaving = false;
  CountryInfo? _selectedCountry;

  @override
  void initState() {
    super.initState();
    _profile = widget.profile;
    _selectedCountry = _profile.currentAddress.isNotEmpty
        ? GlobalCountriesData.findByNameOrDialCode(_profile.currentAddress)
        : GlobalCountriesData.findByCode('BD');
  }

  void _showCountryPickerBottomSheet() {
    String query = '';
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            final filtered = GlobalCountriesData.allCountries.where((c) {
              if (query.isEmpty) return true;
              final q = query.toLowerCase();
              return c.name.toLowerCase().contains(q) ||
                  c.code.toLowerCase().contains(q) ||
                  c.dialCode.toLowerCase().contains(q) ||
                  c.region.toLowerCase().contains(q);
            }).toList();

            return DraggableScrollableSheet(
              initialChildSize: 0.75,
              minChildSize: 0.5,
              maxChildSize: 0.95,
              expand: false,
              builder: (context, scrollController) {
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Column(
                    children: [
                      const SizedBox(height: 12),
                      Center(
                        child: Container(
                          width: 40,
                          height: 4,
                          decoration: BoxDecoration(
                            color: const Color(0xFFCBD5E1),
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Select Country (193 Countries 🌍)',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF0F172A),
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.close_rounded, color: Color(0xFF64748B)),
                            onPressed: () => Navigator.pop(ctx),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        autofocus: false,
                        onChanged: (val) => setModalState(() => query = val),
                        decoration: InputDecoration(
                          hintText: 'Search 193 countries or dial code (+880, +1, +44)...',
                          hintStyle: const TextStyle(fontSize: 13.5, color: Color(0xFF94A3B8)),
                          prefixIcon: const Icon(Icons.search, color: Color(0xFF64748B), size: 20),
                          filled: true,
                          fillColor: const Color(0xFFF1F5F9),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide.none,
                          ),
                          contentPadding: const EdgeInsets.symmetric(vertical: 10, horizontal: 14),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Expanded(
                        child: ListView.separated(
                          controller: scrollController,
                          itemCount: filtered.length,
                          separatorBuilder: (_, __) => const Divider(height: 1, color: Color(0xFFF1F5F9)),
                          itemBuilder: (context, index) {
                            final country = filtered[index];
                            final isSelected = _selectedCountry?.code == country.code;
                            return ListTile(
                              leading: Text(country.flag, style: const TextStyle(fontSize: 24)),
                              title: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      country.name,
                                      style: TextStyle(
                                        fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                                        fontSize: 14.5,
                                        color: isSelected ? const Color(0xFF2563EB) : const Color(0xFF0F172A),
                                      ),
                                    ),
                                  ),
                                  Text(
                                    country.dialCode,
                                    style: const TextStyle(
                                      color: Color(0xFF64748B),
                                      fontWeight: FontWeight.w600,
                                      fontSize: 13,
                                    ),
                                  ),
                                ],
                              ),
                              subtitle: Text(
                                '${country.region} • ${country.currency} • ${country.defaultLanguageCode}',
                                style: const TextStyle(fontSize: 11.5, color: Color(0xFF94A3B8)),
                              ),
                              trailing: isSelected
                                  ? const Icon(Icons.check_circle_rounded, color: Color(0xFF2563EB), size: 20)
                                  : null,
                              onTap: () {
                                setState(() {
                                  _selectedCountry = country;
                                  _profile.currentAddress = country.name;
                                });
                                Navigator.pop(ctx);
                                _saveAndNotify();
                              },
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                );
              },
            );
          },
        );
      },
    );
  }

  Future<void> _saveAndNotify() async {
    setState(() => _isSaving = true);
    final appState = Provider.of<AppState>(context, listen: false);
    final token = appState.currentUser?.token;
    final userId = appState.currentUser?.userId ?? 'user';

    await _profile.saveLocally(userId);

    bool ok = true;
    if (token != null && token.isNotEmpty && !token.startsWith('demo-')) {
      ok = await appState.api.updateProfile(
        token,
        country: _profile.currentAddress,
        websiteUrl: _profile.website,
        skillsJson: jsonEncode(_profile.toExtraDataJson()),
      );
    }

    if (ok) {
      widget.onSaved?.call(_profile);
    }
    if (mounted) {
      setState(() => _isSaving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(ok ? 'Contact and location updated! ✨' : 'Failed to sync contact updates. Saved locally.'),
          backgroundColor: ok ? const Color(0xFF10B981) : Colors.redAccent,
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  void _showTextEditDialog({
    required String title,
    required String initialValue,
    required Function(String) onSave,
    String? hintText,
    TextInputType keyboardType = TextInputType.text,
  }) {
    final controller = TextEditingController(text: initialValue);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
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
                    title,
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded, color: Color(0xFF64748B)),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                controller: controller,
                keyboardType: keyboardType,
                autofocus: true,
                decoration: InputDecoration(
                  hintText: hintText ?? 'Enter value',
                  filled: true,
                  fillColor: const Color(0xFFF8FAFC),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: Color(0xFF7C3AED), width: 1.5),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF7C3AED),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  onPressed: () {
                    final text = controller.text.trim();
                    if (text.isNotEmpty) {
                      onSave(text);
                      Navigator.pop(ctx);
                      _saveAndNotify();
                    }
                  },
                  child: const Text('Save', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                ),
              ),
            ],
          ),
        );
      },
    ).whenComplete(() => Future<void>.delayed(const Duration(milliseconds: 350), controller.dispose));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0.5,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Color(0xFF0F172A), size: 20),
          onPressed: () => Navigator.pop(context, _profile),
        ),
        title: const Text(
          'Contact and basic info',
          style: TextStyle(color: Color(0xFF0F172A), fontSize: 18, fontWeight: FontWeight.bold),
        ),
        actions: [
          if (_isSaving)
            const Center(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 16),
                child: SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF7C3AED))),
              ),
            ),
        ],
      ),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // SECTION 1: Contact info
            const Text(
              'Contact info',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
            ),
            const SizedBox(height: 8),

            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Column(
                children: [
                  _buildRow(
                    icon: Icons.phone_rounded,
                    iconBgColor: const Color(0xFFEFF6FF),
                    iconColor: const Color(0xFF0284C7),
                    title: 'Phone',
                    value: _profile.phone,
                    onTap: () {
                      _showTextEditDialog(
                        title: 'Edit Phone Number',
                        initialValue: _profile.phone,
                        hintText: '+880 1XXXXXXXXX',
                        keyboardType: TextInputType.phone,
                        onSave: (val) => setState(() => _profile.phone = val),
                      );
                    },
                  ),
                  _buildDivider(),
                  _buildRow(
                    icon: Icons.mail_rounded,
                    iconBgColor: const Color(0xFFF3E8FF),
                    iconColor: const Color(0xFF7C3AED),
                    title: 'Email',
                    value: _profile.email,
                    onTap: () {
                      _showTextEditDialog(
                        title: 'Edit Email Address',
                        initialValue: _profile.email,
                        hintText: 'name@example.com',
                        keyboardType: TextInputType.emailAddress,
                        onSave: (val) => setState(() => _profile.email = val),
                      );
                    },
                  ),
                  _buildDivider(),
                  _buildRow(
                    icon: Icons.language_rounded,
                    iconBgColor: const Color(0xFFEEF2FF),
                    iconColor: const Color(0xFF4F46E5),
                    title: 'Website',
                    value: _profile.website,
                    onTap: () {
                      _showTextEditDialog(
                        title: 'Edit Website',
                        initialValue: _profile.website,
                        hintText: 'https://www.yourwebsite.com',
                        keyboardType: TextInputType.url,
                        onSave: (val) => setState(() => _profile.website = val),
                      );
                    },
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // SECTION 2: Location & address
            const Text(
              'Location & address',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
            ),
            const SizedBox(height: 8),

            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Column(
                children: [
                  _buildRow(
                    icon: Icons.public_rounded,
                    iconBgColor: const Color(0xFFEFF6FF),
                    iconColor: const Color(0xFF2563EB),
                    title: 'Country / Region (193 Countries 🌍)',
                    value: _selectedCountry != null
                        ? '${_selectedCountry!.flag} ${_selectedCountry!.name} (${_selectedCountry!.dialCode})'
                        : (_profile.currentAddress.isNotEmpty ? _profile.currentAddress : 'Select Country'),
                    onTap: _showCountryPickerBottomSheet,
                  ),
                  _buildDivider(),
                  _buildRow(
                    icon: Icons.home_rounded,
                    iconBgColor: const Color(0xFFD1FAE5),
                    iconColor: const Color(0xFF059669),
                    title: 'Current address (Where you live)',
                    value: _profile.currentAddress,
                    onTap: () {
                      _showTextEditDialog(
                        title: 'Edit Current Address',
                        initialValue: _profile.currentAddress,
                        hintText: 'Mirpur 11, Dhaka, Bangladesh',
                        onSave: (val) => setState(() => _profile.currentAddress = val),
                      );
                    },
                  ),
                  _buildDivider(),
                  _buildRow(
                    icon: Icons.location_on_rounded,
                    iconBgColor: const Color(0xFFFEF3C7),
                    iconColor: const Color(0xFFD97706),
                    title: 'Permanent address',
                    value: _profile.permanentAddress,
                    onTap: () {
                      _showTextEditDialog(
                        title: 'Edit Permanent Address',
                        initialValue: _profile.permanentAddress,
                        hintText: 'House, Road, Block, City',
                        onSave: (val) => setState(() => _profile.permanentAddress = val),
                      );
                    },
                  ),
                  _buildDivider(),
                  _buildRow(
                    icon: Icons.location_city_rounded,
                    iconBgColor: const Color(0xFFF3E8FF),
                    iconColor: const Color(0xFFA855F7),
                    title: 'Forum live (Where you stay)',
                    value: _profile.forumLive,
                    onTap: () {
                      _showTextEditDialog(
                        title: 'Edit Forum Live Location',
                        initialValue: _profile.forumLive,
                        hintText: 'Dhaka, Bangladesh',
                        onSave: (val) => setState(() => _profile.forumLive = val),
                      );
                    },
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // SECTION 3: Social links
            const Text(
              'Social links',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
            ),
            const SizedBox(height: 8),

            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: _buildRow(
                icon: Icons.link_rounded,
                iconBgColor: const Color(0xFFEDE9FE),
                iconColor: const Color(0xFF7C3AED),
                title: 'Social links',
                value: 'Add links to your social media',
                onTap: () async {
                  final updated = await Navigator.push<UserProfileDetails>(
                    context,
                    MaterialPageRoute(
                      builder: (_) => SocialLinksScreen(
                        profile: _profile,
                        onSaved: (p) => setState(() => _profile = p),
                      ),
                    ),
                  );
                  if (updated != null) {
                    setState(() => _profile = updated);
                  }
                },
              ),
            ),

            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _buildRow({
    required IconData icon,
    required Color iconBgColor,
    required Color iconColor,
    required String title,
    required String value,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(color: iconBgColor, shape: BoxShape.circle),
              child: Icon(icon, color: iconColor, size: 18),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(fontSize: 11.5, color: Color(0xFF64748B), fontWeight: FontWeight.w500),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    value,
                    style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: Color(0xFF94A3B8), size: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildDivider() {
    return const Divider(height: 1, indent: 56, endIndent: 16, color: Color(0xFFF1F5F9));
  }
}
