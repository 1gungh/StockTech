import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../onboarding/domain/entities/risk_profile.dart';
import '../../domain/entities/user_profile.dart';

Future<String?> showEditDisplayNameDialog(
  BuildContext context, {
  required String currentName,
}) {
  return showDialog<String>(
    context: context,
    builder: (context) => _EditDisplayNameDialog(currentName: currentName),
  );
}

class _EditDisplayNameDialog extends StatefulWidget {
  final String currentName;

  const _EditDisplayNameDialog({required this.currentName});

  @override
  State<_EditDisplayNameDialog> createState() => _EditDisplayNameDialogState();
}

class _EditDisplayNameDialogState extends State<_EditDisplayNameDialog> {
  late final TextEditingController _controller;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.currentName);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final trimmed = _controller.text.trim();
    if (trimmed.length < 2) {
      setState(() {
        _errorText = 'Nama minimal 2 karakter.';
      });
      return;
    }
    Navigator.of(context).pop(trimmed);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        side: const BorderSide(color: AppColors.border),
      ),
      title: const Text('Ubah Nama Profil', style: AppTypography.heading3),
      content: TextField(
        controller: _controller,
        autofocus: true,
        textCapitalization: TextCapitalization.words,
        style: AppTypography.body,
        onSubmitted: (_) => _submit(),
        decoration: InputDecoration(
          hintText: 'Masukkan nama lengkap',
          hintStyle: AppTypography.bodySmall.copyWith(
            color: AppColors.textMuted,
          ),
          errorText: _errorText,
          filled: true,
          fillColor: AppColors.inputBackground,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppRadius.md),
            borderSide: const BorderSide(color: AppColors.border),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppRadius.md),
            borderSide: const BorderSide(color: AppColors.border),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppRadius.md),
            borderSide: const BorderSide(color: AppColors.primary, width: 1.4),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text(
            'Batal',
            style: TextStyle(color: AppColors.textSecondary),
          ),
        ),
        ElevatedButton(
          onPressed: _submit,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: AppColors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
          ),
          child: const Text('Simpan'),
        ),
      ],
    );
  }
}

Future<RiskTolerance?> showRiskToleranceSheet(
  BuildContext context, {
  required RiskTolerance current,
}) {
  return _showOptionBottomSheet<RiskTolerance>(
    context: context,
    title: 'Pilih Profil Risiko',
    subtitle:
        'Profil risiko memengaruhi rekomendasi ukuran posisi dan batas stop-loss pada Trading Plan.',
    options: [
      for (final item in RiskTolerance.values)
        _SheetOption<RiskTolerance>(
          value: item,
          title: item.labelId,
          description: item.descriptionId,
          selected: item == current,
        ),
    ],
  );
}

Future<ProfileHorizon?> showHorizonSheet(
  BuildContext context, {
  required ProfileHorizon current,
}) {
  return _showOptionBottomSheet<ProfileHorizon>(
    context: context,
    title: 'Pilih Horizon Default',
    subtitle:
        'Horizon diukur dalam jumlah hari perdagangan (hari bursa) untuk proyeksi dan sinyal.',
    options: [
      for (final item in ProfileHorizon.values)
        _SheetOption<ProfileHorizon>(
          value: item,
          title: item.title,
          description: item.description,
          selected: item == current,
        ),
    ],
  );
}

Future<StrategyMode?> showStrategyModeSheet(
  BuildContext context, {
  required StrategyMode current,
}) {
  return _showOptionBottomSheet<StrategyMode>(
    context: context,
    title: 'Pilih Mode Strategi',
    subtitle:
        'Menentukan pendekatan penyusunan sinyal dan parameter strategi default.',
    options: [
      for (final item in StrategyMode.values)
        _SheetOption<StrategyMode>(
          value: item,
          title: item.label,
          description: item.description,
          selected: item == current,
        ),
    ],
  );
}

Future<void> showChangePasswordUnavailableDialog(BuildContext context) {
  return showDialog<void>(
    context: context,
    builder: (context) {
      return AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          side: const BorderSide(color: AppColors.border),
        ),
        title: const Text('Ubah Kata Sandi', style: AppTypography.heading3),
        content: const Text(
          'Fitur ubah kata sandi langsung dari aplikasi belum tersedia pada versi ini karena layanan server belum mendukung penggantian kata sandi mandiri.',
          style: AppTypography.bodySmall,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text(
              'Mengerti',
              style: TextStyle(color: AppColors.primaryLight),
            ),
          ),
        ],
      );
    },
  );
}

Future<void> showMethodologySheet(BuildContext context) {
  return _showInfoBottomSheet(
    context: context,
    title: 'Metodologi & Versi Model',
    badgeText: 'tp-1.0.0',
    sections: const [
      _InfoSectionData(
        heading: 'Versi Mesin Analitik',
        body:
            '• Trading Plan Methodology: tp-1.0.0\n'
            '• Backtest Engine: bt-2.0.0\n'
            '• Monte Carlo Simulation: mc-1.0.0',
      ),
      _InfoSectionData(
        heading: 'Pemisahan Perhitungan & Penjelasan AI',
        body:
            'Seluruh perhitungan angka — termasuk indikator teknikal, level support/resistance, rencana entry/stop-loss/target, hasil backtest, dan distribusi simulasi Monte Carlo — dihitung secara deterministik oleh mesin kuantitatif Python di server.\n\n'
            'Model bahasa (Groq LLM) hanya digunakan untuk menyusun penjelasan naratif dari angka yang sudah dihitung, bukan untuk menebak harga atau menghitung metrik finansial.',
      ),
    ],
  );
}

Future<void> showDataSourceSheet(BuildContext context) {
  return _showInfoBottomSheet(
    context: context,
    title: 'Sumber & Kualitas Data',
    badgeText: 'YFinance · EOD',
    sections: const [
      _InfoSectionData(
        heading: 'Penyedia Data Pasar Saat Ini',
        body:
            'StockTech saat ini menggunakan YFinance sebagai penyedia data pasar. Sumber ini bersifat tidak resmi (unofficial), tertunda / End-of-Day (EOD), bukan data real-time, dan cakupan seluruh emiten IDX masih dalam tahap verifikasi.',
      ),
      _InfoSectionData(
        heading: 'Status Kesegaran Data',
        body:
            '• Fresh / EOD Terbaru: Data penutupan hari bursa terakhir telah tersinkronisasi.\n'
            '• Delayed: Data memiliki jeda waktu dibandingkan pasar berjalan.\n'
            '• Stale / Terbatas: Data historis belum diperbarui atau belum lengkap untuk emiten tertentu.',
      ),
      _InfoSectionData(
        heading: 'Implikasi Penggunaan',
        body:
            'Selalu cocokkan harga terkini, likuiditas, dan aksi korporasi pada aplikasi sekuritas resmi sebelum mengambil keputusan transaksi.',
      ),
    ],
  );
}

Future<void> showDisclaimerSheet(BuildContext context) {
  return _showInfoBottomSheet(
    context: context,
    title: 'Disclaimer & Ketentuan',
    badgeText: 'Bukan Nasihat Investasi',
    sections: const [
      _InfoSectionData(
        heading: 'Sistem Pendukung Keputusan',
        body:
            'StockTech adalah sistem pendukung keputusan analitis berbasis data historis dan indikator kuantitatif. StockTech bukan perusahaan sekuritas, bukan pialang (broker), dan tidak memberikan nasihat investasi, rekomendasi beli/jual yang mengikat, maupun pengelolaan dana.',
      ),
      _InfoSectionData(
        heading: 'Keterbatasan Simulasi & Proyeksi',
        body:
            'Hasil backtest, proyeksi AI, dan simulasi Monte Carlo merupakan estimasi matematis berdasarkan data masa lalu. Kinerja historis dan hasil simulasi tidak menjamin hasil di masa mendatang.',
      ),
      _InfoSectionData(
        heading: 'Tanggung Jawab Pengguna',
        body:
            'Seluruh keputusan transaksi, manajemen risiko, dan potensi keuntungan maupun kerugian sepenuhnya merupakan tanggung jawab pribadi pengguna.',
      ),
    ],
  );
}

class _SheetOption<T> {
  final T value;
  final String title;
  final String description;
  final bool selected;

  const _SheetOption({
    required this.value,
    required this.title,
    required this.description,
    required this.selected,
  });
}

Future<T?> _showOptionBottomSheet<T>({
  required BuildContext context,
  required String title,
  required String subtitle,
  required List<_SheetOption<T>> options,
}) {
  return showModalBottomSheet<T>(
    context: context,
    backgroundColor: AppColors.surface,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
    ),
    builder: (context) {
      return SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.pageHorizontal,
            AppSpacing.md,
            AppSpacing.pageHorizontal,
            AppSpacing.xl,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(AppRadius.full),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Text(title, style: AppTypography.heading3),
              const SizedBox(height: AppSpacing.xs),
              Text(subtitle, style: AppTypography.bodySmall),
              const SizedBox(height: AppSpacing.lg),
              for (final option in options) ...[
                InkWell(
                  onTap: () => Navigator.of(context).pop(option.value),
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  child: Container(
                    width: double.infinity,
                    margin: const EdgeInsets.only(bottom: AppSpacing.sm),
                    padding: const EdgeInsets.all(AppSpacing.md),
                    decoration: BoxDecoration(
                      color: option.selected
                          ? AppColors.primary.withValues(alpha: 0.14)
                          : AppColors.surfaceSecondary,
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      border: Border.all(
                        color: option.selected
                            ? AppColors.primaryLight
                            : AppColors.border,
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                option.title,
                                style: AppTypography.body.copyWith(
                                  fontWeight: FontWeight.w700,
                                  color: option.selected
                                      ? AppColors.primaryLight
                                      : AppColors.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                option.description,
                                style: AppTypography.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Icon(
                          option.selected
                              ? Icons.check_circle_rounded
                              : Icons.radio_button_unchecked_rounded,
                          color: option.selected
                              ? AppColors.primaryLight
                              : AppColors.textMuted,
                          size: 20,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      );
    },
  );
}

class _InfoSectionData {
  final String heading;
  final String body;

  const _InfoSectionData({required this.heading, required this.body});
}

Future<void> _showInfoBottomSheet({
  required BuildContext context,
  required String title,
  required String badgeText,
  required List<_InfoSectionData> sections,
}) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: AppColors.surface,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
    ),
    builder: (context) {
      return SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.pageHorizontal,
            AppSpacing.md,
            AppSpacing.pageHorizontal,
            AppSpacing.xl,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(AppRadius.full),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Row(
                children: [
                  Expanded(child: Text(title, style: AppTypography.heading3)),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(AppRadius.full),
                      border: Border.all(
                        color: AppColors.primaryLight.withValues(alpha: 0.4),
                      ),
                    ),
                    child: Text(
                      badgeText,
                      style: const TextStyle(
                        color: AppColors.primaryLight,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              for (final section in sections) ...[
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(bottom: AppSpacing.md),
                  padding: const EdgeInsets.all(AppSpacing.md),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceSecondary,
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        section.heading,
                        style: AppTypography.body.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs + 2),
                      Text(
                        section.body,
                        style: AppTypography.bodySmall.copyWith(
                          color: AppColors.textSecondary,
                          height: 1.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Navigator.of(context).pop(),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: AppColors.white,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.md),
                    ),
                  ),
                  child: const Text('Tutup'),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}
