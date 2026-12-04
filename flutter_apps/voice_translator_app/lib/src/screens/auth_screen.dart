import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../app_state.dart';
import '../services/global_countries_data.dart';
import '../services/language_config.dart';
import '../theme/app_theme.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final displayName = TextEditingController();
  final username = TextEditingController();
  final phone = TextEditingController();
  final email = TextEditingController();
  final password = TextEditingController();
  var registerMode = false;
  var sourceLanguage = 'bn-BD';
  var targetLanguage = 'en-US';
  CountryInfo _selectedCountry = GlobalCountriesData.findByCode('BD');

  @override
  void dispose() {
    displayName.dispose();
    username.dispose();
    phone.dispose();
    email.dispose();
    password.dispose();
    super.dispose();
  }

  void _showCountryPickerBottomSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF0F172A),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        String query = '';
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

            return Container(
              height: MediaQuery.of(context).size.height * 0.82,
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.white24,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.public, color: Color(0xFF38BDF8), size: 22),
                          const SizedBox(width: 8),
                          const Text(
                            'Select Country (193 Countries 🌍)',
                            style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                      IconButton(
                        icon: const Icon(Icons.close, color: Colors.white70, size: 20),
                        onPressed: () => Navigator.pop(ctx),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Container(
                    decoration: BoxDecoration(
                      color: const Color(0xFF1E293B),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.white12),
                    ),
                    child: TextField(
                      autofocus: false,
                      style: const TextStyle(color: Colors.white, fontSize: 13),
                      decoration: const InputDecoration(
                        prefixIcon: Icon(Icons.search, color: Color(0xFF38BDF8), size: 20),
                        hintText: 'Search 193 countries or dial code (+880, +1, +44)...',
                        hintStyle: TextStyle(color: Colors.white38, fontSize: 12),
                        border: InputBorder.none,
                        contentPadding: EdgeInsets.symmetric(vertical: 12),
                      ),
                      onChanged: (val) {
                        setModalState(() => query = val.trim());
                      },
                    ),
                  ),
                  const SizedBox(height: 12),
                  Expanded(
                    child: ListView.separated(
                      itemCount: filtered.length,
                      separatorBuilder: (_, __) => const Divider(color: Colors.white10, height: 1),
                      itemBuilder: (context, index) {
                        final country = filtered[index];
                        final isSelected = _selectedCountry.code == country.code;
                        return ListTile(
                          contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          leading: Text(country.flag, style: const TextStyle(fontSize: 24)),
                          title: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  country.name,
                                  style: TextStyle(
                                    color: isSelected ? const Color(0xFF38BDF8) : Colors.white,
                                    fontSize: 13.5,
                                    fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                                  ),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
                                decoration: BoxDecoration(
                                  color: isSelected
                                      ? const Color(0xFF2563EB)
                                      : const Color(0xFF1E293B),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  country.dialCode,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          subtitle: Text(
                            '${country.region} • ${country.currency} • ${country.defaultLanguageCode}',
                            style: const TextStyle(color: Colors.white54, fontSize: 10.5),
                          ),
                          trailing: isSelected
                              ? const Icon(Icons.check_circle_rounded, color: Color(0xFF38BDF8), size: 20)
                              : null,
                          onTap: () {
                            setState(() {
                              _selectedCountry = country;
                              if (LanguageConfig.languages.any((l) => l.code == country.defaultLanguageCode)) {
                                sourceLanguage = country.defaultLanguageCode;
                              }
                            });
                            Navigator.pop(ctx);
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
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();

    return Scaffold(
      backgroundColor: AppTheme.cosmicBackground,
      body: Stack(
        alignment: Alignment.center,
        children: [
          // Radial Cosmic Background Glow
          Container(
            decoration: const BoxDecoration(
              gradient: AppTheme.cosmicOrbitalGlow,
            ),
          ),

          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: Column(
                    children: [
                      // Cosmic SkayHigh App Logo & Title
                      Container(
                        width: 80,
                        height: 80,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFFE11D48).withValues(alpha: 0.45),
                              blurRadius: 28,
                              spreadRadius: 4,
                            ),
                          ],
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(20),
                          child: Image.asset(
                            'assets/images/app_icon.png',
                            width: 80,
                            height: 80,
                            fit: BoxFit.cover,
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'SkayHigh',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 30,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 2.5,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Connect • Share • Grow Globally',
                        style: TextStyle(
                          color: Colors.white54,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 32),

                      // Glassmorphism Card Container
                      Container(
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          color: AppTheme.cosmicCardBg.withValues(alpha: 0.85),
                          borderRadius: BorderRadius.circular(28),
                          border: Border.all(
                            color: AppTheme.cosmicAccentPurple.withValues(alpha: 0.4),
                            width: 1.5,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.5),
                              blurRadius: 20,
                              offset: const Offset(0, 8),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // Segmented Switcher (Login / Register)
                            Container(
                              padding: const EdgeInsets.all(4),
                              decoration: BoxDecoration(
                                color: const Color(0xFF0D0A22),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(color: AppTheme.cosmicCardBorder),
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: _buildModeTab(
                                      title: 'Login',
                                      isSelected: !registerMode,
                                      onTap: () => setState(() => registerMode = false),
                                    ),
                                  ),
                                  Expanded(
                                    child: _buildModeTab(
                                      title: 'Register',
                                      isSelected: registerMode,
                                      onTap: () => setState(() => registerMode = true),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 24),

                            // Display Name & Handle (Register Mode Only)
                            if (registerMode) ...[
                              _buildTextField(
                                controller: displayName,
                                hint: 'Display Name',
                                icon: Icons.person_outline,
                              ),
                              const SizedBox(height: 16),
                              _buildTextField(
                                controller: username,
                                hint: 'Global @Username (e.g. @shuvo)',
                                icon: Icons.alternate_email,
                              ),
                              const SizedBox(height: 16),
                              // 193 Countries Selector Tile (Item 12)
                              InkWell(
                                onTap: _showCountryPickerBottomSheet,
                                borderRadius: BorderRadius.circular(16),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF0D0A22),
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(color: const Color(0xFF38BDF8).withValues(alpha: 0.5)),
                                  ),
                                  child: Row(
                                    children: [
                                      Text(_selectedCountry.flag, style: const TextStyle(fontSize: 22)),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              '${_selectedCountry.name} (${_selectedCountry.dialCode})',
                                              style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold),
                                            ),
                                            const Text(
                                              '193 Countries Supported • Tap to change',
                                              style: TextStyle(color: Colors.white54, fontSize: 10.5),
                                            ),
                                          ],
                                        ),
                                      ),
                                      const Icon(Icons.arrow_drop_down, color: Color(0xFF38BDF8), size: 22),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(height: 16),
                              _buildTextField(
                                controller: phone,
                                hint: 'Phone Number (${_selectedCountry.dialCode} XXXXXXXXX)',
                                icon: Icons.phone_android_rounded,
                                keyboardType: TextInputType.phone,
                              ),
                              const SizedBox(height: 16),
                            ],

                            // Email, @Username, or Phone Field
                            _buildTextField(
                              controller: email,
                              hint: registerMode ? 'Email Address' : 'Email, @Username, or Phone',
                              icon: registerMode ? Icons.email_outlined : Icons.account_circle_outlined,
                              keyboardType: registerMode ? TextInputType.emailAddress : TextInputType.text,
                            ),
                            const SizedBox(height: 16),

                            // Password Field
                            _buildTextField(
                              controller: password,
                              hint: 'Password',
                              icon: Icons.lock_outline,
                              isObscure: true,
                            ),

                            // Language & Region Selector (Register Mode Only)
                            if (registerMode) ...[
                              const SizedBox(height: 16),
                              Row(
                                children: [
                                  Expanded(
                                    child: _buildLanguageDropdown(
                                      label: 'My Language',
                                      value: sourceLanguage,
                                      onChanged: (val) => setState(() => sourceLanguage = val),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: _buildLanguageDropdown(
                                      label: 'Target Language',
                                      value: targetLanguage,
                                      onChanged: (val) => setState(() => targetLanguage = val),
                                    ),
                                  ),
                                ],
                              ),
                            ],

                            // Error Message
                            if (state.error != null) ...[
                              const SizedBox(height: 16),
                              Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: Colors.redAccent.withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: Colors.redAccent.withValues(alpha: 0.4)),
                                ),
                                child: Text(
                                  state.error!,
                                  style: const TextStyle(color: Colors.redAccent, fontSize: 12),
                                  textAlign: TextAlign.center,
                                ),
                              ),
                            ],
                            const SizedBox(height: 24),

                            // Glowing Neon Submit Button
                            GestureDetector(
                              onTap: state.loading ? null : _submit,
                              child: Container(
                                height: 50,
                                decoration: BoxDecoration(
                                  gradient: AppTheme.purpleGradient,
                                  borderRadius: BorderRadius.circular(20),
                                  boxShadow: [
                                    BoxShadow(
                                      color: AppTheme.cosmicAccentPurple.withValues(alpha: 0.5),
                                      blurRadius: 16,
                                      offset: const Offset(0, 4),
                                    ),
                                  ],
                                ),
                                child: Center(
                                  child: state.loading
                                      ? const SizedBox(
                                          width: 24,
                                          height: 24,
                                          child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5),
                                        )
                                      : Text(
                                          registerMode ? 'Create Galaxy Account' : 'Connect to Galaxy',
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 15,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 14),
                            // Quick Demo Login Button (Tester / Offline Gateway)
                            TextButton.icon(
                              onPressed: () => context.read<AppState>().loginAsDemo(),
                              icon: const Icon(Icons.bolt, color: Color(0xFF38BDF8), size: 18),
                              label: const Text(
                                'Quick Demo Login (Tester Mode)',
                                style: TextStyle(
                                  color: Color(0xFF38BDF8),
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),

                      // Consent Subtext
                      const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.shield_outlined, color: Colors.white38, size: 14),
                          SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              'End-to-end encrypted live voice translation',
                              style: TextStyle(color: Colors.white38, fontSize: 11),
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildModeTab({
    required String title,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? AppTheme.cosmicAccentPurple : Colors.transparent,
          borderRadius: BorderRadius.circular(16),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: AppTheme.cosmicAccentPurple.withValues(alpha: 0.4),
                    blurRadius: 8,
                  ),
                ]
              : [],
        ),
        child: Text(
          title,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: isSelected ? Colors.white : Colors.white54,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
            fontSize: 13,
          ),
        ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String hint,
    required IconData icon,
    bool isObscure = false,
    TextInputType keyboardType = TextInputType.text,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF0D0A22),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.cosmicCardBorder),
      ),
      child: TextField(
        controller: controller,
        obscureText: isObscure,
        keyboardType: keyboardType,
        style: const TextStyle(color: Colors.white, fontSize: 14),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: const TextStyle(color: Colors.white38, fontSize: 13),
          prefixIcon: Icon(icon, color: Colors.white38, size: 20),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
        ),
      ),
    );
  }

  Widget _buildLanguageDropdown({
    required String label,
    required String value,
    required ValueChanged<String> onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(color: Colors.white70, fontSize: 11)),
        const SizedBox(height: 4),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            color: const Color(0xFF0D0A22),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppTheme.cosmicCardBorder),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: LanguageConfig.languages.any((l) => l.code == value) ? value : 'bn-BD',
              isExpanded: true,
              dropdownColor: AppTheme.cosmicCardBg,
              style: const TextStyle(color: Colors.white, fontSize: 12),
              items: LanguageConfig.languages.map((l) {
                return DropdownMenuItem<String>(
                  value: l.code,
                  child: Text('${l.flagEmoji} ${l.displayName}'),
                );
              }).toList(),
              onChanged: (val) {
                if (val != null) onChanged(val);
              },
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _submit() async {
    final state = context.read<AppState>();
    final emailText = email.text.trim();
    final passwordText = password.text.trim();

    if (registerMode) {
      final nameText = displayName.text.trim();
      final phoneText = phone.text.trim();
      if (nameText.isEmpty) {
        state.setErrorMessage('Please enter your display name.');
        return;
      }
      if (phoneText.isEmpty || phoneText.length < 6) {
        state.setErrorMessage('Please enter your phone number (at least 6 digits).');
        return;
      }
      if (emailText.isEmpty || !emailText.contains('@')) {
        state.setErrorMessage('Please enter a valid email address.');
        return;
      }
      if (passwordText.length < 6) {
        state.setErrorMessage('Password must be at least 6 characters.');
        return;
      }
      final localPhone = phoneText.startsWith('0') ? phoneText.substring(1) : phoneText;
      final fullPhone = phoneText.startsWith('+') ? phoneText : '${_selectedCountry.dialCode}$localPhone';
      await state.register(
        nameText,
        emailText,
        passwordText,
        sourceLanguage,
        targetLanguage,
        username: username.text.trim().isNotEmpty ? username.text.trim() : null,
        phone: fullPhone,
      );
    } else {
      if (emailText.isEmpty) {
        state.setErrorMessage('Please enter your email, @username, or phone number.');
        return;
      }
      if (passwordText.isEmpty) {
        state.setErrorMessage('Please enter your password.');
        return;
      }
      await state.login(emailText, passwordText);
    }
  }
}
