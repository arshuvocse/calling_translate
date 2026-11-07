import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:voice_translator_app/src/api_client.dart';
import 'package:voice_translator_app/src/services/deal_manager_service.dart';

void main() {
  group('Dynamic API & Database End-to-End Tests with MockClient', () {
    late http.Client mockClient;

    setUp(() {
      mockClient = MockClient((request) async {
        final path = request.url.path;

        if (path.contains('/api/feed/stories')) {
          if (request.method == 'GET') {
            return http.Response(jsonEncode([
              {
                'id': 'story-dyn-1',
                'authorId': '11111111-2222-3333-4444-555555555555',
                'authorName': 'Tanvir Ahmed',
                'authorAvatar': 'https://i.pravatar.cc/150?img=33',
                'mediaUrl': 'https://images.unsplash.com/photo-1517841905240-472988babdf9?w=800',
                'mediaType': 'image',
                'musicTitle': 'Tum Hi Ho',
                'musicArtist': 'Arijit Singh',
                'caption': 'Sunset vibes 🌅',
                'durationSeconds': 5,
                'viewsCount': 230,
                'createdAt': DateTime.now().toIso8601String(),
                'expiresAt': DateTime.now().add(const Duration(hours: 24)).toIso8601String(),
              }
            ]), 200, headers: {'content-type': 'application/json'});
          } else {
            return http.Response(jsonEncode({
              'id': 'story-dyn-new',
              'authorId': '11111111-2222-3333-4444-555555555555',
              'authorName': 'You',
              'mediaUrl': 'https://images.unsplash.com/photo-1506744038136-46273834b3fb?w=800',
              'mediaType': 'image',
              'musicTitle': 'Shape of You',
              'musicArtist': 'Ed Sheeran',
              'caption': 'New Story Published!',
              'durationSeconds': 5,
              'viewsCount': 0,
              'createdAt': DateTime.now().toIso8601String(),
              'expiresAt': DateTime.now().add(const Duration(hours: 24)).toIso8601String(),
            }), 200, headers: {'content-type': 'application/json'});
          }
        } else if (path.contains('/api/feed/notes')) {
          if (request.method == 'GET') {
            return http.Response(jsonEncode([
              {
                'id': 'note-dyn-1',
                'userId': '11111111-2222-3333-4444-555555555555',
                'userName': 'Sarah Jenkins',
                'userAvatar': 'https://i.pravatar.cc/150?img=12',
                'noteText': 'Coding late night 💻☕',
                'emojiTag': '☕',
                'createdAt': DateTime.now().toIso8601String(),
                'expiresAt': DateTime.now().add(const Duration(hours: 24)).toIso8601String(),
              }
            ]), 200, headers: {'content-type': 'application/json'});
          } else {
            return http.Response(jsonEncode({
              'id': 'note-dyn-new',
              'userId': '11111111-2222-3333-4444-555555555555',
              'userName': 'Sarah Jenkins',
              'noteText': 'Gym time! 💪',
              'emojiTag': '💪',
              'createdAt': DateTime.now().toIso8601String(),
              'expiresAt': DateTime.now().add(const Duration(hours: 24)).toIso8601String(),
            }), 200, headers: {'content-type': 'application/json'});
          }
        } else if (path.contains('/api/social/subscribe') && path.contains('/bell')) {
          if (request.method == 'POST') {
            final bodyJson = jsonDecode(request.body) as Map<String, dynamic>;
            return http.Response(jsonEncode({
              'channelId': 'chan-101',
              'bellPreference': bodyJson['bellPreference'] ?? 'ALL',
            }), 200, headers: {'content-type': 'application/json'});
          } else {
            return http.Response(jsonEncode({
              'channelId': 'chan-101',
              'isSubscribed': true,
              'bellPreference': 'ALL',
            }), 200, headers: {'content-type': 'application/json'});
          }
        } else if (path.contains('/api/exchange/wallet/topup')) {
          return http.Response(jsonEncode({
            'exchangeId': 'EX-882194',
            'totalBalance': 1500.0,
            'availableBalance': 1200.0,
            'pendingBalance': 200.0,
            'rewardBalance': 100.0,
          }), 200, headers: {'content-type': 'application/json'});
        } else if (path.contains('/api/exchange/wallet/withdraw')) {
          return http.Response(jsonEncode({
            'exchangeId': 'EX-882194',
            'totalBalance': 1400.0,
            'availableBalance': 1100.0,
            'pendingBalance': 200.0,
            'rewardBalance': 100.0,
          }), 200, headers: {'content-type': 'application/json'});
        } else if (path.contains('/api/exchange/wallet')) {
          return http.Response(jsonEncode({
            'exchangeId': 'EX-882194',
            'totalBalance': 1250.0,
            'availableBalance': 1000.0,
            'pendingBalance': 150.0,
            'rewardBalance': 100.0,
          }), 200, headers: {'content-type': 'application/json'});
        } else if (path.contains('/api/exchange/agents')) {
          return http.Response(jsonEncode([
            {
              'id': 'agent-101',
              'agentCode': 'AG-BD-1028',
              'displayName': 'Ariyan Global Exchange',
              'countryCode': 'BD',
              'currency': 'BDT',
              'tier': 'Verified Elite',
              'rating': 99.8,
              'totalOrders': 1428,
              'successRate': 99.8,
              'availableLiquidityBdt': 500000.0,
              'pricePerUsdtBdt': 122.15,
              'supportedMethods': ['Bkash', 'Nagad', 'Rocket', 'Bank'],
            }
          ]), 200, headers: {'content-type': 'application/json'});
        } else if (path.contains('/api/boost/wallet')) {
          return http.Response(jsonEncode({
            'userId': '11111111-2222-3333-4444-555555555555',
            'balanceUsd': 25.50,
            'totalDepositedUsd': 50.00,
            'totalSpentUsd': 24.50,
            'currency': 'USD',
            'recentTransactions': [],
          }), 200, headers: {'content-type': 'application/json'});
        } else if (path.contains('/api/kyc/status')) {
          return http.Response(jsonEncode({
            'id': 'kyc-991',
            'userId': '11111111-2222-3333-4444-555555555555',
            'fullName': 'John Smith',
            'verificationStatus': 'Verified',
            'verificationLevel': 'Full KYC',
            'documentType': 'Passport',
            'hasPasskey': true,
            'phoneVerified': true,
            'emailVerified': true,
            'isHumanVerified': true,
            'logs': [],
          }), 200, headers: {'content-type': 'application/json'});
        }

        return http.Response('{}', 200, headers: {'content-type': 'application/json'});
      });
    });

    test('1. Stories API: fetchStories & createStory work dynamically with API', () async {
      await http.runWithClient(() async {
        final client = ApiClient();
        final stories = await client.fetchStories();
        expect(stories.isNotEmpty, isTrue);
        expect(stories.first.authorName, equals('Tanvir Ahmed'));
        expect(stories.first.musicTitle, equals('Tum Hi Ho'));

        final created = await client.createStory(
          mediaUrl: 'https://images.unsplash.com/photo-1506744038136-46273834b3fb?w=800',
          musicTitle: 'Shape of You',
          musicArtist: 'Ed Sheeran',
          caption: 'New Story Published!',
        );
        expect(created, isNotNull);
        expect(created!.musicTitle, equals('Shape of You'));
      }, () => mockClient);
    });

    test('2. User Notes API: fetchUserNotes & setUserNote sync 24h thought notes dynamically', () async {
      await http.runWithClient(() async {
        final client = ApiClient();
        final notes = await client.fetchUserNotes();
        expect(notes.isNotEmpty, isTrue);
        expect(notes.first.noteText, contains('Coding late night'));

        final updated = await client.setUserNote(noteText: 'Gym time! 💪', emojiTag: '💪');
        expect(updated, isNotNull);
        expect(updated!.noteText, equals('Gym time! 💪'));
      }, () => mockClient);
    });

    test('3. YouTube Bell Notification API: setBellPreference & getBellPreference sync preferences', () async {
      await http.runWithClient(() async {
        final client = ApiClient();
        final ok = await client.setBellPreference(channelId: 'chan-101', bellPreference: 'ALL');
        expect(ok, isTrue);

        final pref = await client.getBellPreference(channelId: 'chan-101');
        expect(pref, equals('ALL'));
      }, () => mockClient);
    });

    test('4. P2P Escrow API: fetchExchangeAgents returns dynamic agent list and bond data', () async {
      await http.runWithClient(() async {
        final client = ApiClient();
        final agents = await client.fetchExchangeAgents();
        expect(agents.isNotEmpty, isTrue);
        expect(agents.first.agentCode, equals('AG-BD-1028'));
        expect(agents.first.displayName, equals('Ariyan Global Exchange'));
        expect(agents.first.rating, equals(99.8));
      }, () => mockClient);
    });

    test('5. Escrow Deals Wallet API: DealManagerService syncs and performs topUp/withdraw', () async {
      await http.runWithClient(() async {
        final dealService = DealManagerService();
        await dealService.syncWithBackend();
        expect(dealService.availableBalance, equals(1000.0));
        expect(dealService.escrowLockedBalance, equals(150.0));

        dealService.topUpWallet(amount: 200.0, method: 'Card');
        expect(dealService.availableBalance, equals(1200.0));

        final withdrawSuccess = dealService.withdrawFunds(
          amount: 100.0,
          method: 'Bkash',
          accountNumber: '01711223344',
        );
        expect(withdrawSuccess, isTrue);
        expect(dealService.availableBalance, equals(1100.0));
      }, () => mockClient);
    });

    test('6. SkayHigh Boost System API: fetchBoostWallet retrieves live balance and ad spend', () async {
      await http.runWithClient(() async {
        final client = ApiClient();
        final wallet = await client.fetchBoostWallet();
        expect(wallet, isNotNull);
        expect(wallet!.balanceUsd, equals(25.50));
        expect(wallet.totalDepositedUsd, equals(50.00));
      }, () => mockClient);
    });

    test('7. International KYC System API: getKycStatus retrieves verification state and passkey', () async {
      await http.runWithClient(() async {
        final client = ApiClient();
        final kyc = await client.getKycStatus();
        expect(kyc, isNotNull);
        expect(kyc!['verificationStatus'], equals('Verified'));
        expect(kyc['verificationLevel'], equals('Full KYC'));
        expect(kyc['hasPasskey'], isTrue);
      }, () => mockClient);
    });
  });
}
