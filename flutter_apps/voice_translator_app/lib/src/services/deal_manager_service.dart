import 'package:flutter/foundation.dart';
import '../models.dart';
import '../models/deal_models.dart';
import '../api_client.dart';

class DealManagerService extends ChangeNotifier {
  static final DealManagerService _instance = DealManagerService._internal();
  factory DealManagerService() => _instance;
  DealManagerService._internal();

  double _escrowLockedBalance = 0.0;
  double _availableBalance = 0.0;
  double _totalEarned = 0.0;
  bool _isSyncing = false;
  bool get isSyncing => _isSyncing;

  double get escrowLockedBalance => _escrowLockedBalance;
  double get availableBalance => _availableBalance;
  double get totalEarned => _totalEarned;

  final List<SecureDeal> _deals = [];
  List<SecureDeal> get deals => List.unmodifiable(_deals);

  final List<DealTransaction> _transactions = [];
  List<DealTransaction> get transactions => List.unmodifiable(_transactions);

  final List<DealPostItem> _marketplacePosts = [];
  List<DealPostItem> get marketplacePosts => List.unmodifiable(_marketplacePosts);

  void _seedInitialData() {
    _deals.addAll([
      SecureDeal(
        id: 'deal-101',
        dealCode: 'SD-84291',
        title: 'Flutter Super-App UI & Video Player Integration',
        description: 'Design and integrate custom video player with PiP, background audio, and filter camera.',
        category: 'Mobile App Development',
        userRole: DealRole.seller,
        counterpartyName: 'Rahat Chowdhury (Client)',
        counterpartyAvatar: '',
        amount: 25000.0,
        status: DealStatus.inProgress,
        createdAt: DateTime.now().subtract(const Duration(days: 2)),
        deadline: DateTime.now().add(const Duration(days: 5)),
      ),
      SecureDeal(
        id: 'deal-102',
        dealCode: 'SD-99120',
        title: 'Cosmic Galaxy Branding & 3D Assets',
        description: 'Provide 3D orbital rings and icon packs for the Nexora ecosystem.',
        category: 'Graphics & Design',
        userRole: DealRole.buyer,
        counterpartyName: 'Farhan Kabir (Designer)',
        counterpartyAvatar: '',
        amount: 10000.0,
        status: DealStatus.escrowFunded,
        createdAt: DateTime.now().subtract(const Duration(days: 4)),
        deadline: DateTime.now().add(const Duration(days: 2)),
      ),
      SecureDeal(
        id: 'deal-103',
        dealCode: 'SD-77145',
        title: 'Backend SQL Server Database Optimization',
        description: 'Tuning stored procedures and foreign key indexes for live tracking.',
        category: 'Database Architecture',
        userRole: DealRole.seller,
        counterpartyName: 'Zynex Technology Ltd',
        counterpartyAvatar: '',
        amount: 30000.0,
        status: DealStatus.completed,
        createdAt: DateTime.now().subtract(const Duration(days: 14)),
        deadline: DateTime.now().subtract(const Duration(days: 3)),
        deliveryProofUrl: 'https://github.com/zynexbd/live_tracking',
        deliveryNotes: 'All 99 migration changes and indexes verified with zero deadlocks.',
      ),
    ]);

    _transactions.addAll([
      DealTransaction(
        id: 'tx-1',
        dealId: 'deal-103',
        title: 'Payment Released - Backend SQL Server Optimization',
        amount: 30000.0,
        type: 'payment_released',
        timestamp: DateTime.now().subtract(const Duration(days: 3)),
      ),
      DealTransaction(
        id: 'tx-2',
        dealId: 'deal-102',
        title: 'Escrow Locked - Cosmic Galaxy Branding',
        amount: -10000.0,
        type: 'escrow_lock',
        timestamp: DateTime.now().subtract(const Duration(days: 4)),
      ),
      DealTransaction(
        id: 'tx-3',
        dealId: 'deal-101',
        title: 'Escrow Funded by Buyer - Flutter Super-App',
        amount: 25000.0,
        type: 'escrow_lock',
        timestamp: DateTime.now().subtract(const Duration(days: 2)),
      ),
    ]);

    _marketplacePosts.addAll([
      DealPostItem(
        id: 'post-1',
        title: 'Need Expert Flutter Developer for WebRTC Calling App',
        authorName: 'Karim Ullah',
        authorAvatar: '',
        category: 'Mobile Dev',
        budget: 45000.0,
        description: 'Looking for a senior developer to integrate WebRTC audio/video call with translation.',
        proposalsCount: 8,
        postedAt: DateTime.now().subtract(const Duration(hours: 3)),
      ),
      DealPostItem(
        id: 'post-2',
        title: 'Full-Stack .NET 8 Web API & SignalR Developer Needed',
        authorName: 'Apex IT Solutions',
        authorAvatar: '',
        category: 'Backend Dev',
        budget: 60000.0,
        description: 'Require high throughput SignalR hub for real-time messaging with MSSQL Dapper.',
        proposalsCount: 14,
        postedAt: DateTime.now().subtract(const Duration(hours: 6)),
      ),
      DealPostItem(
        id: 'post-3',
        title: 'Cyberpunk UI/UX Design for Web3 Marketplace',
        authorName: 'Nusrat Studio',
        authorAvatar: '',
        category: 'UI/UX Design',
        budget: 20000.0,
        description: 'Figma prototype with glassmorphism dark theme and micro-animations.',
        proposalsCount: 5,
        postedAt: DateTime.now().subtract(const Duration(days: 1)),
      ),
    ]);
  }

  void addMarketplacePost(DealPostItem post) {
    _marketplacePosts.insert(0, post);
    notifyListeners();
  }

  SecureDeal createDeal({
    required String title,
    required String description,
    required String category,
    required DealRole role,
    required double amount,
    required String counterpartyName,
    required int daysDuration,
  }) {
    final newDeal = SecureDeal(
      id: 'deal-${DateTime.now().millisecondsSinceEpoch}',
      dealCode: 'SD-${(10000 + _deals.length * 1111)}',
      title: title,
      description: description,
      category: category,
      userRole: role,
      counterpartyName: counterpartyName,
      counterpartyAvatar: '',
      amount: amount,
      status: DealStatus.created,
      createdAt: DateTime.now(),
      deadline: DateTime.now().add(Duration(days: daysDuration)),
    );

    _deals.insert(0, newDeal);
    notifyListeners();
    return newDeal;
  }

  bool fundEscrow(String dealId, String paymentMethod) {
    final idx = _deals.indexWhere((d) => d.id == dealId);
    if (idx == -1) return false;

    _deals[idx].status = DealStatus.escrowFunded;
    _escrowLockedBalance += _deals[idx].amount;

    _transactions.insert(
      0,
      DealTransaction(
        id: 'tx-${DateTime.now().millisecondsSinceEpoch}',
        dealId: dealId,
        title: 'Escrow Locked via $paymentMethod: ${_deals[idx].title}',
        amount: -_deals[idx].amount,
        type: 'escrow_lock',
        timestamp: DateTime.now(),
      ),
    );

    notifyListeners();
    return true;
  }

  bool startWork(String dealId) {
    final idx = _deals.indexWhere((d) => d.id == dealId);
    if (idx == -1) return false;
    _deals[idx].status = DealStatus.inProgress;
    notifyListeners();
    return true;
  }

  bool submitDelivery(String dealId, {required String proofUrl, required String notes}) {
    final idx = _deals.indexWhere((d) => d.id == dealId);
    if (idx == -1) return false;

    final deal = _deals[idx];
    _deals[idx] = SecureDeal(
      id: deal.id,
      dealCode: deal.dealCode,
      title: deal.title,
      description: deal.description,
      category: deal.category,
      userRole: deal.userRole,
      counterpartyName: deal.counterpartyName,
      counterpartyAvatar: deal.counterpartyAvatar,
      amount: deal.amount,
      currency: deal.currency,
      status: DealStatus.delivered,
      createdAt: deal.createdAt,
      deadline: deal.deadline,
      deliveryProofUrl: proofUrl,
      deliveryNotes: notes,
    );

    notifyListeners();
    return true;
  }

  bool approveAndRelease(String dealId) {
    final idx = _deals.indexWhere((d) => d.id == dealId);
    if (idx == -1) return false;

    final deal = _deals[idx];
    deal.status = DealStatus.completed;

    if (_escrowLockedBalance >= deal.amount) {
      _escrowLockedBalance -= deal.amount;
    }
    _availableBalance += deal.amount;
    _totalEarned += deal.amount;

    _transactions.insert(
      0,
      DealTransaction(
        id: 'tx-${DateTime.now().millisecondsSinceEpoch}',
        dealId: dealId,
        title: 'Payment Released to Seller: ${deal.title}',
        amount: deal.amount,
        type: 'payment_released',
        timestamp: DateTime.now(),
      ),
    );

    notifyListeners();
    return true;
  }

  bool openDispute(String dealId, String reason) {
    final idx = _deals.indexWhere((d) => d.id == dealId);
    if (idx == -1) return false;

    final deal = _deals[idx];
    _deals[idx] = SecureDeal(
      id: deal.id,
      dealCode: deal.dealCode,
      title: deal.title,
      description: deal.description,
      category: deal.category,
      userRole: deal.userRole,
      counterpartyName: deal.counterpartyName,
      counterpartyAvatar: deal.counterpartyAvatar,
      amount: deal.amount,
      currency: deal.currency,
      status: DealStatus.disputed,
      createdAt: deal.createdAt,
      deadline: deal.deadline,
      deliveryProofUrl: deal.deliveryProofUrl,
      deliveryNotes: deal.deliveryNotes,
      disputeReason: reason,
    );

    notifyListeners();
    return true;
  }

  SecureDeal? connectDealByCode(String code) {
    final clean = code.trim().toUpperCase();
    final match = _deals.firstWhere(
      (d) => d.dealCode.toUpperCase() == clean,
      orElse: () => SecureDeal(
        id: 'deal-${DateTime.now().millisecondsSinceEpoch}',
        dealCode: clean,
        title: 'Connected Deal: $clean',
        description: 'Deal imported via Secure Deal invitation code.',
        category: 'Direct Contract',
        userRole: DealRole.seller,
        counterpartyName: 'Partner User',
        counterpartyAvatar: '',
        amount: 15000.0,
        status: DealStatus.created,
        createdAt: DateTime.now(),
        deadline: DateTime.now().add(const Duration(days: 7)),
      ),
    );

    if (!_deals.any((d) => d.dealCode == match.dealCode)) {
      _deals.insert(0, match);
    }
    notifyListeners();
    return match;
  }

  Future<void> syncWithBackend({String? token}) async {
    if (token != null && token.startsWith('demo-')) return;
    if (_isSyncing) return;
    _isSyncing = true;
    try {
      final api = ApiClient();
      final results = await Future.wait([
        api.fetchExchangeWallet(token: token),
        (token != null && token.isNotEmpty)
            ? api.fetchMyDeals(token)
            : Future<Map<String, dynamic>?>.value(null),
        api.fetchDealGigs(token: token),
      ]);
      final wallet = results[0] as ExchangeWalletModel?;
      final myDealsPayload = results[1] as Map<String, dynamic>?;
      final gigsList = results[2] as List<Map<String, dynamic>>;

      if (wallet != null) {
        _availableBalance = wallet.availableBalance;
        _escrowLockedBalance = wallet.pendingBalance;
        _totalEarned = wallet.totalBalance;
      }
      if (myDealsPayload != null) {
        final rawDeals = (myDealsPayload['deals'] as List<dynamic>?) ?? const [];
        final rawTx = (myDealsPayload['transactions'] as List<dynamic>?) ?? const [];
        _deals
          ..clear()
          ..addAll(rawDeals.whereType<Map>().map((e) => SecureDeal.fromJson(Map<String, dynamic>.from(e))));
        _transactions
          ..clear()
          ..addAll(rawTx.whereType<Map>().map((e) => DealTransaction.fromJson(Map<String, dynamic>.from(e))));
      }
      if (gigsList.isNotEmpty) {
        _marketplacePosts
          ..clear()
          ..addAll(gigsList.map(DealPostItem.fromJson));
      } else if (_marketplacePosts.isEmpty) {
        _seedInitialData();
      }
      notifyListeners();
    } catch (e) {
      debugPrint('DealManagerService sync error: $e');
    } finally {
      _isSyncing = false;
    }
  }

  Future<SecureDeal?> createDealAsync({
    required String token,
    required String title,
    required String description,
    required String category,
    required DealRole role,
    required double amount,
    required String counterpartyName,
    required int daysDuration,
    String currency = 'BDT',
  }) async {
    final created = await ApiClient().createSecureDeal(
      token,
      title: title,
      description: description,
      category: category,
      userRole: role == DealRole.seller ? 'Seller' : 'Buyer',
      amount: amount,
      currency: currency,
      counterpartyName: counterpartyName,
      deadline: DateTime.now().add(Duration(days: daysDuration)),
    );
    if (created != null) {
      final model = SecureDeal.fromJson(created);
      _deals.insert(0, model);
      notifyListeners();
      return model;
    }
    return null;
  }

  Future<SecureDeal?> connectDealByCodeAsync(String token, String code) async {
    final res = await ApiClient().connectDealByCode(token, code);
    if (res != null) {
      final model = SecureDeal.fromJson(res);
      _deals.removeWhere((d) => d.id == model.id || d.dealCode == model.dealCode);
      _deals.insert(0, model);
      notifyListeners();
      return model;
    }
    return null;
  }

  Future<bool> transitionDealAsync(
    String token,
    String dealId,
    String action, {
    Map<String, dynamic>? body,
  }) async {
    final updated = await ApiClient().transitionDeal(token, dealId, action, body: body);
    if (updated != null) {
      await syncWithBackend(token: token);
      return true;
    }
    return false;
  }

  Future<bool> topUpWalletAsync({
    required String token,
    required double amountUsd,
    required String method,
  }) async {
    final updated = await ApiClient().topUpExchangeWallet(
      amountUsd: amountUsd,
      paymentMethod: method,
      token: token,
    );
    if (updated != null) {
      _availableBalance = updated.availableBalance;
      _escrowLockedBalance = updated.pendingBalance;
      _totalEarned = updated.totalBalance;
      notifyListeners();
      await syncWithBackend(token: token);
      return true;
    }
    return false;
  }

  Future<bool> withdrawFundsAsync({
    required String token,
    required double amountUsd,
    required String method,
    required String accountNumber,
  }) async {
    final updated = await ApiClient().withdrawExchangeWallet(
      amountUsd: amountUsd,
      payoutMethod: method,
      accountNumber: accountNumber,
      token: token,
    );
    if (updated != null) {
      _availableBalance = updated.availableBalance;
      _escrowLockedBalance = updated.pendingBalance;
      _totalEarned = updated.totalBalance;
      notifyListeners();
      await syncWithBackend(token: token);
      return true;
    }
    return false;
  }

  void topUpWallet({required double amount, required String method, String? reference, String? token}) {
    if (amount <= 0) return;
    _availableBalance += amount;
    _transactions.insert(
      0,
      DealTransaction(
        id: 'tx-${DateTime.now().millisecondsSinceEpoch}',
        dealId: 'wallet-topup',
        title: 'Wallet Top-up via $method ${reference != null && reference.isNotEmpty ? "($reference)" : ""}',
        amount: amount,
        type: 'deposit',
        timestamp: DateTime.now(),
      ),
    );
    notifyListeners();

    try {
      ApiClient().topUpExchangeWallet(amountUsd: amount, paymentMethod: method, token: token);
    } catch (_) {}
  }

  bool withdrawFunds({required double amount, required String method, required String accountNumber, String? token}) {
    if (amount <= 0 || amount > _availableBalance) return false;
    _availableBalance -= amount;
    _transactions.insert(
      0,
      DealTransaction(
        id: 'tx-${DateTime.now().millisecondsSinceEpoch}',
        dealId: 'wallet-withdraw',
        title: 'Withdrawal to $method ($accountNumber)',
        amount: -amount,
        type: 'withdrawal',
        timestamp: DateTime.now(),
      ),
    );
    notifyListeners();

    try {
      ApiClient().withdrawExchangeWallet(amountUsd: amount, payoutMethod: method, accountNumber: accountNumber, token: token);
    } catch (_) {}

    return true;
  }
}
