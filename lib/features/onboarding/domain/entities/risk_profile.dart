enum RiskTolerance { conservative, moderate, aggressive }

enum InvestmentExperience { beginner, intermediate, experienced }

enum InvestmentHorizon { oneDay, fiveDays, twentyDays, sixtyDaysOrMore }

class RiskProfile {
  final RiskTolerance riskTolerance;
  final InvestmentHorizon investmentHorizon;
  final InvestmentExperience experience;

  const RiskProfile({
    required this.riskTolerance,
    required this.investmentHorizon,
    required this.experience,
  });

  Map<String, dynamic> toJson() {
    return {
      'risk_tolerance': riskTolerance.name,
      'investment_horizon': investmentHorizon.name,
      'experience': experience.name,
    };
  }

  factory RiskProfile.fromJson(Map<String, dynamic> json) {
    return RiskProfile(
      riskTolerance: RiskTolerance.values.firstWhere(
        (value) => value.name == json['risk_tolerance'],
        orElse: () => RiskTolerance.moderate,
      ),
      investmentHorizon: InvestmentHorizon.values.firstWhere(
        (value) => value.name == json['investment_horizon'],
        orElse: () => InvestmentHorizon.twentyDays,
      ),
      experience: InvestmentExperience.values.firstWhere(
        (value) => value.name == json['experience'],
        orElse: () => InvestmentExperience.intermediate,
      ),
    );
  }
}
