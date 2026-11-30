import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../data/models/trading_plan_model.dart';
import '../providers/trading_plan_providers.dart';

class TradingPlanCard extends ConsumerWidget {
  final String symbol;

  const TradingPlanCard({super.key, required this.symbol});

  static final NumberFormat _priceFormatter = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );
  static final NumberFormat _decimalFormatter =
      NumberFormat.decimalPatternDigits(locale: 'id_ID', decimalDigits: 2);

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

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final horizon = ref.watch(tradingPlanHorizonProvider(symbol));
    final planAsync = ref.watch(
      tradingPlanProvider((symbol: symbol, horizon: horizon)),
    );
    final overlays = ref.watch(tradingPlanOverlayProvider(symbol));

    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            children: [
              const Icon(
                Icons.candlestick_chart_rounded,
                color: AppColors.primaryLight,
                size: 20,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Rencana Trading', style: AppTypography.heading3),
                    Text(
                      'Level teknikal, risiko, dan konfirmasi berbasis aturan.',
                      style: AppTypography.caption,
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: () => ref.invalidate(
                  tradingPlanProvider((symbol: symbol, horizon: horizon)),
                ),
                tooltip: 'Muat ulang rencana trading',
                icon: const Icon(
                  Icons.refresh_rounded,
                  size: 20,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),

          const SizedBox(height: AppSpacing.md),

          // Horizon selector (H1, H5, H20, H60)
          Row(
            children: [
              for (final h in tradingPlanHorizons)
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(
                      right: h == tradingPlanHorizons.last ? 0 : AppSpacing.xs,
                    ),
                    child: InkWell(
                      onTap: () => ref
                          .read(tradingPlanHorizonProvider(symbol).notifier)
                          .state = h,
                      borderRadius: BorderRadius.circular(AppRadius.sm),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: horizon == h
                              ? AppColors.primary
                              : AppColors.surfaceElevated,
                          borderRadius: BorderRadius.circular(AppRadius.sm),
                          border: Border.all(
                            color: horizon == h
                                ? AppColors.primaryLight
                                : AppColors.border,
                          ),
                        ),
                        child: Text(
                          h,
                          style: AppTypography.label.copyWith(
                            color: horizon == h
                                ? AppColors.white
                                : AppColors.textSecondary,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),

          const SizedBox(height: AppSpacing.md),

          // Chart Overlay Toggles
          _buildOverlayToggles(ref, overlays),

          const SizedBox(height: AppSpacing.md),

          planAsync.when(
            loading: () => const Padding(
              padding: EdgeInsets.symmetric(vertical: AppSpacing.xxl),
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (_, _) => _ErrorState(
              onRetry: () => ref.invalidate(
                tradingPlanProvider((symbol: symbol, horizon: horizon)),
              ),
            ),
            data: (plan) => _buildPlanBody(context, plan),
          ),
        ],
      ),
    );
  }

  Widget _buildOverlayToggles(
    WidgetRef ref,
    TradingPlanOverlayState overlays,
  ) {
    final notifier = ref.read(tradingPlanOverlayProvider(symbol).notifier);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Overlay Grafik', style: AppTypography.caption),
        const SizedBox(height: 6),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            _OverlayToggleChip(
              label: 'Entry',
              color: AppColors.chartEntry,
              selected: overlays.showEntry,
              onTap: () => notifier.state =
                  overlays.copyWith(showEntry: !overlays.showEntry),
            ),
            _OverlayToggleChip(
              label: 'Support',
              color: AppColors.chartSupport,
              selected: overlays.showSupport,
              onTap: () => notifier.state =
                  overlays.copyWith(showSupport: !overlays.showSupport),
            ),
            _OverlayToggleChip(
              label: 'Resistance',
              color: AppColors.chartResistance,
              selected: overlays.showResistance,
              onTap: () => notifier.state =
                  overlays.copyWith(showResistance: !overlays.showResistance),
            ),
            _OverlayToggleChip(
              label: 'SL',
              color: AppColors.chartStopLoss,
              selected: overlays.showStopLoss,
              onTap: () => notifier.state =
                  overlays.copyWith(showStopLoss: !overlays.showStopLoss),
            ),
            _OverlayToggleChip(
              label: 'TP',
              color: AppColors.chartTarget,
              selected: overlays.showTakeProfit,
              onTap: () => notifier.state =
                  overlays.copyWith(showTakeProfit: !overlays.showTakeProfit),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildPlanBody(BuildContext context, TradingPlanModel plan) {
    final setup = plan.setup;
    final bias = setup?.bias ?? plan.trend?.direction ?? TradingBias.unknown;
    final status = setup?.status ?? SetupStatus.noValidSetup;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Stale / not current warning banner
        if (plan.isStaleOrNotCurrent) ...[
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: AppColors.warningBackground,
              borderRadius: BorderRadius.circular(AppRadius.md),
              border: Border.all(
                color: AppColors.warning.withValues(alpha: 0.6),
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.warning_amber_rounded,
                  color: AppColors.warning,
                  size: 18,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    'Data tidak terkini — setup tidak dapat dianggap berlaku saat ini',
                    style: AppTypography.bodySmall.copyWith(
                      color: AppColors.warning,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
        ],

        // Bias, Setup Type & Status chips
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            _StatusBadge(
              label: bias.label,
              color: _biasColor(bias),
              bgColor: _biasBgColor(bias),
              icon: _biasIcon(bias),
            ),
            if (setup != null && setup.type != SetupType.none)
              _StatusBadge(
                label: setup.type.label,
                color: AppColors.primaryLight,
                bgColor: AppColors.primary.withValues(alpha: 0.16),
              ),
            _StatusBadge(
              label: status.label,
              color: _statusColor(status),
              bgColor: _statusColor(status).withValues(alpha: 0.14),
            ),
            _StatusBadge(
              label: plan.dataStatus.label,
              color: AppColors.textSecondary,
              bgColor: AppColors.surfaceElevated,
            ),
          ],
        ),

        const SizedBox(height: AppSpacing.md),

        // Key Metrics Row: R/R vs Min & Risk Class
        if (setup != null) ...[
          Row(
            children: [
              Expanded(
                child: _MiniStatBox(
                  label: 'Reward / Risk',
                  value: setup.rewardRisk != null
                      ? '1 : ${_decimalFormatter.format(setup.rewardRisk)}'
                      : 'Tidak tersedia',
                  subtext: setup.minRewardRisk != null
                      ? 'Min 1 : ${_decimalFormatter.format(setup.minRewardRisk)}'
                      : null,
                  valueColor: setup.attractive == true
                      ? AppColors.positive
                      : setup.attractive == false
                      ? AppColors.warning
                      : AppColors.textPrimary,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: _MiniStatBox(
                  label: 'Kelas Risiko',
                  value: setup.riskClass.label,
                  subtext: plan.atrPct != null
                      ? 'ATR ${_decimalFormatter.format(plan.atrPct)}%'
                      : null,
                  valueColor: _riskColor(setup.riskClass),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
        ],

        // Entry Zone & Stop Loss
        _SectionBox(
          title: 'Level Eksekusi',
          children: [
            _LevelRow(
              dotColor: AppColors.chartEntry,
              label: 'Zona Entry',
              value: _formatZone(setup?.entryZone?.low, setup?.entryZone?.high),
            ),
            const Divider(height: 16, color: AppColors.border),
            _LevelRow(
              dotColor: AppColors.chartStopLoss,
              label: 'Stop Loss',
              value: setup?.stopLoss?.price != null
                  ? _priceFormatter.format(setup!.stopLoss!.price)
                  : 'Tidak tersedia',
              trailing: setup?.stopLoss?.distancePct != null
                  ? '-${_decimalFormatter.format(setup!.stopLoss!.distancePct!.abs())}%'
                  : null,
              subtitle: setup?.stopLoss?.basis,
              valueColor: AppColors.chartStopLoss,
            ),
          ],
        ),

        const SizedBox(height: AppSpacing.md),

        // Take Profits (TP1 / TP2 / TP3)
        if (setup != null && setup.takeProfits.isNotEmpty) ...[
          _SectionBox(
            title: 'Target Profit',
            children: [
              for (int i = 0; i < setup.takeProfits.length; i++) ...[
                if (i > 0) const Divider(height: 14, color: AppColors.border),
                _LevelRow(
                  dotColor: AppColors.chartTarget,
                  label: setup.takeProfits[i].label,
                  value: setup.takeProfits[i].price != null
                      ? _priceFormatter.format(setup.takeProfits[i].price)
                      : 'Tidak tersedia',
                  trailing: setup.takeProfits[i].rewardRisk != null
                      ? 'R/R ${_decimalFormatter.format(setup.takeProfits[i].rewardRisk)}x'
                      : null,
                  subtitle: setup.takeProfits[i].basis,
                  valueColor: AppColors.chartTarget,
                ),
              ],
            ],
          ),
          const SizedBox(height: AppSpacing.md),
        ],

        // Support (S1/S2) & Resistance (R1/R2)
        if (plan.supports.isNotEmpty || plan.resistances.isNotEmpty) ...[
          _SectionBox(
            title: 'Support & Resistance',
            children: [
              for (int i = 0; i < plan.supports.take(2).length; i++) ...[
                if (i > 0) const Divider(height: 14, color: AppColors.border),
                _buildZoneItem(
                  plan.supports[i],
                  dotColor: AppColors.chartSupport,
                ),
              ],
              if (plan.supports.isNotEmpty && plan.resistances.isNotEmpty)
                const Divider(height: 16, color: AppColors.border),
              for (int i = 0; i < plan.resistances.take(2).length; i++) ...[
                if (i > 0) const Divider(height: 14, color: AppColors.border),
                _buildZoneItem(
                  plan.resistances[i],
                  dotColor: AppColors.chartResistance,
                ),
              ],
            ],
          ),
          const SizedBox(height: AppSpacing.md),
        ],

        // Confirmation checklist
        if (setup != null && setup.confirmation.isNotEmpty) ...[
          _SectionBox(
            title: setup.confirmationMet
                ? 'Konfirmasi (Terpenuhi)'
                : 'Daftar Konfirmasi',
            children: [
              for (final item in setup.confirmation)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        setup.confirmationMet
                            ? Icons.check_circle_rounded
                            : Icons.radio_button_unchecked_rounded,
                        size: 16,
                        color: setup.confirmationMet
                            ? AppColors.positive
                            : AppColors.warning,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Text(item, style: AppTypography.bodySmall),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
        ],

        // Invalidation
        if (setup?.invalidation != null &&
            setup!.invalidation!.trim().isNotEmpty) ...[
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: AppColors.negativeBackground.withValues(alpha: 0.55),
              borderRadius: BorderRadius.circular(AppRadius.md),
              border: Border.all(
                color: AppColors.negative.withValues(alpha: 0.4),
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.gpp_bad_outlined,
                  color: AppColors.negative,
                  size: 18,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Invalidasi Setup',
                        style: AppTypography.label.copyWith(
                          color: AppColors.negative,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        setup.invalidation!,
                        style: AppTypography.bodySmall.copyWith(
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
        ],

        // Evidence list
        if (plan.evidence.isNotEmpty) ...[
          _SectionBox(
            title: 'Dasar & Bukti Teknikal',
            children: [
              for (final ev in plan.evidence)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.check_rounded,
                        size: 16,
                        color: AppColors.primaryLight,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Text(ev, style: AppTypography.bodySmall),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
        ],

        // Collapsible AI Explanation
        if (plan.aiExplanation != null) ...[
          _CollapsibleAiExplanation(ai: plan.aiExplanation!),
          const SizedBox(height: AppSpacing.md),
        ],

        // Warnings from backend
        if (plan.warnings.isNotEmpty) ...[
          for (final w in plan.warnings)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.info_outline_rounded,
                    size: 14,
                    color: AppColors.warning,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      w,
                      style: AppTypography.caption.copyWith(
                        color: AppColors.warning,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: AppSpacing.sm),
        ],

        // Footer: metadata, methodology, assumptions, disclaimer
        _buildFooter(plan),
      ],
    );
  }

  Widget _buildZoneItem(PriceZoneModel zone, {required Color dotColor}) {
    final rangeStr = _formatZone(zone.low, zone.high);
    final touchesStr = zone.touches != null ? '${zone.touches}x sentuhan' : null;
    return _LevelRow(
      dotColor: dotColor,
      label: zone.label.isEmpty ? 'Zona' : zone.label,
      value: rangeStr,
      trailing: touchesStr,
      subtitle: zone.basis,
      valueColor: dotColor,
    );
  }

  Widget _buildFooter(TradingPlanModel plan) {
    final timestamp = plan.lastBarTimestamp ?? plan.analysisTimestamp;
    final metaParts = <String>[
      if (plan.source != null) 'Sumber: ${plan.source}',
      if (timestamp != null) 'Data: ${_formatDateTime(timestamp)}',
      if (plan.methodologyVersion != null) 'Metodologi: ${plan.methodologyVersion}',
      if (plan.timeframe != null) 'Timeframe: ${plan.timeframe}',
    ];

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.inputBackground,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.7)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (metaParts.isNotEmpty) ...[
            Text(
              metaParts.join(' • '),
              style: AppTypography.caption.copyWith(height: 1.4),
            ),
            const SizedBox(height: 6),
          ],
          if (plan.assumptions.isNotEmpty) ...[
            Text(
              'Asumsi:',
              style: AppTypography.caption.copyWith(
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 2),
            for (final a in plan.assumptions)
              Text(
                '• $a',
                style: AppTypography.caption.copyWith(height: 1.35),
              ),
            const SizedBox(height: 8),
          ],
          Text(
            plan.disclaimer != null && plan.disclaimer!.trim().isNotEmpty
                ? plan.disclaimer!
                : 'Informasi analitis, bukan saran investasi.',
            style: AppTypography.caption.copyWith(
              color: AppColors.textSecondary,
              fontStyle: FontStyle.italic,
            ),
          ),
        ],
      ),
    );
  }

  String _formatZone(double? low, double? high) {
    if (low == null && high == null) return 'Tidak tersedia';
    if (low != null && high != null) {
      if ((high - low).abs() < 0.01) return _priceFormatter.format(low);
      return '${_priceFormatter.format(low)} – ${_priceFormatter.format(high)}';
    }
    return _priceFormatter.format(low ?? high);
  }

  String _formatDateTime(DateTime dt) {
    final local = dt.toLocal();
    final m = _idMonths[(local.month - 1).clamp(0, 11)];
    final hh = local.hour.toString().padLeft(2, '0');
    final mm = local.minute.toString().padLeft(2, '0');
    return '${local.day} $m ${local.year}, $hh:$mm';
  }

  Color _biasColor(TradingBias bias) {
    switch (bias) {
      case TradingBias.bullish:
        return AppColors.positive;
      case TradingBias.neutral:
        return AppColors.warning;
      case TradingBias.bearish:
        return AppColors.negative;
      case TradingBias.unknown:
        return AppColors.textSecondary;
    }
  }

  Color _biasBgColor(TradingBias bias) {
    switch (bias) {
      case TradingBias.bullish:
        return AppColors.positiveBackground;
      case TradingBias.neutral:
        return AppColors.warningBackground;
      case TradingBias.bearish:
        return AppColors.negativeBackground;
      case TradingBias.unknown:
        return AppColors.surfaceElevated;
    }
  }

  IconData _biasIcon(TradingBias bias) {
    switch (bias) {
      case TradingBias.bullish:
        return Icons.trending_up_rounded;
      case TradingBias.neutral:
        return Icons.trending_flat_rounded;
      case TradingBias.bearish:
        return Icons.trending_down_rounded;
      case TradingBias.unknown:
        return Icons.help_outline_rounded;
    }
  }

  Color _statusColor(SetupStatus status) {
    switch (status) {
      case SetupStatus.setupAvailable:
      case SetupStatus.breakoutConfirmed:
      case SetupStatus.targetReached:
        return AppColors.positive;
      case SetupStatus.waitForConfirmation:
      case SetupStatus.entryZoneApproaching:
      case SetupStatus.retestInProgress:
        return AppColors.warning;
      case SetupStatus.stopLossHit:
      case SetupStatus.setupInvalidated:
        return AppColors.negative;
      case SetupStatus.noValidSetup:
      case SetupStatus.unknown:
        return AppColors.textSecondary;
    }
  }

  Color _riskColor(RiskClass risk) {
    switch (risk) {
      case RiskClass.rendah:
        return AppColors.positive;
      case RiskClass.sedang:
        return AppColors.warning;
      case RiskClass.tinggi:
        return AppColors.negative;
      case RiskClass.unknown:
        return AppColors.textSecondary;
    }
  }
}

class _OverlayToggleChip extends StatelessWidget {
  final String label;
  final Color color;
  final bool selected;
  final VoidCallback onTap;

  const _OverlayToggleChip({
    required this.label,
    required this.color,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.full),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
        decoration: BoxDecoration(
          color: selected
              ? color.withValues(alpha: 0.16)
              : AppColors.inputBackground,
          borderRadius: BorderRadius.circular(AppRadius.full),
          border: Border.all(
            color: selected ? color : AppColors.border,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 7,
              height: 7,
              decoration: BoxDecoration(
                color: selected ? color : AppColors.textMuted,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 5),
            Text(
              label,
              style: AppTypography.label.copyWith(
                color: selected ? AppColors.textPrimary : AppColors.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  final String label;
  final Color color;
  final Color bgColor;
  final IconData? icon;

  const _StatusBadge({
    required this.label,
    required this.color,
    required this.bgColor,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(AppRadius.full),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: color),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: AppTypography.label.copyWith(color: color),
          ),
        ],
      ),
    );
  }
}

class _MiniStatBox extends StatelessWidget {
  final String label;
  final String value;
  final String? subtext;
  final Color valueColor;

  const _MiniStatBox({
    required this.label,
    required this.value,
    this.subtext,
    required this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surfaceSecondary,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: AppTypography.caption),
          const SizedBox(height: 4),
          Text(
            value,
            style: AppTypography.body.copyWith(
              color: valueColor,
              fontWeight: FontWeight.w700,
            ),
          ),
          if (subtext != null) ...[
            const SizedBox(height: 2),
            Text(subtext!, style: AppTypography.caption),
          ],
        ],
      ),
    );
  }
}

class _SectionBox extends StatelessWidget {
  final String title;
  final List<Widget> children;

  const _SectionBox({required this.title, required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surfaceSecondary.withValues(alpha: 0.65),
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: AppTypography.label.copyWith(
              color: AppColors.primaryLight,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          ...children,
        ],
      ),
    );
  }
}

class _LevelRow extends StatelessWidget {
  final Color dotColor;
  final String label;
  final String value;
  final String? trailing;
  final String? subtitle;
  final Color? valueColor;

  const _LevelRow({
    required this.dotColor,
    required this.label,
    required this.value,
    this.trailing,
    this.subtitle,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle),
            ),
            const SizedBox(width: 8),
            Text(
              label,
              style: AppTypography.bodySmall.copyWith(
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
            const Spacer(),
            Text(
              value,
              style: AppTypography.bodySmall.copyWith(
                color: valueColor ?? AppColors.textPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
            if (trailing != null) ...[
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.surfaceElevated,
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  trailing!,
                  style: AppTypography.caption.copyWith(
                    color: AppColors.textSecondary,
                    fontSize: 10,
                  ),
                ),
              ),
            ],
          ],
        ),
        if (subtitle != null && subtitle!.trim().isNotEmpty) ...[
          const SizedBox(height: 3),
          Padding(
            padding: const EdgeInsets.only(left: 16),
            child: Text(subtitle!, style: AppTypography.caption),
          ),
        ],
      ],
    );
  }
}

class _CollapsibleAiExplanation extends StatefulWidget {
  final AiExplanationModel ai;

  const _CollapsibleAiExplanation({required this.ai});

  @override
  State<_CollapsibleAiExplanation> createState() =>
      _CollapsibleAiExplanationState();
}

class _CollapsibleAiExplanationState extends State<_CollapsibleAiExplanation> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final text = widget.ai.explanation?.trim();
    final displayText = (text != null && text.isNotEmpty)
        ? text
        : (widget.ai.aiNarrativeAvailable
              ? 'Penjelasan AI tidak tersedia.'
              : 'Narasi AI tidak tersedia untuk saat ini.');

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceSecondary.withValues(alpha: 0.65),
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(
          color: AppColors.aiViolet.withValues(alpha: 0.35),
        ),
      ),
      child: Column(
        children: [
          InkWell(
            onTap: () => setState(() => _expanded = !_expanded),
            borderRadius: BorderRadius.circular(AppRadius.md),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: 10,
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.auto_awesome_rounded,
                    size: 16,
                    color: AppColors.aiViolet,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      widget.ai.aiNarrativeAvailable
                          ? 'Penjelasan AI'
                          : 'Penjelasan AI (Tidak Aktif)',
                      style: AppTypography.bodySmall.copyWith(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Icon(
                    _expanded
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
                    color: AppColors.textSecondary,
                    size: 20,
                  ),
                ],
              ),
            ),
          ),
          if (_expanded)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                0,
                AppSpacing.md,
                AppSpacing.md,
              ),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  displayText,
                  style: AppTypography.bodySmall.copyWith(
                    color: widget.ai.aiNarrativeAvailable
                        ? AppColors.textPrimary
                        : AppColors.textMuted,
                    height: 1.5,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  final VoidCallback onRetry;

  const _ErrorState({required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
      child: Center(
        child: Column(
          children: [
            const Icon(
              Icons.cloud_off_rounded,
              color: AppColors.textMuted,
              size: 28,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Rencana trading belum dapat dimuat.',
              style: AppTypography.bodySmall,
              textAlign: TextAlign.center,
            ),
            TextButton(onPressed: onRetry, child: const Text('Coba lagi')),
          ],
        ),
      ),
    );
  }
}
