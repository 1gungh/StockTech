import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../market/domain/entities/stock.dart';
import '../../../trading_plan/presentation/widgets/trading_plan_card.dart';
import '../providers/stock_detail_providers.dart';

class StockDetailFormatters {
  StockDetailFormatters._();

  static final NumberFormat price = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );

  static final NumberFormat integer = NumberFormat.decimalPattern('id_ID');

  static final NumberFormat decimal2 = NumberFormat.decimalPatternDigits(
    locale: 'id_ID',
    decimalDigits: 2,
  );

  static final NumberFormat decimal1 = NumberFormat.decimalPatternDigits(
    locale: 'id_ID',
    decimalDigits: 1,
  );

  static const List<String> _idMonths = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];

  static double? asDouble(dynamic value) {
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value);
    return null;
  }

  static int? asInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value);
    return null;
  }

  static String formatPrice(dynamic value) {
    final number = asDouble(value);
    if (number == null) return '—';
    return price.format(number);
  }

  static String formatDecimal(dynamic value) {
    final number = asDouble(value);
    if (number == null) return '—';
    return decimal2.format(number);
  }

  static String formatRatioX(dynamic value) {
    final number = asDouble(value);
    if (number == null) return '—';
    return '${decimal2.format(number)}x';
  }

  static String formatPercentFromRaw(
    dynamic value, {
    bool isDecimalRatioIfSmall = false,
    double decimalThreshold = 1.0,
  }) {
    final number = asDouble(value);
    if (number == null) return '—';
    final pct = (isDecimalRatioIfSmall && number.abs() <= decimalThreshold)
        ? number * 100.0
        : number;
    return '${decimal2.format(pct)}%';
  }

  static String formatCompactRupiah(dynamic value) {
    final number = asDouble(value);
    if (number == null) return '—';
    final abs = number.abs();
    if (abs >= 1e12) {
      return 'Rp ${decimal2.format(number / 1e12)} T';
    }
    if (abs >= 1e9) {
      return 'Rp ${decimal2.format(number / 1e9)} M';
    }
    if (abs >= 1e6) {
      return 'Rp ${decimal2.format(number / 1e6)} Jt';
    }
    return price.format(number);
  }

  static String formatCompactCount(dynamic value) {
    final number = asDouble(value);
    if (number == null) return '—';
    final abs = number.abs();
    if (abs >= 1e12) {
      return '${decimal2.format(number / 1e12)} T';
    }
    if (abs >= 1e9) {
      return '${decimal2.format(number / 1e9)} M';
    }
    if (abs >= 1e6) {
      return '${decimal2.format(number / 1e6)} Jt';
    }
    if (abs >= 1e3) {
      return '${decimal1.format(number / 1e3)} Rb';
    }
    return integer.format(number.round());
  }

  static String formatDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    return '$day-$month-${date.year}';
  }

  static String formatDateTime(DateTime dt) {
    final local = dt.toLocal();
    final month = _idMonths[(local.month - 1).clamp(0, 11)];
    final hh = local.hour.toString().padLeft(2, '0');
    final mm = local.minute.toString().padLeft(2, '0');
    return '${local.day} $month ${local.year}, $hh:$mm';
  }

  static String formatPublishedTimestamp(String? raw) {
    if (raw == null || raw.trim().isEmpty) return 'Waktu tidak tersedia';
    final trimmed = raw.trim();

    final parsedIso = DateTime.tryParse(trimmed);
    if (parsedIso != null) {
      return formatDateTime(parsedIso);
    }

    // Handle GDELT compact timestamp e.g. 20260410T083000Z
    final gdeltMatch = RegExp(
      r'^(\d{4})(\d{2})(\d{2})T(\d{2})(\d{2})(\d{2})Z?$',
    ).firstMatch(trimmed);
    if (gdeltMatch != null) {
      final dt = DateTime.utc(
        int.parse(gdeltMatch.group(1)!),
        int.parse(gdeltMatch.group(2)!),
        int.parse(gdeltMatch.group(3)!),
        int.parse(gdeltMatch.group(4)!),
        int.parse(gdeltMatch.group(5)!),
        int.parse(gdeltMatch.group(6)!),
      );
      return formatDateTime(dt);
    }

    return trimmed;
  }
}

// ============================================================================
// TAB 0: OVERVIEW
// ============================================================================

class StockOverviewTab extends StatelessWidget {
  final Stock stock;
  final Map<String, dynamic> rawInfo;

  const StockOverviewTab({
    super.key,
    required this.stock,
    required this.rawInfo,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SectionHeader(
          title: 'Ringkasan Harga',
          subtitle: 'Data perdagangan terakhir dari penyedia pasar.',
        ),
        const SizedBox(height: AppSpacing.md),
        _InfoCard(
          children: [
            _KeyValueRow(
              label: 'Pembukaan (Open)',
              value: StockDetailFormatters.formatPrice(rawInfo['open']),
            ),
            const _CardDivider(),
            _KeyValueRow(
              label: 'Tertinggi (High)',
              value: StockDetailFormatters.formatPrice(rawInfo['high']),
              valueColor: AppColors.positive,
            ),
            const _CardDivider(),
            _KeyValueRow(
              label: 'Terendah (Low)',
              value: StockDetailFormatters.formatPrice(rawInfo['low']),
              valueColor: AppColors.negative,
            ),
            const _CardDivider(),
            _KeyValueRow(
              label: 'Penutupan Sebelumnya',
              value: StockDetailFormatters.formatPrice(
                rawInfo['previous_close'],
              ),
            ),
            const _CardDivider(),
            _KeyValueRow(
              label: 'Volume',
              value: StockDetailFormatters.formatCompactCount(
                rawInfo['volume'],
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xl),
        const _SectionHeader(
          title: 'Informasi Perusahaan',
          subtitle: 'Profil dasar emiten.',
        ),
        const SizedBox(height: AppSpacing.md),
        _InfoCard(
          children: [
            _KeyValueRow(label: 'Nama perusahaan', value: stock.name),
            const _CardDivider(),
            _KeyValueRow(label: 'Kode saham', value: stock.symbol),
            const _CardDivider(),
            _KeyValueRow(label: 'Sektor', value: stock.sector ?? '—'),
            const _CardDivider(),
            _KeyValueRow(label: 'Subsektor', value: stock.subsector ?? '—'),
            const _CardDivider(),
            _KeyValueRow(label: 'Papan pencatatan', value: stock.board ?? '—'),
            if (stock.listingDate != null) ...[
              const _CardDivider(),
              _KeyValueRow(
                label: 'Tanggal listing',
                value: StockDetailFormatters.formatDate(stock.listingDate!),
              ),
            ],
          ],
        ),
        const SizedBox(height: AppSpacing.xl),
        const _SectionHeader(
          title: 'Indeks Saham',
          subtitle: 'Keanggotaan indeks di Bursa Efek Indonesia.',
        ),
        const SizedBox(height: AppSpacing.md),
        if (stock.indexes.isEmpty)
          Text(
            'Informasi indeks belum tersedia.',
            style: AppTypography.bodySmall,
          )
        else
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final idx in stock.indexes)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    border: Border.all(
                      color: AppColors.borderHighlight.withValues(alpha: 0.45),
                    ),
                  ),
                  child: Text(
                    idx,
                    style: const TextStyle(
                      color: AppColors.primaryLight,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
            ],
          ),
        const SizedBox(height: AppSpacing.xl),
        const _NoticeBanner(
          icon: Icons.info_outline_rounded,
          color: AppColors.warning,
          backgroundColor: AppColors.warningBackground,
          text:
              'Harga mengikuti data terakhir yang disediakan oleh provider. '
              'Data ini tidak dijamin real-time dan bersifat informatif.',
        ),
      ],
    );
  }
}

// ============================================================================
// TAB 1: AI (QUANTITATIVE ANALYSIS + TRADING PLAN)
// ============================================================================

class StockAiTab extends ConsumerWidget {
  final Stock stock;

  const StockAiTab({super.key, required this.stock});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final analysis = ref.watch(stockAnalysisProvider(stock.symbol));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(AppSpacing.lg),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [AppColors.surfaceElevated, AppColors.surface],
            ),
            borderRadius: BorderRadius.circular(AppRadius.xl),
            border: Border.all(
              color: AppColors.borderHighlight.withValues(alpha: 0.45),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.auto_awesome_rounded,
                    color: AppColors.primaryLight,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text('Analisis AI', style: AppTypography.heading3),
                  ),
                  IconButton(
                    onPressed: () =>
                        ref.invalidate(stockAnalysisProvider(stock.symbol)),
                    tooltip: 'Muat ulang analisis',
                    icon: const Icon(Icons.refresh_rounded),
                  ),
                ],
              ),
              analysis.when(
                loading: () => const Padding(
                  padding: EdgeInsets.all(AppSpacing.lg),
                  child: Center(child: CircularProgressIndicator()),
                ),
                error: (_, _) => _UnavailableBox(
                  message: 'Analisis belum tersedia. Coba muat ulang nanti.',
                  onRetry: () =>
                      ref.invalidate(stockAnalysisProvider(stock.symbol)),
                ),
                data: (response) {
                  final quant = response['quantitative'];
                  if (quant is! Map) {
                    return const _UnavailableBox(
                      message: 'Hasil analisis kuantitatif tidak tersedia.',
                    );
                  }
                  final indicators = quant['indicators'] is Map
                      ? Map<String, dynamic>.from(quant['indicators'] as Map)
                      : const <String, dynamic>{};
                  final levels = quant['levels'] is Map
                      ? Map<String, dynamic>.from(quant['levels'] as Map)
                      : const <String, dynamic>{};
                  final risk = quant['risk'] is Map
                      ? Map<String, dynamic>.from(quant['risk'] as Map)
                      : const <String, dynamic>{};
                  final explanation = response['ai_explanation'];
                  final narrative = explanation is Map
                      ? explanation['explanation']?.toString()
                      : null;
                  final direction =
                      quant['direction']?.toString() ?? 'Tidak tersedia';
                  final color = direction == 'Bullish'
                      ? AppColors.positive
                      : direction == 'Bearish'
                      ? AppColors.negative
                      : AppColors.warning;
                  final evidence = quant['evidence'] is List
                      ? (quant['evidence'] as List).whereType<String>().toList(
                          growable: false,
                        )
                      : const <String>[];

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        direction,
                        style: AppTypography.heading1.copyWith(
                          color: color,
                          fontSize: 28,
                        ),
                      ),
                      Text(
                        'Skor teknikal ${quant['score'] ?? '—'}/100',
                        style: AppTypography.bodySmall,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Wrap(
                        spacing: AppSpacing.sm,
                        runSpacing: AppSpacing.sm,
                        children: [
                          _MiniMetricTile(
                            label: 'RSI (14)',
                            value: StockDetailFormatters.formatDecimal(
                              indicators['rsi14'],
                            ),
                          ),
                          _MiniMetricTile(
                            label: 'Support',
                            value: StockDetailFormatters.formatPrice(
                              levels['support'],
                            ),
                          ),
                          _MiniMetricTile(
                            label: 'Resistance',
                            value: StockDetailFormatters.formatPrice(
                              levels['resistance'],
                            ),
                          ),
                          _MiniMetricTile(
                            label: 'Risiko',
                            value: risk['risk_level']?.toString() ?? '—',
                          ),
                        ],
                      ),
                      if (evidence.isNotEmpty) ...[
                        const SizedBox(height: AppSpacing.lg),
                        Text('Alasan', style: AppTypography.heading3),
                        const SizedBox(height: AppSpacing.sm),
                        for (final reason in evidence)
                          Padding(
                            padding: const EdgeInsets.only(
                              bottom: AppSpacing.xs,
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Icon(
                                  Icons.check_circle,
                                  color: AppColors.positive,
                                  size: 17,
                                ),
                                const SizedBox(width: AppSpacing.sm),
                                Expanded(
                                  child: Text(
                                    reason,
                                    style: AppTypography.bodySmall,
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                      if (narrative != null && narrative.isNotEmpty) ...[
                        const SizedBox(height: AppSpacing.md),
                        Text(
                          narrative,
                          style: AppTypography.bodySmall.copyWith(height: 1.5),
                        ),
                      ],
                      if (quant['invalidation'] != null) ...[
                        const SizedBox(height: AppSpacing.md),
                        Text(
                          quant['invalidation'].toString(),
                          style: AppTypography.caption.copyWith(
                            color: AppColors.warning,
                          ),
                        ),
                      ],
                      const SizedBox(height: AppSpacing.md),
                      Text(
                        'Data historis bukan data real-time. Analisis bersifat edukatif, '
                        'bukan jaminan hasil investasi.',
                        style: AppTypography.caption,
                      ),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        TradingPlanCard(symbol: stock.symbol),
      ],
    );
  }
}

// ============================================================================
// TAB 2: FUNDAMENTAL
// ============================================================================

class StockFundamentalTab extends StatelessWidget {
  final Stock stock;
  final Map<String, dynamic> rawInfo;

  const StockFundamentalTab({
    super.key,
    required this.stock,
    required this.rawInfo,
  });

  @override
  Widget build(BuildContext context) {
    final marketCap = rawInfo['market_cap'] ?? stock.marketCap;
    final sharesOutstanding =
        rawInfo['shares_outstanding'] ?? stock.sharesOutstanding;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SectionHeader(
          title: 'Metrik Fundamental',
          subtitle: 'Valuasi, profitabilitas, dan rentang harga 52 minggu.',
        ),
        const SizedBox(height: AppSpacing.md),
        Row(
          children: [
            Expanded(
              child: _StatCard(
                label: 'Market Cap',
                value: StockDetailFormatters.formatCompactRupiah(marketCap),
                icon: Icons.account_balance_wallet_outlined,
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: _StatCard(
                label: 'Saham Beredar',
                value: StockDetailFormatters.formatCompactCount(
                  sharesOutstanding,
                ),
                icon: Icons.pie_chart_outline_rounded,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        _InfoCard(
          children: [
            _KeyValueRow(
              label: 'P/E Ratio',
              value: StockDetailFormatters.formatRatioX(rawInfo['pe_ratio']),
            ),
            const _CardDivider(),
            _KeyValueRow(
              label: 'P/B Ratio',
              value: StockDetailFormatters.formatRatioX(rawInfo['pb_ratio']),
            ),
            const _CardDivider(),
            _KeyValueRow(
              label: 'ROE',
              value: StockDetailFormatters.formatPercentFromRaw(
                rawInfo['roe'],
                isDecimalRatioIfSmall: true,
                decimalThreshold: 2.0,
              ),
            ),
            const _CardDivider(),
            _KeyValueRow(
              label: 'Dividend Yield',
              value: StockDetailFormatters.formatPercentFromRaw(
                rawInfo['dividend_yield'],
                isDecimalRatioIfSmall: true,
                decimalThreshold: 1.0,
              ),
            ),
            const _CardDivider(),
            _KeyValueRow(
              label: 'Tertinggi 52 Minggu (52W High)',
              value: StockDetailFormatters.formatPrice(rawInfo['week_52_high']),
              valueColor: AppColors.positive,
            ),
            const _CardDivider(),
            _KeyValueRow(
              label: 'Terendah 52 Minggu (52W Low)',
              value: StockDetailFormatters.formatPrice(rawInfo['week_52_low']),
              valueColor: AppColors.negative,
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        const _NoticeBanner(
          icon: Icons.verified_outlined,
          color: AppColors.accentBlue,
          backgroundColor: AppColors.surfaceElevated,
          text:
              'Data fundamental ditampilkan langsung dari penyedia data pasar. '
              'Rasio yang bernilai "—" belum tersedia dari sumber dan tidak direkayasa.',
        ),
      ],
    );
  }
}

// ============================================================================
// TAB 3: TEKNIKAL
// ============================================================================

class StockTechnicalTab extends ConsumerWidget {
  final Stock stock;

  const StockTechnicalTab({super.key, required this.stock});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final analysis = ref.watch(stockAnalysisProvider(stock.symbol));

    return analysis.when(
      loading: () => const Padding(
        padding: EdgeInsets.symmetric(vertical: AppSpacing.xxl),
        child: Center(child: CircularProgressIndicator()),
      ),
      error: (_, _) => _UnavailableBox(
        message: 'Data indikator teknikal belum tersedia.',
        onRetry: () => ref.invalidate(stockAnalysisProvider(stock.symbol)),
      ),
      data: (response) {
        final quant = response['quantitative'];
        if (quant is! Map) {
          return const _UnavailableBox(
            message: 'Hasil analisis teknikal tidak tersedia.',
          );
        }

        final indicators = quant['indicators'] is Map
            ? Map<String, dynamic>.from(quant['indicators'] as Map)
            : const <String, dynamic>{};
        final levels = quant['levels'] is Map
            ? Map<String, dynamic>.from(quant['levels'] as Map)
            : const <String, dynamic>{};
        final risk = quant['risk'] is Map
            ? Map<String, dynamic>.from(quant['risk'] as Map)
            : const <String, dynamic>{};
        final pattern = quant['historical_pattern'] is Map
            ? Map<String, dynamic>.from(quant['historical_pattern'] as Map)
            : null;

        final occurrences = StockDetailFormatters.asInt(
          pattern?['occurrences'],
        );
        final positiveOutcomes = StockDetailFormatters.asInt(
          pattern?['positive_outcomes'],
        );
        final smallSample = pattern?['small_sample_warning'] == true;
        final winRate = (occurrences != null && occurrences > 0 && positiveOutcomes != null)
            ? '${StockDetailFormatters.decimal1.format(positiveOutcomes / occurrences * 100)}%'
            : '—';

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const _SectionHeader(
              title: 'Indikator Teknikal',
              subtitle: 'Dihitung deterministik dari data historis OHLCV.',
            ),
            const SizedBox(height: AppSpacing.md),
            _InfoCard(
              children: [
                _KeyValueRow(
                  label: 'SMA 20',
                  value: StockDetailFormatters.formatPrice(indicators['sma20']),
                ),
                const _CardDivider(),
                _KeyValueRow(
                  label: 'SMA 50',
                  value: StockDetailFormatters.formatPrice(indicators['sma50']),
                ),
                const _CardDivider(),
                _KeyValueRow(
                  label: 'EMA 20',
                  value: StockDetailFormatters.formatPrice(indicators['ema20']),
                ),
                const _CardDivider(),
                _KeyValueRow(
                  label: 'EMA 50',
                  value: StockDetailFormatters.formatPrice(indicators['ema50']),
                ),
                const _CardDivider(),
                _KeyValueRow(
                  label: 'RSI (14)',
                  value: StockDetailFormatters.formatDecimal(
                    indicators['rsi14'],
                  ),
                ),
                const _CardDivider(),
                _KeyValueRow(
                  label: 'MACD',
                  value: StockDetailFormatters.formatDecimal(
                    indicators['macd'],
                  ),
                ),
                const _CardDivider(),
                _KeyValueRow(
                  label: 'Signal',
                  value: StockDetailFormatters.formatDecimal(
                    indicators['macd_signal'],
                  ),
                ),
                const _CardDivider(),
                _KeyValueRow(
                  label: 'Histogram',
                  value: StockDetailFormatters.formatDecimal(
                    indicators['macd_histogram'],
                  ),
                ),
                const _CardDivider(),
                _KeyValueRow(
                  label: 'Bollinger Upper',
                  value: StockDetailFormatters.formatPrice(
                    indicators['bb_upper'],
                  ),
                ),
                const _CardDivider(),
                _KeyValueRow(
                  label: 'Bollinger Lower',
                  value: StockDetailFormatters.formatPrice(
                    indicators['bb_lower'],
                  ),
                ),
                const _CardDivider(),
                _KeyValueRow(
                  label: 'Volume MA20',
                  value: StockDetailFormatters.formatCompactCount(
                    indicators['volume_ma20'],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xl),
            const _SectionHeader(
              title: 'Support & Resistance',
              subtitle: 'Level kunci dari pergerakan swing historis.',
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                Expanded(
                  child: _StatCard(
                    label: 'Support',
                    value: StockDetailFormatters.formatPrice(levels['support']),
                    icon: Icons.south_east_rounded,
                    accentColor: AppColors.positive,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: _StatCard(
                    label: 'Resistance',
                    value: StockDetailFormatters.formatPrice(
                      levels['resistance'],
                    ),
                    icon: Icons.north_east_rounded,
                    accentColor: AppColors.negative,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xl),
            const _SectionHeader(
              title: 'Metrik Risiko',
              subtitle: 'Volatilitas, drawdown maksimum, dan sensitivitas IHSG.',
            ),
            const SizedBox(height: AppSpacing.md),
            _InfoCard(
              children: [
                _KeyValueRow(
                  label: 'Volatilitas/thn',
                  value: StockDetailFormatters.formatPercentFromRaw(
                    risk['annual_volatility_pct'],
                  ),
                ),
                const _CardDivider(),
                _KeyValueRow(
                  label: 'Max Drawdown',
                  value: StockDetailFormatters.formatPercentFromRaw(
                    risk['max_drawdown_pct'],
                  ),
                  valueColor: AppColors.negative,
                ),
                const _CardDivider(),
                _KeyValueRow(
                  label: 'VaR 95%',
                  value: StockDetailFormatters.formatPercentFromRaw(
                    risk['var_95_1d_pct'],
                  ),
                ),
                const _CardDivider(),
                _KeyValueRow(
                  label: 'Beta vs IHSG',
                  value: StockDetailFormatters.formatDecimal(
                    risk['beta_vs_ihsg'],
                  ),
                ),
              ],
            ),
            if (pattern != null) ...[
              const SizedBox(height: AppSpacing.xl),
              const _SectionHeader(
                title: 'Bukti Pola Historis',
                subtitle: 'Frekuensi pola serupa pada riwayat perdagangan.',
              ),
              const SizedBox(height: AppSpacing.md),
              _InfoCard(
                children: [
                  if (pattern['description'] != null) ...[
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        pattern['description'].toString(),
                        style: AppTypography.bodySmall.copyWith(
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const _CardDivider(),
                  ],
                  _KeyValueRow(
                    label: 'Jumlah kejadian',
                    value: occurrences != null ? '$occurrences kali' : '—',
                  ),
                  const _CardDivider(),
                  _KeyValueRow(
                    label: 'Hasil positif',
                    value: positiveOutcomes != null
                        ? '$positiveOutcomes kali ($winRate)'
                        : '—',
                  ),
                ],
              ),
              if (smallSample) ...[
                const SizedBox(height: AppSpacing.md),
                const _NoticeBanner(
                  icon: Icons.warning_amber_rounded,
                  color: AppColors.warning,
                  backgroundColor: AppColors.warningBackground,
                  text:
                      'Peringatan sampel kecil: jumlah kejadian historis masih '
                      'terbatas (< 10), sehingga belum cukup kuat secara statistik.',
                ),
              ],
            ],
          ],
        );
      },
    );
  }
}

// ============================================================================
// TAB 4: BERITA & KETERBUKAAN INFORMASI
// ============================================================================

class StockNewsTab extends ConsumerWidget {
  final Stock stock;

  const StockNewsTab({super.key, required this.stock});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final newsAsync = ref.watch(stockNewsProvider(stock.symbol));
    final disclosuresAsync = ref.watch(stockDisclosuresProvider(stock.symbol));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionHeader(
          title: 'Berita Terkait ${stock.symbol}',
          subtitle: 'Berita pasar terbaru yang berkaitan dengan emiten.',
        ),
        const SizedBox(height: AppSpacing.md),
        newsAsync.when(
          loading: () => const Padding(
            padding: EdgeInsets.symmetric(vertical: AppSpacing.xl),
            child: Center(child: CircularProgressIndicator()),
          ),
          error: (_, _) => _UnavailableBox(
            message: 'Belum ada berita terkait ${stock.symbol} saat ini.',
            onRetry: () => ref.invalidate(stockNewsProvider(stock.symbol)),
          ),
          data: (payload) {
            final rawArticles = payload['articles'];
            final articles = rawArticles is List
                ? rawArticles
                      .whereType<Map>()
                      .map((e) => Map<String, dynamic>.from(e))
                      .toList(growable: false)
                : const <Map<String, dynamic>>[];

            if (articles.isEmpty) {
              return _UnavailableBox(
                message: 'Belum ada berita terkait ${stock.symbol} saat ini.',
              );
            }

            return Column(
              children: [
                for (int i = 0; i < articles.length; i++) ...[
                  if (i > 0) const SizedBox(height: AppSpacing.md),
                  _NewsArticleCard(article: articles[i]),
                ],
              ],
            );
          },
        ),
        const SizedBox(height: AppSpacing.xxl),
        const _SectionHeader(
          title: 'Keterbukaan Informasi',
          subtitle: 'Pengumuman resmi emiten di Bursa Efek Indonesia.',
        ),
        const SizedBox(height: AppSpacing.md),
        disclosuresAsync.when(
          loading: () => const Padding(
            padding: EdgeInsets.symmetric(vertical: AppSpacing.xl),
            child: Center(child: CircularProgressIndicator()),
          ),
          error: (_, _) => _UnavailableBox(
            message: 'Keterbukaan informasi belum dapat dimuat saat ini.',
            onRetry: () =>
                ref.invalidate(stockDisclosuresProvider(stock.symbol)),
          ),
          data: (payload) {
            final dataStatus = payload['data_status']?.toString().toUpperCase();
            final note = payload['note']?.toString();
            final rawItems = payload['items'];
            final items = rawItems is List
                ? rawItems
                      .whereType<Map>()
                      .map((e) => Map<String, dynamic>.from(e))
                      .toList(growable: false)
                : const <Map<String, dynamic>>[];

            if (dataStatus == 'UNAVAILABLE' || items.isEmpty) {
              return _NoticeBanner(
                icon: Icons.campaign_outlined,
                color: AppColors.warning,
                backgroundColor: AppColors.warningBackground,
                text: (note != null && note.trim().isNotEmpty)
                    ? note
                    : 'Data Keterbukaan Informasi resmi BEI/IDX belum tersedia '
                          'saat ini. StockTech tidak menampilkan pengumuman simulasi.',
              );
            }

            return Column(
              children: [
                for (int i = 0; i < items.length; i++) ...[
                  if (i > 0) const SizedBox(height: AppSpacing.md),
                  _DisclosureCard(item: items[i]),
                ],
              ],
            );
          },
        ),
      ],
    );
  }
}

class _NewsArticleCard extends StatelessWidget {
  final Map<String, dynamic> article;

  const _NewsArticleCard({required this.article});

  @override
  Widget build(BuildContext context) {
    final headline = article['headline']?.toString().trim() ?? 'Tanpa judul';
    final publisher = article['publisher']?.toString().trim() ?? 'Sumber berita';
    final category = article['category']?.toString().trim() ?? 'Berita Pasar';
    final publishedAt = StockDetailFormatters.formatPublishedTimestamp(
      article['published_at']?.toString(),
    );
    final url = article['url']?.toString().trim() ?? '';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(AppRadius.full),
                  border: Border.all(
                    color: AppColors.borderHighlight.withValues(alpha: 0.45),
                  ),
                ),
                child: Text(
                  category,
                  style: AppTypography.label.copyWith(
                    color: AppColors.primaryLight,
                  ),
                ),
              ),
              const Spacer(),
              Text(publishedAt, style: AppTypography.caption),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            headline,
            style: AppTypography.body.copyWith(
              fontWeight: FontWeight.w700,
              height: 1.4,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              const Icon(
                Icons.public_rounded,
                size: 14,
                color: AppColors.textMuted,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  publisher,
                  style: AppTypography.caption.copyWith(
                    color: AppColors.textSecondary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (url.isNotEmpty)
                TextButton.icon(
                  onPressed: () async {
                    await Clipboard.setData(ClipboardData(text: url));
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Tautan sumber disalin')),
                    );
                  },
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  icon: const Icon(
                    Icons.link_rounded,
                    size: 15,
                    color: AppColors.primaryLight,
                  ),
                  label: Text(
                    'Salin tautan',
                    style: AppTypography.caption.copyWith(
                      color: AppColors.primaryLight,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DisclosureCard extends StatelessWidget {
  final Map<String, dynamic> item;

  const _DisclosureCard({required this.item});

  @override
  Widget build(BuildContext context) {
    final title =
        item['title']?.toString() ??
        item['headline']?.toString() ??
        'Pengumuman Emiten';
    final category = item['category']?.toString() ?? 'Keterbukaan Informasi';
    final publishedAt = StockDetailFormatters.formatPublishedTimestamp(
      item['published_at']?.toString() ?? item['date']?.toString(),
    );
    final url = item['url']?.toString().trim() ?? '';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                category,
                style: AppTypography.label.copyWith(
                  color: AppColors.accentBlue,
                ),
              ),
              const Spacer(),
              Text(publishedAt, style: AppTypography.caption),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            title,
            style: AppTypography.body.copyWith(fontWeight: FontWeight.w600),
          ),
          if (url.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: () async {
                  await Clipboard.setData(ClipboardData(text: url));
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Tautan sumber disalin')),
                  );
                },
                icon: const Icon(
                  Icons.link_rounded,
                  size: 15,
                  color: AppColors.primaryLight,
                ),
                label: Text(
                  'Salin tautan',
                  style: AppTypography.caption.copyWith(
                    color: AppColors.primaryLight,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// ============================================================================
// SHARED TAB BUILDING BLOCKS
// ============================================================================

class _SectionHeader extends StatelessWidget {
  final String title;
  final String subtitle;

  const _SectionHeader({required this.title, required this.subtitle});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: AppTypography.heading3),
        const SizedBox(height: 4),
        Text(subtitle, style: AppTypography.bodySmall),
      ],
    );
  }
}

class _InfoCard extends StatelessWidget {
  final List<Widget> children;

  const _InfoCard({required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(children: children),
    );
  }
}

class _CardDivider extends StatelessWidget {
  const _CardDivider();

  @override
  Widget build(BuildContext context) {
    return const Divider(height: 20, color: AppColors.border);
  }
}

class _KeyValueRow extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;

  const _KeyValueRow({
    required this.label,
    required this.value,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: Text(label, style: AppTypography.bodySmall)),
        const SizedBox(width: AppSpacing.md),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: AppTypography.bodySmall.copyWith(
              color: valueColor ?? AppColors.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color? accentColor;

  const _StatCard({
    required this.label,
    required this.value,
    required this.icon,
    this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    final color = accentColor ?? AppColors.primaryLight;
    return Container(
      constraints: const BoxConstraints(minHeight: 96),
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(height: 10),
          Text(label, style: AppTypography.caption),
          const SizedBox(height: 4),
          Text(
            value,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.body.copyWith(
              color: accentColor ?? AppColors.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniMetricTile extends StatelessWidget {
  final String label;
  final String value;

  const _MiniMetricTile({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minWidth: 105),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: AppTypography.caption),
          const SizedBox(height: AppSpacing.xs),
          Text(
            value,
            style: AppTypography.body.copyWith(fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}

class _NoticeBanner extends StatelessWidget {
  final IconData icon;
  final Color color;
  final Color backgroundColor;
  final String text;

  const _NoticeBanner({
    required this.icon,
    required this.color,
    required this.backgroundColor,
    required this.text,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: backgroundColor.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 18),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: AppTypography.caption.copyWith(
                color: AppColors.textSecondary,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _UnavailableBox extends StatelessWidget {
  final String message;
  final VoidCallback? onRetry;

  const _UnavailableBox({required this.message, this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Text(
            message,
            textAlign: TextAlign.center,
            style: AppTypography.bodySmall,
          ),
          if (onRetry != null) ...[
            const SizedBox(height: AppSpacing.xs),
            TextButton(onPressed: onRetry, child: const Text('Coba lagi')),
          ],
        ],
      ),
    );
  }
}
