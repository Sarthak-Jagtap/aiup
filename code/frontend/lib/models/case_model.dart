class CaseModel {
  final String id;
  final String name;
  final double propertyValue;
  final String location;
  final String status;
  AnalysisResult? analysis;

  CaseModel({
    required this.id,
    required this.name,
    required this.propertyValue,
    required this.location,
    required this.status,
    this.analysis,
  });

  factory CaseModel.fromJson(Map<String, dynamic> json) {
    return CaseModel(
      id: json['case_id'] ?? '',
      name: json['data']['name'] ?? '',
      propertyValue: (json['data']['property_value'] ?? 0).toDouble(),
      location: json['data']['location'] ?? '',
      status: json['status'] ?? 'Unknown',
      analysis: json['analysis'] != null 
          ? AnalysisResult.fromJson(json['analysis']) 
          : null,
    );
  }
}

class AnalysisResult {
  final int riskScore;
  final String riskLevel;
  final double premiumRangeMin;
  final double premiumRangeMax;
  final List<String> keyFactors;
  final String recommendation;

  AnalysisResult({
    required this.riskScore,
    required this.riskLevel,
    required this.premiumRangeMin,
    required this.premiumRangeMax,
    required this.keyFactors,
    required this.recommendation,
  });

  factory AnalysisResult.fromJson(Map<String, dynamic> json) {
    return AnalysisResult(
      riskScore: json['risk_score'] ?? 0,
      riskLevel: json['risk_level'] ?? 'Unknown',
      premiumRangeMin: (json['premium_range_min'] ?? 0).toDouble(),
      premiumRangeMax: (json['premium_range_max'] ?? 0).toDouble(),
      keyFactors: List<String>.from(json['key_factors'] ?? []),
      recommendation: json['recommendation'] ?? '',
    );
  }
}
