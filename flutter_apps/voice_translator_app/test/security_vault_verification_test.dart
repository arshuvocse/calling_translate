import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:voice_translator_app/src/screens/settings/security_audit_dashboard_screen.dart';
import 'package:voice_translator_app/src/services/app_security_vault.dart';
import 'package:voice_translator_app/src/services/device_security_guard.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('AppSecurityVault & Military-Grade Encryption Tests', () {
    late AppSecurityVault vault;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      vault = AppSecurityVault();
      await vault.initialize();
    });

    test('Encrypts and decrypts sensitive data with authenticated integrity', () {
      const sensitiveData = 'user_private_key_0x8F9aC21094892408bcfA321049';
      final cipherText = vault.encryptString(sensitiveData);

      expect(cipherText, isNotEmpty);
      expect(cipherText, isNot(equals(sensitiveData)));

      final decrypted = vault.decryptString(cipherText);
      expect(decrypted, equals(sensitiveData));
    });

    test('Rejects tampered ciphertext immediately to prevent manipulation attacks', () {
      const sensitiveData = 'wallet_withdrawal_amount=5000.00';
      final cipherText = vault.encryptString(sensitiveData);

      // Tamper one character in the base64 ciphertext
      final tampered = cipherText.replaceRange(10, 11, cipherText[10] == 'A' ? 'B' : 'A');
      final decrypted = vault.decryptString(tampered);

      // Must fail to decrypt due to failed HMAC-SHA256 authentication tag
      expect(decrypted, isEmpty);
    });

    test('Generates and verifies cryptographic HMAC-SHA256 transaction signatures', () {
      final now = DateTime.now().millisecondsSinceEpoch;
      final idempotencyKey = vault.generateIdempotencyKey();

      final signature = vault.signFinancialTransaction(
        userId: 'user-778',
        action: 'WITHDRAW_ESCROW',
        amount: 250.00,
        idempotencyKey: idempotencyKey,
        timestampMs: now,
      );

      expect(signature, isNotEmpty);
      expect(signature.length, equals(64)); // 32-byte hex hash

      // Verify authentic transaction
      final isValid = vault.verifyTransactionSignature(
        userId: 'user-778',
        action: 'WITHDRAW_ESCROW',
        amount: 250.00,
        idempotencyKey: idempotencyKey,
        timestampMs: now,
        signature: signature,
      );
      expect(isValid, isTrue);

      // Tampered amount (e.g. attacker changes $250.00 to $25000.00)
      final isTamperedValid = vault.verifyTransactionSignature(
        userId: 'user-778',
        action: 'WITHDRAW_ESCROW',
        amount: 25000.00, // Attacker manipulated amount!
        idempotencyKey: idempotencyKey,
        timestampMs: now,
        signature: signature,
      );
      expect(isTamperedValid, isFalse);

      // Replay attack (timestamp is 5 minutes old)
      final isReplayValid = vault.verifyTransactionSignature(
        userId: 'user-778',
        action: 'WITHDRAW_ESCROW',
        amount: 250.00,
        idempotencyKey: idempotencyKey,
        timestampMs: now - 300000, // 5 mins ago
        signature: signature,
      );
      expect(isReplayValid, isFalse);
    });

    test('Emergency Panic Lock activates and clears correctly', () async {
      await vault.resetEmergencyLock();
      expect(vault.isEmergencyLocked, isFalse);

      await vault.triggerEmergencyLock();
      expect(vault.isEmergencyLocked, isTrue);

      await vault.resetEmergencyLock();
      expect(vault.isEmergencyLocked, isFalse);
    });
  });

  group('DeviceSecurityGuard Audit Tests', () {
    test('Runs security scan and verifies baseline environment integrity', () async {
      final guard = DeviceSecurityGuard();
      final report = await guard.runSecurityAudit();

      expect(report.securityScore, greaterThanOrEqualTo(60.0));
      expect(report.passedChecks, isNotEmpty);
      expect(report.passedChecks.any((c) => c.contains('AES-256')), isTrue);
    });
  });

  group('SecurityAuditDashboardScreen Widget Tests', () {
    testWidgets('Renders defense shields, score banner, and panic control button', (tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(
        const MaterialApp(
          home: SecurityAuditDashboardScreen(),
        ),
      );
      await tester.pumpAndSettle();

      // Top banner
      expect(find.text('Security & Anti-Hack Armor'), findsOneWidget);
      expect(find.text('MILITARY-GRADE DEFENSE ACTIVE'), findsOneWidget);
      expect(find.textContaining('Security Health:'), findsOneWidget);

      // Defense layers
      expect(find.text('AES-256-GCM Data-at-Rest Encryption'), findsOneWidget);
      expect(find.text('Anti-Reentrancy & Atomic Concurrency Guard'), findsOneWidget);
      expect(find.text('Cryptographic Transaction Signatures'), findsOneWidget);
      expect(find.text('WhatsApp-Style Biometric Vault'), findsOneWidget);

      // Emergency control
      expect(find.text('Activate Emergency Panic Lock'), findsOneWidget);

      // Tap panic lock
      await tester.tap(find.text('Activate Emergency Panic Lock'));
      await tester.pumpAndSettle();

      expect(find.text('EMERGENCY LOCK ACTIVE'), findsOneWidget);
      expect(find.text('Restore Security Vault'), findsOneWidget);
    });
  });
}
