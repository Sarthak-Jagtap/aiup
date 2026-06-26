class CaseModel {
  final String id;
  final double? propertyValue;
  final String? location;
  final String status;
  final int progressPercent;
  final int currentStage;
  final ProfileDetails? profileDetails;
  final PropertyDetails? propertyDetails;
  final RiskAssessment? riskAssessment;
  final PremiumDetails? premiumDetails;
  final HistoryDetails? historyDetails;
  final FinalUnderwritingAnalysis? finalAnalysis;
  final OverrideDetails? overrideDetails;
  final InspectionDetails? inspectionDetails;

  CaseModel({
    required this.id,
    this.propertyValue,
    this.location,
    required this.status,
    required this.progressPercent,
    required this.currentStage,
    this.profileDetails,
    this.propertyDetails,
    this.riskAssessment,
    this.premiumDetails,
    this.historyDetails,
    this.finalAnalysis,
    this.overrideDetails,
    this.inspectionDetails,
  });

  factory CaseModel.fromJson(Map<String, dynamic> json) {
    return CaseModel(
      id: json['id'] ?? '',
      propertyValue: json['property_value'] != null ? (json['property_value'] as num).toDouble() : null,
      location: json['location'],
      status: json['status'] ?? 'Unknown',
      progressPercent: json['progress_percent'] ?? 0,
      currentStage: json['current_stage'] ?? 1,
      profileDetails: json['profile_details'] != null
          ? ProfileDetails.fromJson(json['profile_details'])
          : null,
      propertyDetails: json['property_details'] != null
          ? PropertyDetails.fromJson(json['property_details'])
          : null,
      riskAssessment: json['risk_assessment'] != null 
          ? RiskAssessment.fromJson(json['risk_assessment']) 
          : null,
      premiumDetails: json['premium_details'] != null 
          ? PremiumDetails.fromJson(json['premium_details']) 
          : null,
      historyDetails: json['history_details'] != null
          ? HistoryDetails.fromJson(json['history_details'])
          : null,
      finalAnalysis: json['final_analysis'] != null
          ? FinalUnderwritingAnalysis.fromJson(json['final_analysis'])
          : null,
      overrideDetails: json['override'] != null 
          ? OverrideDetails.fromJson(json['override']) 
          : null,
      inspectionDetails: json['inspection_details'] != null
          ? InspectionDetails.fromJson(json['inspection_details'])
          : null,
    );
  }
}

class InspectionMedia {
  final int? mediaId;
  final String? mediaType;
  final String? category;
  final String? filePath;
  final String? description;

  InspectionMedia({
    this.mediaId,
    this.mediaType,
    this.category,
    this.filePath,
    this.description,
  });

  factory InspectionMedia.fromJson(Map<String, dynamic> json) {
    return InspectionMedia(
      mediaId: json['media_id'],
      mediaType: json['media_type'],
      category: json['category'],
      filePath: json['file_path'],
      description: json['description'],
    );
  }
}

class InspectionDetails {
  final String? inspectionDate;
  final String? inspectorName;
  final String? inspectionType;
  final String? inspectionStatus;
  final String? overallPropertyCondition;
  final String? wallCondition;
  final String? roofCondition;
  final String? electricalCondition;
  final String? plumbingCondition;
  final bool fireHazardDetected;
  final bool waterLeakageDetected;
  final bool illegalModifications;
  final bool structuralDamageDetected;
  final bool highRiskMaterialDetected;
  final bool fireSafetyVerified;
  final bool cctvVerified;
  final bool smokeDetectorVerified;
  final bool securityVerified;
  final String? inspectionSummary;
  final String? riskObservations;
  final String? recommendedAction;
  final List<InspectionMedia> media;

  InspectionDetails({
    this.inspectionDate,
    this.inspectorName,
    this.inspectionType,
    this.inspectionStatus,
    this.overallPropertyCondition,
    this.wallCondition,
    this.roofCondition,
    this.electricalCondition,
    this.plumbingCondition,
    this.fireHazardDetected = false,
    this.waterLeakageDetected = false,
    this.illegalModifications = false,
    this.structuralDamageDetected = false,
    this.highRiskMaterialDetected = false,
    this.fireSafetyVerified = false,
    this.cctvVerified = false,
    this.smokeDetectorVerified = false,
    this.securityVerified = false,
    this.inspectionSummary,
    this.riskObservations,
    this.recommendedAction,
    this.media = const [],
  });

  factory InspectionDetails.fromJson(Map<String, dynamic> json) {
    var mediaList = json['media'] as List? ?? [];
    List<InspectionMedia> parsedMedia = mediaList.map((i) => InspectionMedia.fromJson(i)).toList();

    return InspectionDetails(
      inspectionDate: json['inspection_date'],
      inspectorName: json['inspector_name'],
      inspectionType: json['inspection_type'],
      inspectionStatus: json['inspection_status'],
      overallPropertyCondition: json['overall_property_condition'],
      wallCondition: json['wall_condition'],
      roofCondition: json['roof_condition'],
      electricalCondition: json['electrical_condition'],
      plumbingCondition: json['plumbing_condition'],
      fireHazardDetected: json['fire_hazard_detected'] ?? false,
      waterLeakageDetected: json['water_leakage_detected'] ?? false,
      illegalModifications: json['illegal_modifications'] ?? false,
      structuralDamageDetected: json['structural_damage_detected'] ?? false,
      highRiskMaterialDetected: json['high_risk_material_detected'] ?? false,
      fireSafetyVerified: json['fire_safety_verified'] ?? false,
      cctvVerified: json['cctv_verified'] ?? false,
      smokeDetectorVerified: json['smoke_detector_verified'] ?? false,
      securityVerified: json['security_verified'] ?? false,
      inspectionSummary: json['inspection_summary'],
      riskObservations: json['risk_observations'],
      recommendedAction: json['recommended_action'],
      media: parsedMedia,
    );
  }
}

class ProfileDetails {
  final String? fullName;
  final String? dob;
  final String? gender;
  final String? phoneNumber;
  final String? email;
  final String? idType;
  final String? idNumber;
  final String? addressLine1;
  final String? addressLine2;
  final String? city;
  final String? state;
  final String? pincode;
  final String? profileDocUrl;
  final String? addressDocUrl;

  ProfileDetails({
    this.fullName,
    this.dob,
    this.gender,
    this.phoneNumber,
    this.email,
    this.idType,
    this.idNumber,
    this.addressLine1,
    this.addressLine2,
    this.city,
    this.state,
    this.pincode,
    this.profileDocUrl,
    this.addressDocUrl,
  });

  factory ProfileDetails.fromJson(Map<String, dynamic> json) {
    return ProfileDetails(
      fullName: json['full_name'],
      dob: json['dob'],
      gender: json['gender'],
      phoneNumber: json['phone_number'],
      email: json['email'],
      idType: json['id_type'],
      idNumber: json['id_number'],
      addressLine1: json['address_line_1'],
      addressLine2: json['address_line_2'],
      city: json['city'],
      state: json['state'],
      pincode: json['pincode'],
      profileDocUrl: json['profile_doc_url'],
      addressDocUrl: json['address_doc_url'],
    );
  }
}

class PropertyDetails {
  final String? propertyType;
  final String? propertyUse;
  final double? propertyValue;
  final double? sumInsured;
  final String? addressLine1;
  final String? addressLine2;
  final String? city;
  final String? state;
  final String? country;
  final String? pincode;
  final int? yearBuilt;
  final double? squareFootage;
  final int? numberOfFloors;
  final int? floorNumber;
  final String? constructionType;
  final String? roofType;
  final String? occupancyStatus;
  final String? ownershipType;
  final bool fireSafetyAvailable;
  final bool smokeDetectors;
  final bool cctvAvailable;
  final bool securityGuard;
  final bool sprinklerSystem;

  PropertyDetails({
    this.propertyType,
    this.propertyUse,
    this.propertyValue,
    this.sumInsured,
    this.addressLine1,
    this.addressLine2,
    this.city,
    this.state,
    this.country,
    this.pincode,
    this.yearBuilt,
    this.squareFootage,
    this.numberOfFloors,
    this.floorNumber,
    this.constructionType,
    this.roofType,
    this.occupancyStatus,
    this.ownershipType,
    this.fireSafetyAvailable = false,
    this.smokeDetectors = false,
    this.cctvAvailable = false,
    this.securityGuard = false,
    this.sprinklerSystem = false,
  });

  factory PropertyDetails.fromJson(Map<String, dynamic> json) {
    return PropertyDetails(
      propertyType: json['property_type'],
      propertyUse: json['property_use'],
      propertyValue: json['property_value'] != null ? (json['property_value'] as num).toDouble() : null,
      sumInsured: json['sum_insured'] != null ? (json['sum_insured'] as num).toDouble() : null,
      addressLine1: json['address_line_1'],
      addressLine2: json['address_line_2'],
      city: json['city'],
      state: json['state'],
      country: json['country'],
      pincode: json['pincode'],
      yearBuilt: json['year_built'],
      squareFootage: json['square_footage'] != null ? (json['square_footage'] as num).toDouble() : null,
      numberOfFloors: json['number_of_floors'],
      floorNumber: json['floor_number'],
      constructionType: json['construction_type'],
      roofType: json['roof_type'],
      occupancyStatus: json['occupancy_status'],
      ownershipType: json['ownership_type'],
      fireSafetyAvailable: json['fire_safety_available'] ?? false,
      smokeDetectors: json['smoke_detectors'] ?? false,
      cctvAvailable: json['cctv_available'] ?? false,
      securityGuard: json['security_guard'] ?? false,
      sprinklerSystem: json['sprinkler_system'] ?? false,
    );
  }
}

class KeyRiskDriver {
  final String factor;
  final String impact;

  KeyRiskDriver({required this.factor, required this.impact});

  factory KeyRiskDriver.fromJson(Map<String, dynamic> json) {
    return KeyRiskDriver(
      factor: json['factor'] ?? '',
      impact: json['impact'] ?? '',
    );
  }
}

class RiskAssessment {
  final int riskScore;
  final String riskCategory;
  final List<KeyRiskDriver> keyRiskDrivers;

  RiskAssessment({
    required this.riskScore,
    required this.riskCategory,
    required this.keyRiskDrivers,
  });

  factory RiskAssessment.fromJson(Map<String, dynamic> json) {
    var driversList = json['key_risk_drivers'] as List? ?? [];
    List<KeyRiskDriver> drivers = driversList.map((i) => KeyRiskDriver.fromJson(i)).toList();
    
    return RiskAssessment(
      riskScore: json['risk_score'] ?? 0,
      riskCategory: json['risk_category'] ?? 'Unknown',
      keyRiskDrivers: drivers,
    );
  }
}

class PremiumDetails {
  final double basePremium;
  final double riskAdjustments;
  final double discounts;
  final double finalPremium;

  PremiumDetails({
    required this.basePremium,
    required this.riskAdjustments,
    required this.discounts,
    required this.finalPremium,
  });

  factory PremiumDetails.fromJson(Map<String, dynamic> json) {
    return PremiumDetails(
      basePremium: (json['base_premium'] ?? 0).toDouble(),
      riskAdjustments: (json['risk_adjustments'] ?? 0).toDouble(),
      discounts: (json['discounts'] ?? 0).toDouble(),
      finalPremium: (json['final_premium'] ?? 0).toDouble(),
    );
  }
}

class OverrideDetails {
  final double humanAdjustedPremium;
  final String overrideReason;
  final String? notes;

  OverrideDetails({
    required this.humanAdjustedPremium,
    required this.overrideReason,
    this.notes,
  });

  factory OverrideDetails.fromJson(Map<String, dynamic> json) {
    return OverrideDetails(
      humanAdjustedPremium: (json['human_adjusted_premium'] ?? 0).toDouble(),
      overrideReason: json['override_reason'] ?? '',
      notes: json['notes'],
    );
  }
}

class ClaimDetails {
  final int? claimNumber;
  final String? claimDate;
  final double? claimAmount;
  final String? claimReason;
  final String? claimDescription;
  final String? claimStatus;

  ClaimDetails({
    this.claimNumber,
    this.claimDate,
    this.claimAmount,
    this.claimReason,
    this.claimDescription,
    this.claimStatus,
  });

  factory ClaimDetails.fromJson(Map<String, dynamic> json) {
    return ClaimDetails(
      claimNumber: json['claim_number'],
      claimDate: json['claim_date'],
      claimAmount: json['claim_amount'] != null ? (json['claim_amount'] as num).toDouble() : null,
      claimReason: json['claim_reason'],
      claimDescription: json['claim_description'],
      claimStatus: json['claim_status'],
    );
  }
}

class HistoryDetails {
  final bool hasPreviousClaims;
  final int totalClaims;
  final double totalClaimAmount;
  final List<ClaimDetails> claims;

  HistoryDetails({
    required this.hasPreviousClaims,
    required this.totalClaims,
    required this.totalClaimAmount,
    required this.claims,
  });

  factory HistoryDetails.fromJson(Map<String, dynamic> json) {
    var claimsList = json['claims'] as List? ?? [];
    List<ClaimDetails> parsedClaims = claimsList.map((i) => ClaimDetails.fromJson(i)).toList();

    return HistoryDetails(
      hasPreviousClaims: json['has_previous_claims'] ?? false,
      totalClaims: json['total_claims'] ?? 0,
      totalClaimAmount: json['total_claim_amount'] != null ? (json['total_claim_amount'] as num).toDouble() : 0.0,
      claims: parsedClaims,
    );
  }
}


class FinalUnderwritingAnalysis {
  final int? finalRiskScore;
  final String? riskCategory;
  final double? approvalProbability;
  final double? fraudProbability;
  final double? basePremium;
  final double? claimsAdjustedPremium;
  final double? inspectionAdjustedPremium;
  final double? finalPremium;
  final double? premiumDelta;
  final String? finalVerdict;
  final String? underwriterNotes;
  final double? manualAdjustment;
  final String? overrideReason;
  final String? generatedReportPath;
  final String? closedAt;
  final String? closedBy;

  FinalUnderwritingAnalysis({
    this.finalRiskScore,
    this.riskCategory,
    this.approvalProbability,
    this.fraudProbability,
    this.basePremium,
    this.claimsAdjustedPremium,
    this.inspectionAdjustedPremium,
    this.finalPremium,
    this.premiumDelta,
    this.finalVerdict,
    this.underwriterNotes,
    this.manualAdjustment,
    this.overrideReason,
    this.generatedReportPath,
    this.closedAt,
    this.closedBy,
  });

  factory FinalUnderwritingAnalysis.fromJson(Map<String, dynamic> json) {
    return FinalUnderwritingAnalysis(
      finalRiskScore: json['final_risk_score'],
      riskCategory: json['risk_category'],
      approvalProbability: json['approval_probability'] != null ? (json['approval_probability'] as num).toDouble() : null,
      fraudProbability: json['fraud_probability'] != null ? (json['fraud_probability'] as num).toDouble() : null,
      basePremium: json['base_premium'] != null ? (json['base_premium'] as num).toDouble() : null,
      claimsAdjustedPremium: json['claims_adjusted_premium'] != null ? (json['claims_adjusted_premium'] as num).toDouble() : null,
      inspectionAdjustedPremium: json['inspection_adjusted_premium'] != null ? (json['inspection_adjusted_premium'] as num).toDouble() : null,
      finalPremium: json['final_premium'] != null ? (json['final_premium'] as num).toDouble() : null,
      premiumDelta: json['premium_delta'] != null ? (json['premium_delta'] as num).toDouble() : null,
      finalVerdict: json['final_verdict'],
      underwriterNotes: json['underwriter_notes'],
      manualAdjustment: json['manual_adjustment'] != null ? (json['manual_adjustment'] as num).toDouble() : null,
      overrideReason: json['override_reason'],
      generatedReportPath: json['generated_report_path'],
      closedAt: json['closed_at'],
      closedBy: json['closed_by'],
    );
  }
}
