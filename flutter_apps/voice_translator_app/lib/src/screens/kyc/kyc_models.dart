class KycStatusModel {
  final String id;
  final String userId;
  final String fullName;
  final String email;
  final DateTime? dateOfBirth;
  final String gender;
  final String nationality;
  final String documentType;
  final String? documentNumber;
  final String? documentFrontUrl;
  final String? documentBackUrl;
  final String? faceSelfieUrl;
  final bool hasPasskey;
  final bool phoneVerified;
  final bool emailVerified;
  final bool isHumanVerified;
  final String verificationStatus; // Verified, InReview, Rejected, Pending
  final String verificationLevel; // Full KYC
  final String? rejectionReason;
  final DateTime? validUntil;
  final DateTime? submittedAt;
  final DateTime? reviewedAt;
  final List<String> securityBenefits;
  final List<KycHistoryItemModel> verificationHistory;

  KycStatusModel({
    required this.id,
    required this.userId,
    required this.fullName,
    required this.email,
    this.dateOfBirth,
    required this.gender,
    required this.nationality,
    required this.documentType,
    this.documentNumber,
    this.documentFrontUrl,
    this.documentBackUrl,
    this.faceSelfieUrl,
    required this.hasPasskey,
    required this.phoneVerified,
    required this.emailVerified,
    required this.isHumanVerified,
    required this.verificationStatus,
    required this.verificationLevel,
    this.rejectionReason,
    this.validUntil,
    this.submittedAt,
    this.reviewedAt,
    required this.securityBenefits,
    required this.verificationHistory,
  });

  bool get isVerified => verificationStatus.toLowerCase() == 'verified';
  bool get isInReview => verificationStatus.toLowerCase() == 'inreview';
  bool get isRejected => verificationStatus.toLowerCase() == 'rejected';

  factory KycStatusModel.fromJson(Map<String, dynamic> json) {
    return KycStatusModel(
      id: json['id']?.toString() ?? '',
      userId: json['userId']?.toString() ?? '',
      fullName: json['fullName']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      dateOfBirth: json['dateOfBirth'] != null ? DateTime.tryParse(json['dateOfBirth'].toString()) : null,
      gender: json['gender']?.toString() ?? '',
      nationality: json['nationality']?.toString() ?? '',
      documentType: json['documentType']?.toString() ?? 'Passport',
      documentNumber: json['documentNumber'],
      documentFrontUrl: json['documentFrontUrl'],
      documentBackUrl: json['documentBackUrl'],
      faceSelfieUrl: json['faceSelfieUrl'],
      hasPasskey: json['hasPasskey'] ?? false,
      phoneVerified: json['phoneVerified'] ?? false,
      emailVerified: json['emailVerified'] ?? false,
      isHumanVerified: json['isHumanVerified'] ?? false,
      verificationStatus: json['verificationStatus']?.toString() ?? 'NotStarted',
      verificationLevel: json['verificationLevel']?.toString() ?? 'Unverified',
      rejectionReason: json['rejectionReason'],
      validUntil: json['validUntil'] != null ? DateTime.tryParse(json['validUntil'].toString()) : null,
      submittedAt: json['submittedAt'] != null ? DateTime.tryParse(json['submittedAt'].toString()) : null,
      reviewedAt: json['reviewedAt'] != null ? DateTime.tryParse(json['reviewedAt'].toString()) : null,
      securityBenefits: (json['securityBenefits'] as List<dynamic>?)?.map((e) => e.toString()).toList() ?? [
        'Higher transaction limits',
        'Access to global P2P & escrow services',
        'More trusted verified profile badge',
      ],
      verificationHistory: (json['verificationHistory'] as List<dynamic>?)
              ?.map((e) => KycHistoryItemModel.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
    );
  }
}

class KycHistoryItemModel {
  final String id;
  final String stepName;
  final String status;
  final String? details;
  final DateTime completedAt;

  KycHistoryItemModel({
    required this.id,
    required this.stepName,
    required this.status,
    this.details,
    required this.completedAt,
  });

  bool get isCompleted => status.toLowerCase() == 'completed';

  factory KycHistoryItemModel.fromJson(Map<String, dynamic> json) {
    return KycHistoryItemModel(
      id: json['id']?.toString() ?? '',
      stepName: json['stepName'] ?? '',
      status: json['status'] ?? 'Completed',
      details: json['details'],
      completedAt: DateTime.tryParse(json['completedAt']?.toString() ?? '') ?? DateTime.now(),
    );
  }
}

