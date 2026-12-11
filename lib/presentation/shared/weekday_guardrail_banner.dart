import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/app_theme.dart';
import '../../data/database/app_database.dart';
import '../../domain/services/app_settings_service.dart';
import '../../domain/services/production_service.dart';

/// Aviso silencioso de média por dia da semana dentro de "Registrar Fornada"
/// com botão de rollback imediato (Desativar) salvo em AppSettings.
class WeekdayGuardrailBanner extends ConsumerWidget {
  final Product product;
  final DateTime entryDate;
  final int typedPacks;

  const WeekdayGuardrailBanner({
    super.key,
    required this.product,
    required this.entryDate,
    required this.typedPacks,
  });

  String _fmtAvg(double v) =>
      v == v.roundToDouble() ? v.toInt().toString() : v.toStringAsFixed(1).replaceAll('.', ',');

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final enabled = ref.watch(weekdayGuardrailEnabledProvider);
    if (!enabled) return const SizedBox.shrink();

    final stat = ref.watch(
      productWeekdayGuardrailProvider((productId: product.id, weekday: entryDate.weekday)),
    );
    final highLossFlags = ref.watch(highLossSkuFlagsProvider);
    final highLoss = highLossFlags[product.id];

    final overAvg = stat.sampleDays > 0 && stat.avgVenda > 0 && typedPacks > stat.avgVenda.ceil();
    final bg = overAvg
        ? AppColors.warningSoft
        : (highLoss != null ? AppColors.dangerSoft : AppColors.background);
    final border = overAvg
        ? AppColors.warning.withValues(alpha: 0.4)
        : (highLoss != null ? AppColors.danger.withValues(alpha: 0.35) : AppColors.border);
    final iconColor = overAvg ? AppColors.warning : (highLoss != null ? AppColors.danger : AppColors.info);

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                overAvg ? Icons.warning_amber_rounded : Icons.insights_outlined,
                size: 16,
                color: iconColor,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  stat.sampleDays == 0
                      ? 'Sem histórico em ${stat.weekdayPlural} ainda.'
                      : 'Últimas ${stat.sampleDays} ${stat.weekdayPlural}: '
                          'Venda ${_fmtAvg(stat.avgVenda)} pct • Perda ${_fmtAvg(stat.avgPerda)} pct',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: overAvg ? AppColors.warning : AppColors.textPrimary,
                  ),
                ),
              ),
              InkWell(
                onTap: () => ref.read(appSettingsServiceProvider).setWeekdayGuardrailEnabled(false),
                child: const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                  child: Text(
                    'Desativar',
                    style: TextStyle(
                      fontSize: 11,
                      color: AppColors.textSecondary,
                      decoration: TextDecoration.underline,
                    ),
                  ),
                ),
              ),
            ],
          ),
          if (overAvg) ...[
            const SizedBox(height: 3),
            Text(
              'Quantidade ($typedPacks pct) acima da média de venda para ${stat.weekdayPlural} — risco de sobra.',
              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.warning),
            ),
          ],
          if (highLoss != null) ...[
            const SizedBox(height: 4),
            Text(
              'Alta Perda 14d (${highLoss.lossPercent.toStringAsFixed(0)}%): ${highLoss.recommendation}',
              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.danger),
            ),
          ],
        ],
      ),
    );
  }
}