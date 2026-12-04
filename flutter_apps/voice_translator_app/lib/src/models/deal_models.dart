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

  String get bnLabel => label;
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

  factory SecureDeal.fromJson(Map<String, dynamic> json) {
    final rawStatus = (json['status'] ?? 'Created').toString().toLowerCase().replaceAll('_', '').replaceAll(' ', '');
    final parsedStatus = DealStatus.values.firstWhere(
      (s) => s.name.toLowerCase() == rawStatus,
      orElse: () => DealStatus.created,
    );
    return SecureDeal(
      id: json['id']?.toString() ?? '',
      dealCode: json['dealCode']?.toString() ?? 'SD-0000',
      title: json['title']?.toString() ?? 'Untitled Deal',
      description: json['description']?.toString() ?? '',
      category: json['category']?.toString() ?? 'General',
      userRole: (json['userRole']?.toString().toLowerCase() == 'seller') ? DealRole.seller : DealRole.buyer,
      counterpartyName: json['counterpartyName']?.toString() ?? 'Counterparty',
      counterpartyAvatar: json['counterpartyAvatar']?.toString() ?? '',
      amount: (json['amount'] as num?)?.toDouble() ?? 0.0,
      currency: json['currency']?.toString() ?? 'BDT',
      status: parsedStatus,
      createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? '') ?? DateTime.now(),
      deadline: DateTime.tryParse(json['deadline']?.toString() ?? '') ?? DateTime.now().add(const Duration(days: 7)),
      deliveryProofUrl: json['deliveryProofUrl']?.toString(),
      deliveryNotes: json['deliveryNotes']?.toString(),
      disputeReason: json['disputeReason']?.toString(),
    );
  }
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

  factory DealTransaction.fromJson(Map<String, dynamic> json) => DealTransaction(
    id: json['id']?.toString() ?? '',
    dealId: json['dealId']?.toString() ?? '',
    title: json['title']?.toString() ?? '',
    amount: (json['amount'] as num?)?.toDouble() ?? 0.0,
    type: json['type']?.toString() ?? 'escrow_lock',
    timestamp: DateTime.tryParse(json['timestamp']?.toString() ?? json['createdAt']?.toString() ?? '') ?? DateTime.now(),
  );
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

  factory DealPostItem.fromJson(Map<String, dynamic> json) => DealPostItem(
    id: json['id']?.toString() ?? '',
    title: json['title']?.toString() ?? '',
    authorName: json['authorName']?.toString() ?? 'Client',
    authorAvatar: json['authorAvatar']?.toString() ?? '',
    category: json['category']?.toString() ?? 'General',
    budget: (json['budget'] as num?)?.toDouble() ?? 0.0,
    description: json['description']?.toString() ?? '',
    proposalsCount: (json['proposalsCount'] as num?)?.toInt() ?? 0,
    postedAt: DateTime.tryParse(json['postedAt']?.toString() ?? json['createdAt']?.toString() ?? '') ?? DateTime.now(),
  );
}
