import '../../../onboarding/domain/entities/risk_profile.dart';

enum ProfileHorizon {
  h1(
    code: 'H1',
    shortLabel: 'H1',
    title: 'H1 · 1 Hari Bursa',
    description:
        'Horizon sangat pendek (1 hari perdagangan) untuk pemantauan momentum harian.',
  ),
  h5(
    code: 'H5',
    shortLabel: 'H5',
    title: 'H5 · 5 Hari Bursa',
    description:
        'Horizon swing singkat (~1 minggu perdagangan) untuk menangkap pergerakan jangka pendek.',
  ),
  h20(
    code: 'H20',
    shortLabel: 'H20',
    title: 'H20 · 20 Hari Bursa',
    description:
        'Horizon standar (~1 bulan perdagangan) yang menyeimbangkan tren dan volatilitas.',
  ),
  h60(
    code: 'H60',
    shortLabel: 'H60',
    title: 'H60 · 60 Hari Bursa',
    description:
        'Horizon menengah (~3 bulan perdagangan) untuk mengikuti tren lebih panjang.',
  );

  final String code;
  final String shortLabel;
  final String title;
  final String description;

  const ProfileHorizon({
    required this.code,
    required this.shortLabel,
    required this.title,
    required this.description,
  });

  static ProfileHorizon fromApi(String? raw) {
    switch (raw?.trim().toUpperCase()) {
      case 'H1':
        return ProfileHorizon.h1;
      case 'H5':
      case 'SHORT':
        return ProfileHorizon.h5;
      case 'H20':
      case 'MEDIUM':
        return ProfileHorizon.h20;
      case 'H60':
      case 'LONG':
        return ProfileHorizon.h60;
      default:
        return ProfileHorizon.h20;
    }
  }
}

enum StrategyMode {
  aiRecommended(
    apiValue: 'ai_recommended',
    label: 'AI Recommended',
    description:
        'Menyesuaikan bobot sinyal teknikal dan manajemen risiko secara otomatis sesuai profil risiko Anda.',
  ),
  conservative(
    apiValue: 'conservative',
    label: 'Konservatif',
    description:
        'Mengutamakan perlindungan modal dengan batas stop-loss lebih ketat dan filter konfirmasi tren.',
  ),
  aggressive(
    apiValue: 'aggressive',
    label: 'Agresif',
    description:
        'Lebih responsif terhadap momentum dan breakout dengan toleransi fluktuasi lebih tinggi.',
  );

  final String apiValue;
  final String label;
  final String description;

  const StrategyMode({
    required this.apiValue,
    required this.label,
    required this.description,
  });

  static StrategyMode fromApi(String? raw) {
    switch (raw?.trim().toLowerCase()) {
      case 'conservative':
        return StrategyMode.conservative;
      case 'aggressive':
        return StrategyMode.aggressive;
      case 'ai_recommended':
      default:
        return StrategyMode.aiRecommended;
    }
  }
}

extension RiskToleranceProfileX on RiskTolerance {
  String get apiValue => name;

  String get labelId {
    switch (this) {
      case RiskTolerance.conservative:
        return 'Konservatif';
      case RiskTolerance.moderate:
        return 'Moderat';
      case RiskTolerance.aggressive:
        return 'Agresif';
    }
  }

  String get descriptionId {
    switch (this) {
      case RiskTolerance.conservative:
        return 'Fokus menjaga modal dengan batas risiko rendah dan pergerakan stabil.';
      case RiskTolerance.moderate:
        return 'Menyeimbangkan potensi pertumbuhan dan pengendalian risiko penurunan.';
      case RiskTolerance.aggressive:
        return 'Siap menghadapi volatilitas lebih tinggi demi potensi imbal hasil lebih besar.';
    }
  }

  static RiskTolerance fromApi(String? raw) {
    switch (raw?.trim().toLowerCase()) {
      case 'conservative':
        return RiskTolerance.conservative;
      case 'aggressive':
        return RiskTolerance.aggressive;
      case 'moderate':
      default:
        return RiskTolerance.moderate;
    }
  }
}

class NotificationSettings {
  final bool watchlistSignal;
  final bool predictionDone;
  final bool issuerNews;

  const NotificationSettings({
    this.watchlistSignal = true,
    this.predictionDone = true,
    this.issuerNews = false,
  });

  NotificationSettings copyWith({
    bool? watchlistSignal,
    bool? predictionDone,
    bool? issuerNews,
  }) {
    return NotificationSettings(
      watchlistSignal: watchlistSignal ?? this.watchlistSignal,
      predictionDone: predictionDone ?? this.predictionDone,
      issuerNews: issuerNews ?? this.issuerNews,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'watchlist_signal': watchlistSignal,
      'prediction_done': predictionDone,
      'issuer_news': issuerNews,
    };
  }

  factory NotificationSettings.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const NotificationSettings();
    return NotificationSettings(
      watchlistSignal: json['watchlist_signal'] is bool
          ? json['watchlist_signal'] as bool
          : true,
      predictionDone: json['prediction_done'] is bool
          ? json['prediction_done'] as bool
          : true,
      issuerNews:
          json['issuer_news'] is bool ? json['issuer_news'] as bool : false,
    );
  }

  @override
  bool operator ==(Object other) {
    return other is NotificationSettings &&
        other.watchlistSignal == watchlistSignal &&
        other.predictionDone == predictionDone &&
        other.issuerNews == issuerNews;
  }

  @override
  int get hashCode => Object.hash(watchlistSignal, predictionDone, issuerNews);
}

class UserProfileData {
  final String id;
  final String displayName;
  final String email;
  final RiskTolerance riskTolerance;
  final ProfileHorizon investmentHorizon;
  final String experienceLevel;
  final StrategyMode strategyMode;
  final NotificationSettings notifications;

  const UserProfileData({
    this.id = '',
    this.displayName = 'Investor StockTech',
    this.email = '',
    this.riskTolerance = RiskTolerance.moderate,
    this.investmentHorizon = ProfileHorizon.h20,
    this.experienceLevel = 'intermediate',
    this.strategyMode = StrategyMode.aiRecommended,
    this.notifications = const NotificationSettings(),
  });

  String get initials => computeAvatarInitials(displayName);

  UserProfileData copyWith({
    String? id,
    String? displayName,
    String? email,
    RiskTolerance? riskTolerance,
    ProfileHorizon? investmentHorizon,
    String? experienceLevel,
    StrategyMode? strategyMode,
    NotificationSettings? notifications,
  }) {
    return UserProfileData(
      id: id ?? this.id,
      displayName: displayName ?? this.displayName,
      email: email ?? this.email,
      riskTolerance: riskTolerance ?? this.riskTolerance,
      investmentHorizon: investmentHorizon ?? this.investmentHorizon,
      experienceLevel: experienceLevel ?? this.experienceLevel,
      strategyMode: strategyMode ?? this.strategyMode,
      notifications: notifications ?? this.notifications,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'display_name': displayName,
      'email': email,
      'risk_tolerance': riskTolerance.apiValue,
      'investment_horizon': investmentHorizon.code,
      'experience_level': experienceLevel,
      'strategy_mode': strategyMode.apiValue,
      'notifications': notifications.toJson(),
    };
  }

  factory UserProfileData.fromJson(Map<String, dynamic> json) {
    final notificationsRaw = json['notifications'];
    final notificationsMap = notificationsRaw is Map
        ? Map<String, dynamic>.from(notificationsRaw)
        : null;

    final rawName = json['display_name'] is String
        ? (json['display_name'] as String).trim()
        : '';

    return UserProfileData(
      id: json['id']?.toString() ?? '',
      displayName: rawName.isNotEmpty ? rawName : 'Investor StockTech',
      email: json['email'] is String ? (json['email'] as String).trim() : '',
      riskTolerance: RiskToleranceProfileX.fromApi(
        json['risk_tolerance'] as String?,
      ),
      investmentHorizon: ProfileHorizon.fromApi(
        json['investment_horizon'] as String?,
      ),
      experienceLevel: json['experience_level'] is String
          ? json['experience_level'] as String
          : 'intermediate',
      strategyMode: StrategyMode.fromApi(json['strategy_mode'] as String?),
      notifications: NotificationSettings.fromJson(notificationsMap),
    );
  }
}

String computeAvatarInitials(String? name) {
  final trimmed = name?.trim() ?? '';
  if (trimmed.isEmpty) return 'IN';

  final parts = trimmed
      .split(RegExp(r'\s+'))
      .where((part) => part.isNotEmpty)
      .toList(growable: false);

  if (parts.isEmpty) return 'IN';
  if (parts.length == 1) {
    final word = parts.first;
    return (word.length >= 2 ? word.substring(0, 2) : word).toUpperCase();
  }

  return '${parts.first[0]}${parts[1][0]}'.toUpperCase();
}
