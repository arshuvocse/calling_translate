enum DealRole { buyer, seller }

enum DealStatus {
  created,
  escrowFunded,
  inProgress,
  delivered,
  completed,
  disputed,
  cancelled,
}

extension DealStatusX on DealStatus {
  String get label {
    switch (this) {
      case DealStatus.created:
        return 'Created';
      case DealStatus.escrowFunded:
        return 'Escrow Funded';
      case DealStatus.inProgress:
        return 'In Progress';
      case DealStatus.delivered:
        return 'Delivered';
      case DealStatus.completed:
        return 'Completed';
      case DealStatus.disputed:
        return 'In Dispute';
      case DealStatus.cancelled:
        return 'Cancelled';
    }
  }

  String get bnLabel {
    switch (this) {
      case DealStatus.created:
        return 'ডিল তৈরি হয়েছে';
      case DealStatus.escrowFunded:
        return 'এসক্রো ফান্ড জমা';
      case DealStatus.inProgress:
        return 'কাজ চলছে';
      case DealStatus.delivered:
        return 'ডেলিভারি জমা';
      case DealStatus.completed:
        return 'সম্পন্ন ও রিলিজড';
      case DealStatus.disputed:
        return 'বিরোধ মীমাংসা';
      case DealStatus.cancelled:
        return 'বাতিল';
    }
  }
}

class SecureDeal {
  final String id;
  final String dealCode;
  final String title;
  final String description;
  final String category;
  final DealRole userRole;
  final String counterpartyName;
  final String counterpartyAvatar;
  final double amount;
  final String currency;
  DealStatus status;
  final DateTime createdAt;
  final DateTime deadline;
  final String? deliveryProofUrl;
  final String? deliveryNotes;
  final String? disputeReason;

  SecureDeal({
    required this.id,
    required this.dealCode,
    required this.title,
    required this.description,
    required this.category,
    required this.userRole,
    required this.counterpartyName,
    required this.counterpartyAvatar,
    required this.amount,
    this.currency = 'BDT',
    required this.status,
    required this.createdAt,
    required this.deadline,
    this.deliveryProofUrl,
    this.deliveryNotes,
    this.disputeReason,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'dealCode': dealCode,
    'title': title,
    'description': description,
    'category': category,
    'userRole': userRole.name,
    'counterpartyName': counterpartyName,
    'counterpartyAvatar': counterpartyAvatar,
    'amount': amount,
    'currency': currency,
    'status': status.name,
    'createdAt': createdAt.toIso8601String(),
    'deadline': deadline.toIso8601String(),
    'deliveryProofUrl': deliveryProofUrl,
    'deliveryNotes': deliveryNotes,
    'disputeReason': disputeReason,
  };

  factory SecureDeal.fromJson(Map<String, dynamic> json) => SecureDeal(
    id: json['id'] as String,
    dealCode: json['dealCode'] as String? ?? 'DEAL-9988',
    title: json['title'] as String,
    description: json['description'] as String? ?? '',
    category: json['category'] as String? ?? 'General',
    userRole: (json['userRole'] as String?) == 'seller' ? DealRole.seller : DealRole.buyer,
    counterpartyName: json['counterpartyName'] as String? ?? 'Counterparty',
    counterpartyAvatar: json['counterpartyAvatar'] as String? ?? 'https://i.pravatar.cc/150?img=12',
    amount: (json['amount'] as num).toDouble(),
    currency: json['currency'] as String? ?? 'BDT',
    status: DealStatus.values.firstWhere(
      (s) => s.name == json['status'],
      orElse: () => DealStatus.created,
    ),
    createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ?? DateTime.now(),
    deadline: DateTime.tryParse(json['deadline'] as String? ?? '') ?? DateTime.now().add(const Duration(days: 7)),
    deliveryProofUrl: json['deliveryProofUrl'] as String?,
    deliveryNotes: json['deliveryNotes'] as String?,
    disputeReason: json['disputeReason'] as String?,
  );
}

class DealTransaction {
  final String id;
  final String dealId;
  final String title;
  final double amount;
  final String type; // 'deposit', 'escrow_lock', 'payment_released', 'refund'
  final DateTime timestamp;

  DealTransaction({
    required this.id,
    required this.dealId,
    required this.title,
    required this.amount,
    required this.type,
    required this.timestamp,
  });
}

class DealPostItem {
  final String id;
  final String title;
  final String authorName;
  final String authorAvatar;
  final String category;
  final double budget;
  final String description;
  final int proposalsCount;
  final DateTime postedAt;

  DealPostItem({
    required this.id,
    required this.title,
    required this.authorName,
    required this.authorAvatar,
    required this.category,
    required this.budget,
    required this.description,
    required this.proposalsCount,
    required this.postedAt,
  });
}
