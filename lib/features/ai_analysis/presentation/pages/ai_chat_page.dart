import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../market/presentation/providers/market_providers.dart';
import '../../../trading_plan/presentation/widgets/trading_plan_card.dart';
import '../../data/datasources/ai_remote_data_source.dart';

final aiRemoteDataSourceProvider = Provider<AiRemoteDataSource>((ref) {
  return AiRemoteDataSource(dio: ref.watch(marketDioProvider));
});

final aiStatusProvider = FutureProvider<Map<String, dynamic>>((ref) async {
  final response = await ref
      .watch(marketDioProvider)
      .get<Map<String, dynamic>>('/ai/status');
  final data = response.data;
  if (data == null) {
    throw const FormatException('Status layanan AI tidak tersedia.');
  }
  return data;
});

class AiChatPage extends ConsumerStatefulWidget {
  const AiChatPage({super.key});

  @override
  ConsumerState<AiChatPage> createState() => _AiChatPageState();
}

class _AiChatPageState extends ConsumerState<AiChatPage> {
  static const _suggestions = [
    ('Peluang Pasar', 'Ringkas kondisi pasar dari data terbaru'),
    ('Strategi Singkat', 'Jelaskan indikator teknikal saham'),
    ('Analisis Saham', 'Analisis saham BBCA'),
    ('Risiko & Indikator', 'Jelaskan risiko saham BBCA'),
  ];

  final _controller = TextEditingController();
  final _scrollController = ScrollController();
  final List<_ChatMessage> _messages = [];
  bool _sending = false;
  String? _errorMessage;
  String? _lastFailedMessage;
  static final _number = NumberFormat.decimalPattern('id_ID');
  static final _currency = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _sendMessage([
    String? suggestion,
    bool appendUserMessage = true,
  ]) async {
    final message = (suggestion ?? _controller.text).trim();
    if (message.length < 2 || _sending) return;

    if (appendUserMessage) _controller.clear();
    setState(() {
      if (appendUserMessage) {
        _messages.add(_ChatMessage(text: message, isUser: true));
      }
      _sending = true;
      _errorMessage = null;
      _lastFailedMessage = null;
    });

    try {
      final reply = await ref
          .read(aiRemoteDataSourceProvider)
          .sendMessage(message);
      if (!mounted) return;
      setState(() {
        _messages.add(
          _ChatMessage(
            text: reply.text,
            isUser: false,
            symbol: reply.symbol,
            quantitative: reply.quantitative,
            candidates: reply.candidates,
            timestamp: reply.timestamp,
            source: reply.source,
            aiNarrativeAvailable: reply.aiNarrativeAvailable,
          ),
        );
        _sending = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _sending = false;
        _errorMessage =
            'Jawaban belum dapat dimuat. Periksa koneksi lalu coba lagi.';
        _lastFailedMessage = message;
      });
    }
    _scrollToLatest();
  }

  void _scrollToLatest() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            Expanded(
              child: ListView(
                controller: _scrollController,
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.pageHorizontal,
                  AppSpacing.md,
                  AppSpacing.pageHorizontal,
                  AppSpacing.lg,
                ),
                children: [
                  _buildIntro(),
                  _buildProviderConfigHint(),
                  if (_messages.isEmpty) ...[
                    const SizedBox(height: AppSpacing.xl),
                    Text('Coba tanyakan', style: AppTypography.heading2),
                    const SizedBox(height: AppSpacing.md),
                    _buildSuggestions(),
                  ],
                  for (final message in _messages) _buildMessage(message),
                  if (_sending) _buildLoadingMessage(),
                  if (_errorMessage != null) _buildError(),
                ],
              ),
            ),
            _buildComposer(),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.pageHorizontal,
        AppSpacing.md,
        AppSpacing.pageHorizontal,
        AppSpacing.sm,
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
            child: const Icon(
              Icons.auto_awesome_rounded,
              color: AppColors.primaryLight,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('StockTech AI', style: AppTypography.heading2),
                Text('Analisis saham berbasis data', style: AppTypography.caption),
              ],
            ),
          ),
          _buildProviderStatus(),
        ],
      ),
    );
  }

  Widget _buildProviderStatus() {
    final status = ref.watch(aiStatusProvider);
    final configured = status.valueOrNull?['groq_configured'] == true;
    final connected = status.hasValue;
    final disconnected = status.hasError;
    final color = configured
        ? AppColors.positive
        : disconnected
        ? AppColors.negative
        : connected
        ? AppColors.warning
        : AppColors.textMuted;
    final label = configured
        ? 'GROQ AKTIF'
        : disconnected
        ? 'API TIDAK TERHUBUNG'
        : connected
        ? 'GROQ BELUM DIATUR'
        : 'MEMERIKSA';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .12),
        borderRadius: BorderRadius.circular(AppRadius.full),
        border: Border.all(color: color.withValues(alpha: .35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 8,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildIntro() {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.xl),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF4934A5),
            AppColors.surfaceElevated,
            AppColors.surface,
          ],
        ),
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(
          color: AppColors.borderHighlight.withValues(alpha: .4),
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: .12),
            blurRadius: 22,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: AppColors.primaryLight.withValues(alpha: .2),
                  borderRadius: BorderRadius.circular(AppRadius.md),
                ),
                child: const Icon(
                  Icons.auto_awesome_rounded,
                  color: AppColors.primaryLight,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text(
                  'Riset saham lebih terarah',
                  style: AppTypography.heading3,
                ),
              ),
              const Icon(
                Icons.show_chart_rounded,
                color: AppColors.positive,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            'Tanyakan saham BEI. Python menghitung indikator dan risiko dari '
            'histori Yahoo Finance; Groq membantu menjelaskan hasilnya.',
            style: AppTypography.bodySmall.copyWith(height: 1.6),
          ),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: const [
              _ProviderTag(
                icon: Icons.candlestick_chart_rounded,
                label: 'DATA HISTORIS',
              ),
              _ProviderTag(
                icon: Icons.analytics_outlined,
                label: 'ANALISIS PYTHON',
              ),
              _ProviderTag(
                icon: Icons.auto_awesome,
                label: 'GROQ AI',
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            'Data dapat tertunda dan tidak mencakup seluruh informasi BEI. '
            'Bukan rekomendasi investasi.',
            style: AppTypography.caption,
          ),
        ],
      ),
    );
  }

  Widget _buildProviderConfigHint() {
    final status = ref.watch(aiStatusProvider);
    if (status.valueOrNull?['groq_configured'] != false) {
      return const SizedBox.shrink();
    }

    return Container(
      margin: const EdgeInsets.only(top: AppSpacing.md),
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.warningBackground.withValues(alpha: .65),
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: AppColors.warning.withValues(alpha: .3)),
      ),
      child: Text(
        'Groq belum dikonfigurasi. Analisis kuantitatif tetap dihitung di backend; '
        'penjelasan AI aktif setelah GROQ_API_KEY diatur pada backend/.env.',
        style: AppTypography.caption.copyWith(
          color: AppColors.warning,
          height: 1.4,
        ),
      ),
    );
  }

  Widget _buildSuggestions() {
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisSpacing: AppSpacing.md,
      mainAxisSpacing: AppSpacing.md,
      childAspectRatio: 1.65,
      children: [
        for (final suggestion in _suggestions)
          InkWell(
            onTap: () => _sendMessage(suggestion.$2),
            borderRadius: BorderRadius.circular(AppRadius.lg),
            child: Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(AppRadius.lg),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.auto_awesome_outlined,
                    color: AppColors.primaryLight,
                    size: 19,
                  ),
                  const SizedBox(height: 7),
                  Text(
                    suggestion.$1,
                    style: AppTypography.body.copyWith(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    suggestion.$2,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.caption,
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildMessage(_ChatMessage message) {
    final alignment = message.isUser
        ? Alignment.centerRight
        : Alignment.centerLeft;
    final color = message.isUser ? AppColors.primaryDark : AppColors.surface;

    return Align(
      alignment: alignment,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 620),
        margin: const EdgeInsets.only(top: AppSpacing.md),
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          border: Border.all(
            color: message.isUser ? AppColors.primary : AppColors.border,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              message.text,
              style: AppTypography.body.copyWith(height: 1.45),
            ),
            if (message.quantitative != null) ...[
              const SizedBox(height: AppSpacing.md),
              _buildQuantitativeCard(message),
            ],
            if (!message.isUser &&
                message.symbol != null &&
                message.symbol!.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.sm),
              _AiTradingPlanQuickAction(symbol: message.symbol!),
            ],
            if (message.candidates.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.md),
              _buildCandidates(message.candidates),
            ],
            if (!message.isUser) ...[
              if (!message.aiNarrativeAvailable) ...[
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'Penjelasan AI tidak tersedia; hasil kuantitatif tetap berasal dari backend.',
                  style: AppTypography.caption.copyWith(
                    color: AppColors.warning,
                  ),
                ),
              ],
              if (message.source != null || message.timestamp != null) ...[
                const SizedBox(height: AppSpacing.sm),
                Text(
                  [
                    if (message.source != null) 'Sumber ${message.source}',
                    if (message.timestamp != null) message.timestamp!,
                  ].join(' • '),
                  style: AppTypography.caption.copyWith(fontSize: 9),
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildQuantitativeCard(_ChatMessage message) {
    final quantitative = message.quantitative!;
    final indicators = quantitative['indicators'] is Map
        ? Map<String, dynamic>.from(quantitative['indicators'] as Map)
        : const <String, dynamic>{};
    final levels = quantitative['levels'] is Map
        ? Map<String, dynamic>.from(quantitative['levels'] as Map)
        : const <String, dynamic>{};
    final risk = quantitative['risk'] is Map
        ? Map<String, dynamic>.from(quantitative['risk'] as Map)
        : const <String, dynamic>{};

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.background.withValues(alpha: .55),
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            message.symbol == null
                ? 'Ringkasan kuantitatif'
                : 'Analisis ${message.symbol}',
            style: AppTypography.heading3,
          ),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              _MetricChip(
                label: 'Arah',
                value: quantitative['direction']?.toString() ?? '—',
              ),
              _MetricChip(
                label: 'Skor teknikal',
                value: quantitative['score']?.toString() ?? '—',
              ),
              _MetricChip(
                label: 'Harga terakhir',
                value: _formatCurrency(quantitative['latest_close']),
              ),
              _MetricChip(
                label: 'RSI (14)',
                value: _formatNumber(indicators['rsi14']),
              ),
              _MetricChip(
                label: 'Support',
                value: _formatCurrency(levels['support']),
              ),
              _MetricChip(
                label: 'Resistance',
                value: _formatCurrency(levels['resistance']),
              ),
              _MetricChip(
                label: 'Risiko',
                value: risk['risk_level']?.toString() ?? '—',
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCandidates(List<Map<String, dynamic>> candidates) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Kandidat berdasarkan data tersedia',
          style: AppTypography.heading3,
        ),
        const SizedBox(height: AppSpacing.xs),
        for (final candidate in candidates)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    candidate['symbol']?.toString() ?? '—',
                    style: AppTypography.body.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Text(
                  _formatCurrency(candidate['close']),
                  style: AppTypography.caption,
                ),
                const SizedBox(width: AppSpacing.sm),
                Text(
                  candidate['direction']?.toString() ?? '—',
                  style: AppTypography.caption.copyWith(
                    color: candidate['direction'] == 'Bullish'
                        ? AppColors.positive
                        : AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  String _formatCurrency(dynamic value) {
    if (value is! num) return '—';
    return _currency.format(value);
  }

  String _formatNumber(dynamic value) {
    if (value is! num) return '—';
    return _number.format(value);
  }

  Widget _buildLoadingMessage() {
    return const Align(
      alignment: Alignment.centerLeft,
      child: Padding(
        padding: EdgeInsets.all(AppSpacing.md),
        child: SizedBox(
          width: 20,
          height: 20,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      ),
    );
  }

  Widget _buildError() {
    return Container(
      margin: const EdgeInsets.only(top: AppSpacing.md),
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.negativeBackground,
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _errorMessage!,
            style: AppTypography.bodySmall.copyWith(color: AppColors.negative),
          ),
          TextButton(
            onPressed: _lastFailedMessage == null
                ? null
                : () => _sendMessage(_lastFailedMessage, false),
            child: const Text('Coba lagi'),
          ),
        ],
      ),
    );
  }

  Widget _buildComposer() {
    return Container(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.pageHorizontal,
        AppSpacing.md,
        AppSpacing.pageHorizontal,
        AppSpacing.md,
      ),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _controller,
              minLines: 1,
              maxLines: 4,
              textInputAction: TextInputAction.send,
              onSubmitted: (_) => _sendMessage(),
              decoration: const InputDecoration(
                hintText: 'Tanya seputar saham...',
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          IconButton.filled(
            onPressed: _sending ? null : () => _sendMessage(),
            tooltip: 'Kirim pertanyaan',
            icon: const Icon(Icons.send_rounded),
          ),
        ],
      ),
    );
  }
}

class _ChatMessage {
  final String text;
  final bool isUser;
  final String? symbol;
  final Map<String, dynamic>? quantitative;
  final List<Map<String, dynamic>> candidates;
  final String? timestamp;
  final String? source;
  final bool aiNarrativeAvailable;

  const _ChatMessage({
    required this.text,
    required this.isUser,
    this.symbol,
    this.quantitative,
    this.candidates = const [],
    this.timestamp,
    this.source,
    this.aiNarrativeAvailable = true,
  });
}

class _MetricChip extends StatelessWidget {
  final String label;
  final String value;

  const _MetricChip({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.sm),
      ),
      child: Text('$label: $value', style: AppTypography.caption),
    );
  }
}

class _ProviderTag extends StatelessWidget {
  final IconData icon;
  final String label;

  const _ProviderTag({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: AppColors.background.withValues(alpha: .35),
        borderRadius: BorderRadius.circular(AppRadius.full),
        border: Border.all(color: AppColors.borderHighlight.withValues(alpha: .5)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: AppColors.primaryLight),
          const SizedBox(width: 5),
          Text(
            label,
            style: AppTypography.label.copyWith(
              color: AppColors.textPrimary,
              fontSize: 8,
            ),
          ),
        ],
      ),
    );
  }
}

class _AiTradingPlanQuickAction extends StatefulWidget {
  final String symbol;

  const _AiTradingPlanQuickAction({required this.symbol});

  @override
  State<_AiTradingPlanQuickAction> createState() =>
      _AiTradingPlanQuickActionState();
}

class _AiTradingPlanQuickActionState extends State<_AiTradingPlanQuickAction> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.xs,
          children: [
            OutlinedButton.icon(
              onPressed: () => setState(() => _expanded = !_expanded),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.primaryLight,
                side: const BorderSide(color: AppColors.borderHighlight),
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: 8,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadius.full),
                ),
              ),
              icon: Icon(
                _expanded
                    ? Icons.expand_less_rounded
                    : Icons.candlestick_chart_rounded,
                size: 16,
              ),
              label: Text(
                _expanded
                    ? 'Tutup Trading Plan ${widget.symbol}'
                    : 'Trading Plan ${widget.symbol}',
                style: AppTypography.caption.copyWith(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            TextButton.icon(
              onPressed: () => context.push(AppRoutes.stock(widget.symbol)),
              style: TextButton.styleFrom(
                foregroundColor: AppColors.accentBlue,
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: 8,
                ),
              ),
              icon: const Icon(Icons.open_in_new_rounded, size: 15),
              label: Text(
                'Buka Grafik ${widget.symbol}',
                style: AppTypography.caption.copyWith(
                  color: AppColors.accentBlue,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
        if (_expanded) ...[
          const SizedBox(height: AppSpacing.sm),
          TradingPlanCard(symbol: widget.symbol),
        ],
      ],
    );
  }
}
