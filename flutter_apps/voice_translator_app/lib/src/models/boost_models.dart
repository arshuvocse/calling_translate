class BoostCampaignModel {
  final String id;
  final String postId;
  final String userId;
  final double budgetUsd;
  final int durationDays;
  final int estimatedReachMin;
  final int estimatedReachMax;
  final String targetLocation;
  final int targetRadiusKm;
  final int targetAgeMin;
  final int targetAgeMax;
  final String targetGender;
  final String targetLanguages;
  final String? targetInterests;
  final String paymentMethod;
  final String paymentStatus;
  final String campaignStatus;
  final int currentReach;
  final int currentImpressions;
  final int currentEngagement;
  final int currentClicks;
  final double spentUsd;
  final String? postTitle;
  final String? postImageUrl;
  final DateTime createdAt;
  final DateTime? approvedAt;
  final DateTime? expiresAt;

  BoostCampaignModel({
    required this.id,
    required this.postId,
    required this.userId,
    required this.budgetUsd,
    required this.durationDays,
    required this.estimatedReachMin,
    required this.estimatedReachMax,
    required this.targetLocation,
    required this.targetRadiusKm,
    required this.targetAgeMin,
    required this.targetAgeMax,
    required this.targetGender,
    required this.targetLanguages,
    this.targetInterests,
    required this.paymentMethod,
    required this.paymentStatus,
    required this.campaignStatus,
    required this.currentReach,
    required this.currentImpressions,
    required this.currentEngagement,
    required this.currentClicks,
    required this.spentUsd,
    this.postTitle,
    this.postImageUrl,
    required this.createdAt,
    this.approvedAt,
    this.expiresAt,
  });

  factory BoostCampaignModel.fromJson(Map<String, dynamic> json) {
    return BoostCampaignModel(
      id: json['id']?.toString() ?? '',
      postId: json['postId']?.toString() ?? '',
      userId: json['userId']?.toString() ?? '',
      budgetUsd: (json['budgetUsd'] as num?)?.toDouble() ?? 5.0,
      durationDays: (json['durationDays'] as num?)?.toInt() ?? 5,
      estimatedReachMin: (json['estimatedReachMin'] as num?)?.toInt() ?? 2000,
      estimatedReachMax: (json['estimatedReachMax'] as num?)?.toInt() ?? 6000,
      targetLocation: json['targetLocation']?.toString() ?? 'Dhaka, Bangladesh',
      targetRadiusKm: (json['targetRadiusKm'] as num?)?.toInt() ?? 10,
      targetAgeMin: (json['targetAgeMin'] as num?)?.toInt() ?? 18,
      targetAgeMax: (json['targetAgeMax'] as num?)?.toInt() ?? 45,
      targetGender: json['targetGender']?.toString() ?? 'All',
      targetLanguages: json['targetLanguages']?.toString() ?? 'English, Bengali',
      targetInterests: json['targetInterests']?.toString(),
      paymentMethod: json['paymentMethod']?.toString() ?? 'Wallet',
      paymentStatus: json['paymentStatus']?.toString() ?? 'Completed',
      campaignStatus: json['campaignStatus']?.toString() ?? 'Active',
      currentReach: (json['currentReach'] as num?)?.toInt() ?? 0,
      currentImpressions: (json['currentImpressions'] as num?)?.toInt() ?? 0,
      currentEngagement: (json['currentEngagement'] as num?)?.toInt() ?? 0,
      currentClicks: (json['currentClicks'] as num?)?.toInt() ?? 0,
      spentUsd: (json['spentUsd'] as num?)?.toDouble() ?? 0.0,
      postTitle: json['postTitle']?.toString(),
      postImageUrl: json['postImageUrl']?.toString(),
      createdAt: json['createdAt'] != null ? DateTime.tryParse(json['createdAt'].toString()) ?? DateTime.now() : DateTime.now(),
      approvedAt: json['approvedAt'] != null ? DateTime.tryParse(json['approvedAt'].toString()) : null,
      expiresAt: json['expiresAt'] != null ? DateTime.tryParse(json['expiresAt'].toString()) : null,
    );
  }
}

class BoostWalletModel {
  final String userId;
  final double balanceUsd;
  final double balanceBdt;
  final double totalDepositedUsd;
  final double totalSpentUsd;
  final String currency;
  final List<BoostTransactionModel> transactions;

  BoostWalletModel({
    required this.userId,
    required this.balanceUsd,
    required this.balanceBdt,
    required this.totalDepositedUsd,
    required this.totalSpentUsd,
    required this.currency,
    required this.transactions,
  });

  factory BoostWalletModel.fromJson(Map<String, dynamic> json) {
    final list = json['transactions'] as List<dynamic>? ?? [];
    return BoostWalletModel(
      userId: json['userId']?.toString() ?? '',
      balanceUsd: (json['balanceUsd'] as num?)?.toDouble() ?? 12.50,
      balanceBdt: (json['balanceBdt'] as num?)?.toDouble() ?? 1500.00,
      totalDepositedUsd: (json['totalDepositedUsd'] as num?)?.toDouble() ?? 25.00,
      totalSpentUsd: (json['totalSpentUsd'] as num?)?.toDouble() ?? 12.50,
      currency: json['currency']?.toString() ?? 'USD',
      transactions: list.map((x) => BoostTransactionModel.fromJson(x as Map<String, dynamic>)).toList(),
    );
  }
}

class BoostTransactionModel {
  final String id;
  final String userId;
  final String transactionType; // TopUp, AdSpend, Refund, Withdraw
  final double amountUsd;
  final String paymentMethod;
  final String referenceId;
  final String status;
  final String description;
  final DateTime createdAt;

  BoostTransactionModel({
    required this.id,
    required this.userId,
    required this.transactionType,
    required this.amountUsd,
    required this.paymentMethod,
    required this.referenceId,
    required this.status,
    required this.description,
    required this.createdAt,
  });

  factory BoostTransactionModel.fromJson(Map<String, dynamic> json) {
    return BoostTransactionModel(
      id: json['id']?.toString() ?? '',
      userId: json['userId']?.toString() ?? '',
      transactionType: json['transactionType']?.toString() ?? 'TopUp',
      amountUsd: (json['amountUsd'] as num?)?.toDouble() ?? 0.0,
      paymentMethod: json['paymentMethod']?.toString() ?? 'PayPal',
      referenceId: json['referenceId']?.toString() ?? '',
      status: json['status']?.toString() ?? 'Completed',
      description: json['description']?.toString() ?? '',
      createdAt: json['createdAt'] != null ? DateTime.tryParse(json['createdAt'].toString()) ?? DateTime.now() : DateTime.now(),
    );
  }
}

class BoostEstimatesModel {
  final double budgetUsd;
  final int durationDays;
  final double approxBdt;
  final int minReach;
  final int maxReach;
  final int audienceSize;
  final int recommendedRadiusKm;
  final String note;

  BoostEstimatesModel({
    required this.budgetUsd,
    required this.durationDays,
    required this.approxBdt,
    required this.minReach,
    required this.maxReach,
    required this.audienceSize,
    required this.recommendedRadiusKm,
    required this.note,
  });

  factory BoostEstimatesModel.fromJson(Map<String, dynamic> json) {
    return BoostEstimatesModel(
      budgetUsd: (json['budgetUsd'] as num?)?.toDouble() ?? 5.0,
      durationDays: (json['durationDays'] as num?)?.toInt() ?? 5,
      approxBdt: (json['approxBdt'] as num?)?.toDouble() ?? 600.0,
      minReach: (json['minReach'] as num?)?.toInt() ?? 2000,
      maxReach: (json['maxReach'] as num?)?.toInt() ?? 6000,
      audienceSize: (json['audienceSize'] as num?)?.toInt() ?? 5000,
      recommendedRadiusKm: (json['recommendedRadiusKm'] as num?)?.toInt() ?? 10,
      note: json['note']?.toString() ?? '',
    );
  }
}

class BoostAnalyticsModel {
  final String campaignId;
  final String postId;
  final String? postTitle;
  final String campaignStatus;
  final double budgetUsd;
  final double spentUsd;
  final int reach;
  final int impressions;
  final int engagement;
  final int clicks;
  final double ctrPercent;
  final double costPerResultUsd;
  final String targetLocation;
  final int targetRadiusKm;
  final String targetGender;
  final String targetAgeRange;
  final String algorithmStatus;
  final List<BoostDailyMetricModel> dailyTrends;

  BoostAnalyticsModel({
    required this.campaignId,
    required this.postId,
    this.postTitle,
    required this.campaignStatus,
    required this.budgetUsd,
    required this.spentUsd,
    required this.reach,
    required this.impressions,
    required this.engagement,
    required this.clicks,
    required this.ctrPercent,
    required this.costPerResultUsd,
    required this.targetLocation,
    required this.targetRadiusKm,
    required this.targetGender,
    required this.targetAgeRange,
    required this.algorithmStatus,
    required this.dailyTrends,
  });

  factory BoostAnalyticsModel.fromJson(Map<String, dynamic> json) {
    final list = json['dailyTrends'] as List<dynamic>? ?? [];
    return BoostAnalyticsModel(
      campaignId: json['campaignId']?.toString() ?? '',
      postId: json['postId']?.toString() ?? '',
      postTitle: json['postTitle']?.toString(),
      campaignStatus: json['campaignStatus']?.toString() ?? 'Active',
      budgetUsd: (json['budgetUsd'] as num?)?.toDouble() ?? 5.0,
      spentUsd: (json['spentUsd'] as num?)?.toDouble() ?? 0.0,
      reach: (json['reach'] as num?)?.toInt() ?? 0,
      impressions: (json['impressions'] as num?)?.toInt() ?? 0,
      engagement: (json['engagement'] as num?)?.toInt() ?? 0,
      clicks: (json['clicks'] as num?)?.toInt() ?? 0,
      ctrPercent: (json['ctrPercent'] as num?)?.toDouble() ?? 0.0,
      costPerResultUsd: (json['costPerResultUsd'] as num?)?.toDouble() ?? 0.0,
      targetLocation: json['targetLocation']?.toString() ?? 'Dhaka, Bangladesh',
      targetRadiusKm: (json['targetRadiusKm'] as num?)?.toInt() ?? 10,
      targetGender: json['targetGender']?.toString() ?? 'All',
      targetAgeRange: json['targetAgeRange']?.toString() ?? '18 - 45',
      algorithmStatus: json['algorithmStatus']?.toString() ?? 'Active',
      dailyTrends: list.map((x) => BoostDailyMetricModel.fromJson(x as Map<String, dynamic>)).toList(),
    );
  }
}

class BoostDailyMetricModel {
  final String date;
  final int reach;
  final int impressions;
  final int engagement;
  final int clicks;

  BoostDailyMetricModel({
    required this.date,
    required this.reach,
    required this.impressions,
    required this.engagement,
    required this.clicks,
  });

  factory BoostDailyMetricModel.fromJson(Map<String, dynamic> json) {
    return BoostDailyMetricModel(
      date: json['date']?.toString() ?? '',
      reach: (json['reach'] as num?)?.toInt() ?? 0,
      impressions: (json['impressions'] as num?)?.toInt() ?? 0,
      engagement: (json['engagement'] as num?)?.toInt() ?? 0,
      clicks: (json['clicks'] as num?)?.toInt() ?? 0,
    );
  }
}

