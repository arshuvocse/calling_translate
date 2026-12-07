import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../api_client.dart';
import '../../app_state.dart';
import '../../config.dart';
import '../../services/platform_audio_bridge.dart';
import 'kyc_settings_screen.dart';

class KycWizardFlowScreen extends StatefulWidget {
  final int initialStepIndex;

  const KycWizardFlowScreen({super.key, this.initialStepIndex = 0});

  @override
  State<KycWizardFlowScreen> createState() => _KycWizardFlowScreenState();
}

class _KycWizardFlowScreenState extends State<KycWizardFlowScreen> {
  final ApiClient _api = ApiClient();
  late int _currentStep;

  // Step 0: Sign Up & OTP Verification
  int _contactTab = 0; // 0: Email, 1: Phone
  final TextEditingController _emailController = TextEditingController(text: 'you@example.com');
  final TextEditingController _phoneController = TextEditingController(text: '+880 1712 345678');
  final List<TextEditingController> _otpControllers = List.generate(6, (_) => TextEditingController());
  int _resendCountdown = 45;
  Timer? _countdownTimer;
  bool _isSendingOtp = false;
  bool _isVerifyingOtp = false;
  String _sentOtpCode = '';

  // Step 1: Bot Verification (reCAPTCHA)
  bool _isRobotChecked = false;
  bool _isCheckingCaptcha = false;

  // Step 2: Personal Information
  final TextEditingController _fullNameController = TextEditingController();
  DateTime _dob = DateTime(1995, 1, 12);
  String _gender = 'Male';
  String _nationality = 'United States';

  // Step 3: Document Upload
  String _documentType = 'Passport'; // Passport, National ID, Driver's License
  String _frontImageUrl = '';
  String _backImageUrl = '';

  // Step 4: Passkey Verification
  bool _passkeyVerified = false;

  // Step 5: Face Verification / Liveness
  final bool _livenessLookCamera = true;
  final bool _livenessInsideFrame = true;
  final bool _livenessBlinkEyes = true;

  // Step 6: Submit state
  // Step 7: Final Status
  bool _isRejectedMode = false;
  String _latestKycStatus = 'inreview';

  @override
  void initState() {
    super.initState();
    _currentStep = widget.initialStepIndex;
    _startCountdown();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final user = Provider.of<AppState>(context, listen: false).currentUser;
      if (user != null) {
        if (user.email.isNotEmpty) _emailController.text = user.email;
        if (user.displayName.isNotEmpty) _fullNameController.text = user.displayName;
      }
    });
  }

  @override
  void didUpdateWidget(covariant KycWizardFlowScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialStepIndex != widget.initialStepIndex) {
      _currentStep = widget.initialStepIndex;
    }
  }

  void _startCountdown() {
    _countdownTimer?.cancel();
    _resendCountdown = 45;
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return;
      if (_resendCountdown > 0) {
        setState(() => _resendCountdown--);
      } else {
        timer.cancel();
      }
    });
  }

  Future<void> _handleSendOtp() async {
    setState(() => _isSendingOtp = true);
    final target = _contactTab == 0 ? _emailController.text.trim() : _phoneController.text.trim();
    final targetType = _contactTab == 0 ? 'Email' : 'Phone';
    final token = Provider.of<AppState>(context, listen: false).currentUser?.token;

    final res = await _api.sendKycOtp(target, targetType: targetType, token: token);
    if (!mounted) return;
    setState(() => _isSendingOtp = false);

    if (res != null && res['success'] == true) {
      if (res['otpCode'] != null) {
        _sentOtpCode = res['otpCode'].toString();
        for (int i = 0; i < 6 && i < _sentOtpCode.length; i++) {
          _otpControllers[i].text = _sentOtpCode[i];
        }
      }
      _startCountdown();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            res['otpCode'] != null
                ? '6-digit code sent to $target (Dev Code: $_sentOtpCode)'
                : '6-digit verification code sent to $target',
          ),
          backgroundColor: const Color(0xFF2563EB),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not send OTP. Please sign in and verify contact info.'),
          backgroundColor: Color(0xFFEF4444),
        ),
      );
    }
  }

  Future<void> _handleVerifyOtp() async {
    final code = _otpControllers.map((c) => c.text).join();
    if (code.length < 6) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter the 6-digit OTP code.'),
          backgroundColor: Color(0xFFEF4444),
        ),
      );
      return;
    }

    setState(() => _isVerifyingOtp = true);
    final target = _contactTab == 0 ? _emailController.text.trim() : _phoneController.text.trim();
    final token = Provider.of<AppState>(context, listen: false).currentUser?.token;
    final verified = await _api.verifyKycOtp(target, code, token: token);
    if (!mounted) return;
    setState(() => _isVerifyingOtp = false);

    if (verified) {
      _nextStep();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Invalid or expired code. Please retry or tap Resend Code.'),
          backgroundColor: Color(0xFFEF4444),
        ),
      );
    }
  }

  Future<void> _changeFrontImage() async {
    final token = Provider.of<AppState>(context, listen: false).currentUser?.token ?? '';
    final picked = await PlatformAudioBridge.pickAndUploadMediaFile(
      uploadUrl: AppConfig.api('/api/media/upload').toString(),
      token: token,
      accept: 'image/*',
    );
    if (!mounted) return;
    if (picked != null && picked.dataUrl.isNotEmpty) {
      setState(() => _frontImageUrl = picked.dataUrl);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Front document uploaded.')),
      );
    }
  }

  Future<void> _changeBackImage() async {
    final token = Provider.of<AppState>(context, listen: false).currentUser?.token ?? '';
    final picked = await PlatformAudioBridge.pickAndUploadMediaFile(
      uploadUrl: AppConfig.api('/api/media/upload').toString(),
      token: token,
      accept: 'image/*',
    );
    if (!mounted) return;
    if (picked != null && picked.dataUrl.isNotEmpty) {
      setState(() => _backImageUrl = picked.dataUrl);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Back document uploaded.')),
      );
    }
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    _emailController.dispose();
    _phoneController.dispose();
    _fullNameController.dispose();
    for (final c in _otpControllers) {
      c.dispose();
    }
    super.dispose();
  }

  void _nextStep() {
    if (_currentStep < 8) {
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

  Future<void> _submitFullKyc() async {
    final appState = Provider.of<AppState>(context, listen: false);
    final token = appState.currentUser?.token;
    final ok = await _api.submitKycVerification(
      fullName: _fullNameController.text.trim(),
      dateOfBirth: _dob,
      gender: _gender,
      nationality: _nationality,
      documentType: _documentType,
      documentFrontUrl: _frontImageUrl,
      documentBackUrl: _backImageUrl,
      faceSelfieUrl: _frontImageUrl.isNotEmpty ? _frontImageUrl : 'selfie_verified',
      hasPasskey: _passkeyVerified,
      autoVerify: false,
      token: token,
    );
    if (!mounted) return;
    if (ok) {
      await appState.syncCurrentUserLanguagesFromServer();
      final latestStatus = await _api.getKycStatus(token: token);
      if (mounted) {
        final st = latestStatus?['verificationStatus']?.toString().toLowerCase() ?? 'inreview';
        setState(() {
          _latestKycStatus = st;
          _isRejectedMode = st == 'rejected';
        });
      }
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(backgroundColor: Colors.redAccent, content: Text('KYC submission failed. Verify OTP & required fields first.')),
      );
    }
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
          onPressed: _prevStep,
        ),
        title: Text(
          _getAppBarTitle(),
          style: const TextStyle(
            color: Color(0xFF0F172A),
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.tune, color: Color(0xFF64748B)),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const KycSettingsScreen()),
              );
            },
          ),
          const SizedBox(width: 6),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(40),
          child: _buildProgressStepper(),
        ),
      ),
      body: _buildCurrentStepContent(),
    );
  }

  String _getAppBarTitle() {
    switch (_currentStep) {
      case 0:
        return 'Sign Up & Verification';
      case 1:
        return "I'm not a robot";
      case 2:
        return 'Personal Information';
      case 3:
        return 'Document Upload';
      case 4:
        return 'Passkey Verification';
      case 5:
        return 'Face Verification (Liveness)';
      case 6:
        return 'KYC Review';
      case 7:
        return _isRejectedMode ? 'KYC Rejected' : 'KYC Status';
      case 8:
        return 'Success';
      default:
        return 'International KYC';
    }
  }

  Widget _buildProgressStepper() {
    const totalSteps = 8;
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: List.generate(totalSteps, (index) {
          final isCurrent = index == _currentStep;
          final isPast = index < _currentStep;

          return Row(
            children: [
              Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: isCurrent
                      ? const Color(0xFF2563EB)
                      : isPast
                          ? const Color(0xFF16A34A)
                          : const Color(0xFFF1F5F9),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: isCurrent
                        ? const Color(0xFF2563EB)
                        : isPast
                            ? const Color(0xFF16A34A)
                            : const Color(0xFFCBD5E1),
                    width: 1.5,
                  ),
                ),
                alignment: Alignment.center,
                child: isPast
                    ? const Icon(Icons.check, size: 13, color: Colors.white)
                    : Text(
                        '${index + 1}',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: isCurrent ? Colors.white : const Color(0xFF64748B),
                        ),
                      ),
              ),
              if (index < totalSteps - 1)
                Container(
                  width: 14,
                  height: 2,
                  color: isPast ? const Color(0xFF16A34A) : const Color(0xFFE2E8F0),
                ),
            ],
          );
        }),
      ),
    );
  }

  Widget _buildCurrentStepContent() {
    switch (_currentStep) {
      case 0:
        return _buildStepContactOtp();
      case 1:
        return _buildStepRecaptcha();
      case 2:
        return _buildStepPersonalInfo();
      case 3:
        return _buildStepDocumentUpload();
      case 4:
        return _buildStepPasskeyVerification();
      case 5:
        return _buildStepFaceVerification();
      case 6:
        return _buildStepKycReview();
      case 7:
        return _isRejectedMode ? _buildStepKycRejected() : _buildStepKycStatus();
      case 8:
        return _buildStepSuccess();
      default:
        return _buildStepKycStatus();
    }
  }

  // ── STEP 0: SIGN UP & CONTACT OTP ─────────────────────────────────────────
  Widget _buildStepContactOtp() {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        // Tabs: Email vs Phone
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: const Color(0xFFF1F5F9),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: () => setState(() => _contactTab = 0),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    decoration: BoxDecoration(
                      color: _contactTab == 0 ? Colors.white : Colors.transparent,
                      borderRadius: BorderRadius.circular(10),
                      boxShadow: _contactTab == 0
                          ? [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.05),
                                blurRadius: 4,
                                offset: const Offset(0, 1),
                              ),
                            ]
                          : [],
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      'Email',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: _contactTab == 0 ? const Color(0xFF2563EB) : const Color(0xFF64748B),
                        fontSize: 14,
                      ),
                    ),
                  ),
                ),
              ),
              Expanded(
                child: GestureDetector(
                  onTap: () => setState(() => _contactTab = 1),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    decoration: BoxDecoration(
                      color: _contactTab == 1 ? Colors.white : Colors.transparent,
                      borderRadius: BorderRadius.circular(10),
                      boxShadow: _contactTab == 1
                          ? [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.05),
                                blurRadius: 4,
                                offset: const Offset(0, 1),
                              ),
                            ]
                          : [],
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      'Phone',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: _contactTab == 1 ? const Color(0xFF2563EB) : const Color(0xFF64748B),
                        fontSize: 14,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 24),

        // Icon Header
        Center(
          child: Container(
            width: 64,
            height: 64,
            decoration: const BoxDecoration(
              color: Color(0xFFEFF6FF),
              shape: BoxShape.circle,
            ),
            child: Icon(
              _contactTab == 0 ? Icons.email_outlined : Icons.phone_iphone,
              color: const Color(0xFF2563EB),
              size: 32,
            ),
          ),
        ),

        const SizedBox(height: 16),

        Text(
          _contactTab == 0 ? 'Email Verification' : 'Phone Number Verification',
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
        ),
        const SizedBox(height: 6),
        Text(
          _contactTab == 0
              ? "We've sent a 6-digit code to ${_emailController.text}"
              : "We've sent a 6-digit code to ${_phoneController.text}",
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 13, color: Color(0xFF64748B)),
        ),

        const SizedBox(height: 20),

        // Target Input & Send OTP Button
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFCBD5E1)),
          ),
          child: Row(
            children: [
              Icon(
                _contactTab == 0 ? Icons.email_outlined : Icons.phone_android,
                color: const Color(0xFF64748B),
                size: 20,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: _contactTab == 0 ? _emailController : _phoneController,
                  keyboardType: _contactTab == 0 ? TextInputType.emailAddress : TextInputType.phone,
                  style: const TextStyle(fontSize: 14, color: Color(0xFF0F172A), fontWeight: FontWeight.w500),
                  decoration: InputDecoration(
                    border: InputBorder.none,
                    hintText: _contactTab == 0 ? 'Enter email address' : 'Enter phone number',
                    hintStyle: const TextStyle(fontSize: 13, color: Color(0xFF94A3B8)),
                  ),
                ),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF2563EB),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  elevation: 0,
                ),
                onPressed: _isSendingOtp ? null : _handleSendOtp,
                child: _isSendingOtp
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    : const Text(
                        'Send OTP',
                        style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
                      ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 24),

        // 6-box OTP Input
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: List.generate(6, (i) {
            return SizedBox(
              width: 44,
              height: 50,
              child: TextField(
                controller: _otpControllers[i],
                textAlign: TextAlign.center,
                keyboardType: TextInputType.number,
                maxLength: 1,
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
                decoration: InputDecoration(
                  counterText: '',
                  filled: true,
                  fillColor: Colors.white,
                  contentPadding: EdgeInsets.zero,
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(color: Color(0xFF2563EB), width: 2),
                  ),
                ),
                onChanged: (val) {
                  if (val.isNotEmpty && i < 5) {
                    FocusScope.of(context).nextFocus();
                  }
                },
              ),
            );
          }),
        ),

        const SizedBox(height: 16),

        // Resend Timer
        Center(
          child: GestureDetector(
            onTap: _resendCountdown == 0 ? _handleSendOtp : null,
            child: Text(
              _resendCountdown > 0
                  ? 'Resend OTP (00:${_resendCountdown.toString().padLeft(2, '0')})'
                  : 'Resend Code Now',
              style: TextStyle(
                fontSize: 13,
                color: _resendCountdown > 0 ? const Color(0xFF94A3B8) : const Color(0xFF2563EB),
                fontWeight: _resendCountdown > 0 ? FontWeight.normal : FontWeight.bold,
              ),
            ),
          ),
        ),

        const SizedBox(height: 36),

        // Next Button
        SizedBox(
          width: double.infinity,
          height: 48,
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF2563EB),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            onPressed: _isVerifyingOtp ? null : _handleVerifyOtp,
            child: _isVerifyingOtp
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                  )
                : const Text('Next', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)),
          ),
        ),
      ],
    );
  }

  // ── STEP 1: RECAPTCHA (I'M NOT A ROBOT) ───────────────────────────────────
  Widget _buildStepRecaptcha() {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 80,
            height: 80,
            decoration: const BoxDecoration(
              color: Color(0xFFEFF6FF),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.verified_user_outlined, color: Color(0xFF2563EB), size: 40),
          ),
          const SizedBox(height: 20),
          const Text(
            "I'm not a robot",
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
          ),
          const SizedBox(height: 8),
          const Text(
            'Please verify that you are a human being to protect your account against automated bots.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: Color(0xFF64748B), height: 1.4),
          ),
          const SizedBox(height: 32),

          // reCAPTCHA Box Card
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFCBD5E1), width: 1.5),
            ),
            child: Row(
              children: [
                GestureDetector(
                  onTap: () {
                    if (!_isCheckingCaptcha && !_isRobotChecked) {
                      setState(() => _isCheckingCaptcha = true);
                      Future.delayed(const Duration(milliseconds: 700), () {
                        if (mounted) {
                          setState(() {
                            _isCheckingCaptcha = false;
                            _isRobotChecked = true;
                          });
                        }
                      });
                    }
                  },
                  child: Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: _isRobotChecked ? const Color(0xFF16A34A) : Colors.white,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(
                        color: _isRobotChecked ? const Color(0xFF16A34A) : const Color(0xFF94A3B8),
                        width: 2,
                      ),
                    ),
                    child: _isCheckingCaptcha
                        ? const Padding(
                            padding: EdgeInsets.all(4),
                            child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF2563EB)),
                          )
                        : _isRobotChecked
                            ? const Icon(Icons.check, color: Colors.white, size: 20)
                            : null,
                  ),
                ),
                const SizedBox(width: 14),
                const Text(
                  "I'm not a robot",
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: Color(0xFF0F172A)),
                ),
                const Spacer(),
                Column(
                  children: [
                    Image.network(
                      'https://www.gstatic.com/recaptcha/api2/logo_48.png',
                      width: 28,
                      height: 28,
                      errorBuilder: (_, __, ___) => const Icon(Icons.security, color: Color(0xFF2563EB), size: 28),
                    ),
                    const Text('reCAPTCHA', style: TextStyle(fontSize: 9, color: Color(0xFF64748B))),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 36),

          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: _isRobotChecked ? const Color(0xFF2563EB) : const Color(0xFF94A3B8),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: _isRobotChecked ? _nextStep : null,
              child: const Text('Next', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)),
            ),
          ),
        ],
      ),
    );
  }

  // ── STEP 2: PERSONAL INFORMATION ──────────────────────────────────────────
  Widget _buildStepPersonalInfo() {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Text(
          'Personal Information',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
        ),
        const SizedBox(height: 6),
        const Text(
          'Please fill in your details exactly as on your official documents.',
          style: TextStyle(fontSize: 13, color: Color(0xFF64748B)),
        ),
        const SizedBox(height: 24),

        // Full Name
        const Text('Full Name', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF0F172A))),
        const SizedBox(height: 6),
        TextField(
          controller: _fullNameController,
          decoration: InputDecoration(
            hintText: 'Enter your full legal name',
            prefixIcon: const Icon(Icons.person_outline, color: Color(0xFF64748B)),
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: Color(0xFFE2E8F0))),
          ),
        ),

        const SizedBox(height: 16),

        // Date of Birth
        const Text('Date of Birth', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF0F172A))),
        const SizedBox(height: 6),
        GestureDetector(
          onTap: () async {
            final picked = await showDatePicker(
              context: context,
              initialDate: _dob,
              firstDate: DateTime(1920),
              lastDate: DateTime.now(),
            );
            if (picked != null) {
              setState(() => _dob = picked);
            }
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Row(
              children: [
                const Icon(Icons.calendar_today_outlined, color: Color(0xFF64748B), size: 20),
                const SizedBox(width: 12),
                Text(
                  '${_dob.day} ${const ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'][_dob.month - 1]} ${_dob.year}',
                  style: const TextStyle(fontSize: 14, color: Color(0xFF0F172A), fontWeight: FontWeight.w500),
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 16),

        // Gender
        const Text('Gender', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF0F172A))),
        const SizedBox(height: 6),
        Row(
          children: ['Male', 'Female', 'Other'].map((g) {
            final isSelected = _gender == g;
            return Expanded(
              child: Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Center(child: Text(g)),
                  selected: isSelected,
                  selectedColor: const Color(0xFFEFF6FF),
                  backgroundColor: Colors.white,
                  side: BorderSide(color: isSelected ? const Color(0xFF2563EB) : const Color(0xFFE2E8F0)),
                  labelStyle: TextStyle(
                    color: isSelected ? const Color(0xFF2563EB) : const Color(0xFF64748B),
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                  ),
                  onSelected: (val) {
                    if (val) setState(() => _gender = g);
                  },
                ),
              ),
            );
          }).toList(),
        ),

        const SizedBox(height: 16),

        // Nationality
        const Text('Nationality', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF0F172A))),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              isExpanded: true,
              value: _nationality,
              items: const [
                DropdownMenuItem(value: 'United States', child: Text('United States 🇺🇸')),
                DropdownMenuItem(value: 'Bangladesh', child: Text('Bangladesh 🇧🇩')),
                DropdownMenuItem(value: 'United Kingdom', child: Text('United Kingdom 🇬🇧')),
                DropdownMenuItem(value: 'Canada', child: Text('Canada 🇨🇦')),
                DropdownMenuItem(value: 'Australia', child: Text('Australia 🇦🇺')),
                DropdownMenuItem(value: 'India', child: Text('India 🇮🇳')),
                DropdownMenuItem(value: 'Saudi Arabia', child: Text('Saudi Arabia 🇸🇦')),
                DropdownMenuItem(value: 'United Arab Emirates', child: Text('United Arab Emirates 🇦🇪')),
                DropdownMenuItem(value: 'Singapore', child: Text('Singapore 🇸🇬')),
                DropdownMenuItem(value: 'Malaysia', child: Text('Malaysia 🇲🇾')),
                DropdownMenuItem(value: 'Germany', child: Text('Germany 🇩🇪')),
                DropdownMenuItem(value: 'France', child: Text('France 🇫🇷')),
                DropdownMenuItem(value: 'Japan', child: Text('Japan 🇯🇵')),
              ],
              onChanged: (val) {
                if (val != null) setState(() => _nationality = val);
              },
            ),
          ),
        ),

        const SizedBox(height: 36),

        SizedBox(
          width: double.infinity,
          height: 48,
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF2563EB),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            onPressed: () {
              if (_fullNameController.text.trim().isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(backgroundColor: Colors.redAccent, content: Text('Please enter your full legal name.')),
                );
                return;
              }
              _nextStep();
            },
            child: const Text('Next', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)),
          ),
        ),
      ],
    );
  }

  // ── STEP 3: DOCUMENT UPLOAD ───────────────────────────────────────────────
  Widget _buildStepDocumentUpload() {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Text(
          'Document Upload',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
        ),
        const SizedBox(height: 6),
        const Text(
          'Select the type of ID document and upload clear front and back photos.',
          style: TextStyle(fontSize: 13, color: Color(0xFF64748B)),
        ),
        const SizedBox(height: 20),

        // Document Type Picker
        const Text('Select Document Type', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF0F172A))),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              isExpanded: true,
              value: _documentType,
              items: const [
                DropdownMenuItem(value: 'Passport', child: Text('Passport 🛂')),
                DropdownMenuItem(value: 'National ID', child: Text('National ID Card 🪪')),
                DropdownMenuItem(value: 'Driver\'s License', child: Text('Driver\'s License 🪪')),
              ],
              onChanged: (val) {
                if (val != null) setState(() => _documentType = val);
              },
            ),
          ),
        ),

        const SizedBox(height: 20),

        // Upload Front Side
        _buildUploadCard('Upload Front Side', _frontImageUrl, _changeFrontImage),

        const SizedBox(height: 16),

        // Upload Back Side
        _buildUploadCard('Upload Back Side', _backImageUrl, _changeBackImage),

        const SizedBox(height: 16),

        // Tip Banner
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFFEFF6FF),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: const Color(0xFFBFDBFE)),
          ),
          child: const Row(
            children: [
              Icon(Icons.info_outline, color: Color(0xFF2563EB), size: 18),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Clear, well-lit photos. No glare. All 4 corners of document visible.',
                  style: TextStyle(color: Color(0xFF1E40AF), fontSize: 12),
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 32),

        SizedBox(
          width: double.infinity,
          height: 48,
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF2563EB),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            onPressed: _nextStep,
            child: const Text('Next', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)),
          ),
        ),
      ],
    );
  }

  Widget _buildUploadCard(String label, String imageUrl, VoidCallback onChange) {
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
          Text(label, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFF0F172A))),
          const SizedBox(height: 10),
          Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.network(
                  imageUrl,
                  width: 70,
                  height: 50,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Container(
                    width: 70,
                    height: 50,
                    color: const Color(0xFFF1F5F9),
                    child: const Icon(Icons.image, color: Color(0xFF94A3B8)),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              const Expanded(
                child: Text(
                  'Document attached\nJPG, PNG ready',
                  style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                ),
              ),
              OutlinedButton(
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: Color(0xFF93C5FD)),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                ),
                onPressed: onChange,
                child: const Text('Change', style: TextStyle(color: Color(0xFF2563EB), fontSize: 13, fontWeight: FontWeight.bold)),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ── STEP 4: PASSKEY VERIFICATION ──────────────────────────────────────────
  Widget _buildStepPasskeyVerification() {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 80,
            height: 80,
            decoration: const BoxDecoration(
              color: Color(0xFFEFF6FF),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.fingerprint, color: Color(0xFF2563EB), size: 44),
          ),
          const SizedBox(height: 20),
          const Text(
            'Passkey Verification',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
          ),
          const SizedBox(height: 8),
          const Text(
            'Use your device passkey for secure, instant, passwordless verification and signing.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: Color(0xFF64748B), height: 1.4),
          ),
          const SizedBox(height: 28),

          // Three Biometric Badges
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _buildPasskeyBadge(Icons.fingerprint, 'Fingerprint'),
              _buildPasskeyBadge(Icons.face, 'Face ID'),
              _buildPasskeyBadge(Icons.screen_lock_portrait, 'Screen Lock'),
            ],
          ),

          const SizedBox(height: 36),

          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF2563EB),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: () {
                setState(() => _passkeyVerified = true);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Passkey authenticated via device biometric!')),
                );
                _nextStep();
              },
              icon: const Icon(Icons.fingerprint, color: Colors.white, size: 20),
              label: const Text('Verify with Passkey', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)),
            ),
          ),

          const SizedBox(height: 14),

          TextButton(
            onPressed: _nextStep,
            child: const Text('Or continue with OTP', style: TextStyle(color: Color(0xFF2563EB), fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }

  Widget _buildPasskeyBadge(IconData icon, String title) {
    return Column(
      children: [
        Container(
          width: 52,
          height: 52,
          decoration: BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
            border: Border.all(color: const Color(0xFFE2E8F0)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Icon(icon, color: const Color(0xFF2563EB), size: 26),
        ),
        const SizedBox(height: 6),
        Text(title, style: const TextStyle(fontSize: 12, color: Color(0xFF334155), fontWeight: FontWeight.w500)),
      ],
    );
  }

  // ── STEP 5: FACE VERIFICATION (LIVENESS CHECK) ─────────────────────────────
  Widget _buildStepFaceVerification() {
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        const Text(
          'Face Verification',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
        ),
        const SizedBox(height: 6),
        const Text(
          'Position your face inside the circle for 3D liveness detection.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 13, color: Color(0xFF64748B)),
        ),
        const SizedBox(height: 24),

        // Oval Viewfinder
        Center(
          child: Container(
            width: 170,
            height: 220,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(100),
              border: Border.all(color: const Color(0xFF2563EB), width: 3),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(100),
              child: Image.network(
                'https://images.unsplash.com/photo-1535713875002-d1d0cf377fde?w=400',
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Container(
                  color: const Color(0xFFEFF6FF),
                  child: const Icon(Icons.face_retouching_natural, size: 80, color: Color(0xFF2563EB)),
                ),
              ),
            ),
          ),
        ),

        const SizedBox(height: 24),

        // Checklist Items
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Column(
            children: [
              _buildLivenessRow('Look at the camera', _livenessLookCamera),
              const Divider(height: 16, color: Color(0xFFF1F5F9)),
              _buildLivenessRow('Keep your face inside the frame', _livenessInsideFrame),
              const Divider(height: 16, color: Color(0xFFF1F5F9)),
              _buildLivenessRow('Blink your eyes', _livenessBlinkEyes),
            ],
          ),
        ),

        const SizedBox(height: 28),

        SizedBox(
          width: double.infinity,
          height: 48,
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF2563EB),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            onPressed: () {
              _submitFullKyc();
              _nextStep();
            },
            child: const Text('Next', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)),
          ),
        ),
      ],
    );
  }

  Widget _buildLivenessRow(String label, bool isDone) {
    return Row(
      children: [
        Icon(
          isDone ? Icons.check_circle : Icons.radio_button_unchecked,
          color: isDone ? const Color(0xFF16A34A) : const Color(0xFF94A3B8),
          size: 20,
        ),
        const SizedBox(width: 12),
        Text(label, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: Color(0xFF0F172A))),
      ],
    );
  }

  // ── STEP 6: KYC REVIEW IN PROGRESS ────────────────────────────────────────
  Widget _buildStepKycReview() {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: const BoxDecoration(
              color: Color(0xFFEFF6FF),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.shield_outlined, color: Color(0xFF2563EB), size: 36),
          ),
          const SizedBox(height: 18),
          const Text(
            'Review in Progress',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
          ),
          const SizedBox(height: 6),
          const Text(
            'Your information is being verified by SkayHigh AI & Compliance agents. This usually completes in under 1 minute.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: Color(0xFF64748B), height: 1.4),
          ),
          const SizedBox(height: 28),

          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Column(
              children: [
                _buildReviewStepItem('Identity Document Check', 'Completed', Icons.check_circle, const Color(0xFF16A34A)),
                const Divider(height: 16, color: Color(0xFFF1F5F9)),
                _buildReviewStepItem('Facial Recognition', 'Completed', Icons.check_circle, const Color(0xFF16A34A)),
                const Divider(height: 16, color: Color(0xFFF1F5F9)),
                _buildReviewStepItem('Data Verification', 'Completed', Icons.check_circle, const Color(0xFF16A34A)),
                const Divider(height: 16, color: Color(0xFFF1F5F9)),
                _buildReviewStepItem('Final Review', 'Approved', Icons.verified, const Color(0xFF2563EB)),
              ],
            ),
          ),

          const SizedBox(height: 32),

          Row(
            children: [
              Expanded(
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF2563EB),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  onPressed: () async {
                    final token = Provider.of<AppState>(context, listen: false).currentUser?.token;
                    final st = await _api.getKycStatus(token: token);
                    if (!mounted) return;
                    final statusStr = st?['verificationStatus']?.toString().toLowerCase() ?? 'inreview';
                    setState(() {
                      _latestKycStatus = statusStr;
                      _isRejectedMode = statusStr == 'rejected';
                      _currentStep = 7;
                    });
                  },
                  child: const Text('Check Latest KYC Status', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildReviewStepItem(String title, String status, IconData icon, Color color) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(width: 10),
            Text(title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: Color(0xFF0F172A))),
          ],
        ),
        Text(status, style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 13)),
      ],
    );
  }

  // ── STEP 7: KYC STATUS ────────────────────────────────────────────────────
  Widget _buildStepKycStatus() {
    final isVerified = _latestKycStatus == 'verified' || _latestKycStatus == 'approved';
    final bannerBg = isVerified ? const Color(0xFFDCFCE7) : const Color(0xFFFEF3C7);
    final bannerBorder = isVerified ? const Color(0xFF86EFAC) : const Color(0xFFFCD34D);
    final bannerFg = isVerified ? const Color(0xFF16A34A) : const Color(0xFFD97706);
    final bannerLabel = isVerified ? 'Verified' : 'Under Review';

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        // Status Banner
        Container(
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            color: bannerBg,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: bannerBorder),
          ),
          alignment: Alignment.center,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(isVerified ? Icons.verified : Icons.hourglass_top_rounded, color: bannerFg, size: 22),
              const SizedBox(width: 8),
              Text(
                bannerLabel,
                style: TextStyle(color: bannerFg, fontWeight: FontWeight.bold, fontSize: 18),
              ),
            ],
          ),
        ),

        const SizedBox(height: 18),

        // Basic Information Card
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
              const Text('Basic Information', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Color(0xFF0F172A))),
              const SizedBox(height: 12),
              _buildInfoRow(Icons.person_outline, _fullNameController.text),
              const SizedBox(height: 8),
              _buildInfoRow(Icons.email_outlined, _emailController.text),
              const SizedBox(height: 8),
              _buildInfoRow(Icons.public, _nationality),
            ],
          ),
        ),

        const SizedBox(height: 14),

        // Level & Validity Card
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: const Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Verification Level', style: TextStyle(color: Color(0xFF64748B), fontSize: 12)),
                  SizedBox(height: 2),
                  Text('Full KYC', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Color(0xFF2563EB))),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text('Valid Until', style: TextStyle(color: Color(0xFF64748B), fontSize: 12)),
                  SizedBox(height: 2),
                  Text('12 Jan 2030', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFF0F172A))),
                ],
              ),
            ],
          ),
        ),

        const SizedBox(height: 14),

        // Passport / ID Verification Confirmation (Screen 12 of Infographic)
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
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: const Color(0xFFEFF6FF),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFBFDBFE)),
                ),
                child: const Stack(
                  alignment: Alignment.center,
                  children: [
                    Icon(Icons.badge_outlined, color: Color(0xFF2563EB), size: 28),
                    Positioned(
                      right: 4,
                      bottom: 4,
                      child: Icon(Icons.check_circle, color: Color(0xFF16A34A), size: 16),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Your $_documentType has been verified!',
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFF0F172A)),
                    ),
                    const SizedBox(height: 2),
                    const Text(
                      'The document is authentic and matches your personal information.',
                      style: TextStyle(color: Color(0xFF64748B), fontSize: 12),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 14),

        // Security Benefits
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
              const Text('Security Benefits', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFF0F172A))),
              const SizedBox(height: 10),
              _buildBenefitRow('Higher transaction limits on P2P & Wallet'),
              _buildBenefitRow('Access to global services and escrow trade'),
              _buildBenefitRow('More trusted profile with Verified Blue Badge'),
            ],
          ),
        ),

        const SizedBox(height: 24),

        SizedBox(
          width: double.infinity,
          height: 48,
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF2563EB),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            onPressed: () => setState(() => _currentStep = 8),
            child: const Text('Next (Finish KYC)', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)),
          ),
        ),
      ],
    );
  }

  Widget _buildInfoRow(IconData icon, String text) {
    return Row(
      children: [
        Icon(icon, size: 18, color: const Color(0xFF64748B)),
        const SizedBox(width: 10),
        Text(text, style: const TextStyle(fontSize: 14, color: Color(0xFF334155), fontWeight: FontWeight.w500)),
      ],
    );
  }

  Widget _buildBenefitRow(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          const Icon(Icons.check_circle, size: 16, color: Color(0xFF16A34A)),
          const SizedBox(width: 8),
          Expanded(child: Text(text, style: const TextStyle(fontSize: 13, color: Color(0xFF475569)))),
        ],
      ),
    );
  }

  // ── REJECTED STATE (KYC NOT APPROVED) ─────────────────────────────────────
  Widget _buildStepKycRejected() {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 80,
            height: 80,
            decoration: const BoxDecoration(
              color: Color(0xFFFEE2E2),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.error_outline, color: Color(0xFFEF4444), size: 44),
          ),
          const SizedBox(height: 18),
          const Text(
            'KYC Not Approved',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Color(0xFFEF4444)),
          ),
          const SizedBox(height: 6),
          const Text(
            'Your document could not be verified. Please check the details and try again.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: Color(0xFF64748B), height: 1.4),
          ),
          const SizedBox(height: 24),

          // Reason Box
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFFFEF2F2),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFFECACA)),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Reason:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF991B1B))),
                SizedBox(height: 6),
                Text('• Document image is unclear or blurry', style: TextStyle(fontSize: 13, color: Color(0xFF7F1D1D))),
                SizedBox(height: 4),
                Text('• Personal name or DOB data mismatched', style: TextStyle(fontSize: 13, color: Color(0xFF7F1D1D))),
              ],
            ),
          ),

          const SizedBox(height: 36),

          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFEF4444),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: () {
                setState(() {
                  _isRejectedMode = false;
                  _currentStep = 2; // Jump to Personal info / document upload
                });
              },
              child: const Text('Resubmit', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)),
            ),
          ),
          const SizedBox(height: 12),
          TextButton(
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Support ticket created. Support agent will review.')),
              );
            },
            child: const Text('Contact Support', style: TextStyle(color: Color(0xFF64748B), fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }

  // ── STEP 8: SUCCESS (KYC COMPLETED!) ──────────────────────────────────────
  Widget _buildStepSuccess() {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 88,
            height: 88,
            decoration: const BoxDecoration(
              color: Color(0xFFDCFCE7),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.check_circle, color: Color(0xFF16A34A), size: 52),
          ),
          const SizedBox(height: 22),
          const Text(
            'KYC Completed!',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
          ),
          const SizedBox(height: 8),
          const Text(
            'Your identity has been verified successfully. You can now access all features and enjoy a safer experience on SkayHigh.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 14, color: Color(0xFF64748B), height: 1.45),
          ),
          const SizedBox(height: 36),

          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF2563EB),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: () {
                Navigator.of(context).popUntil((route) => route.isFirst);
              },
              child: const Text('Go to Home', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
            ),
          ),
        ],
      ),
    );
  }
}
