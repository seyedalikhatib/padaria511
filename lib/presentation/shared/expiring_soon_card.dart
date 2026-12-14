import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../core/theme/app_theme.dart';
import '../../domain/services/app_settings_service.dart';
import '../../domain/services/industrial_bread_service.dart';
import '../../domain/services/inventory_service.dart';
import '../../domain/services/production_service.dart';
import 'ui_kit.dart';

/// Banner discreto exibido no Painel somente quando a Conferência Semanal está pendente (≥ 7 dias)
class WeeklyAuditReminderBanner extends ConsumerWidget {
  final VoidCallback onOpenAudit;

  const WeeklyAuditReminderBanner({super.key, required this.onOpenAudit});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final overdue = ref.watch(isWeeklyAuditOverdueProvider);
    if (!overdue) return const SizedBox.shrink();

    final lastIso = ref.watch(lastInventoryAuditDateProvider);
    final lastTxt = lastIso == null
        ? 'Nenhuma conferência registrada ainda.'
        : 'Última conferência: ${DateFormat('dd/MM/yyyy').format(parseIsoDate(lastIso))}.';

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.warningSoft,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.warning.withValues(alpha: 0.35)),
        ),
        child: Row(
          children: [
            const Icon(Icons.fact_check_outlined, size: 20, color: AppColors.warning),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Conferência Semanal de Inventário Pendente',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: AppColors.warning),
                  ),
                  Text(
                    '$lastTxt Revise os freezers e anote diferenças.',
                    style: AppTextStyles.bodySecondary.copyWith(fontSize: 11.5),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            AppTonalButton(
              label: 'Conferir',
              color: AppColors.warning,
              backgroundColor: Colors.white,
              compact: true,
              onPressed: onOpenAudit,
            ),
          ],
        ),
      ),
    );
  }
}

/// Barra de Meta Mensal (≤ 15% Perda Padaria Fp + Perda Ind. do mês)
class MonthLossGoalCard extends ConsumerWidget {
  final VoidCallback onOpenVenda;
  final VoidCallback onOpenIndustrial;

  const MonthLossGoalCard({
    super.key,
    required this.onOpenVenda,
    required this.onOpenIndustrial,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final goal = ref.watch(monthToDateLossGoalProvider);
    final pct = goal.lossPercent;
    final Color statusColor;
    final Color statusBg;
    final String statusTxt;

    if (goal.fornadaPacks == 0) {
      statusColor = AppColors.info;
      statusBg = AppColors.infoSoft;
      statusTxt = 'Sem dados no mês';
    } else if (pct <= 12.0) {
      statusColor = AppColors.metricVenda;
      statusBg = AppColors.metricVendaSoft;
      statusTxt = 'Dentro da meta';
    } else if (pct <= goal.targetPercent) {
      statusColor = AppColors.warning;
      statusBg = AppColors.warningSoft;
      statusTxt = 'No limite (≤15%)';
    } else {
      statusColor = AppColors.metricPerda;
      statusBg = AppColors.metricPerdaSoft;
      statusTxt = 'Acima da meta';
    }

    final progress = (pct / 25.0).clamp(0.0, 1.0);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.flag_outlined, size: 18, color: statusColor),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Meta Mensal (≤ 15% Perda) • ${goal.monthLabel}',
                    style: AppTextStyles.sectionTitle,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                AppStatusBadge(label: statusTxt, color: statusColor, backgroundColor: statusBg, fontSize: 10.5),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: InkWell(
                    onTap: onOpenVenda,
                    borderRadius: BorderRadius.circular(8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Padaria Fp (Assados)',
                              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                            ),
                            Text(
                              '${pct.toStringAsFixed(1).replaceAll('.', ',')}% / 15%',
                              style: AppTextStyles.metricNumber(fontSize: 13, color: statusColor),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: progress,
                            minHeight: 7,
                            backgroundColor: AppColors.background,
                            color: statusColor,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Fornada: ${goal.fornadaPacks} • Venda: ${goal.vendaPacks} • Perda: ${goal.perdaPacks} pct',
                          style: AppTextStyles.bodySecondary.copyWith(fontSize: 11.5),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                InkWell(
                  onTap: onOpenIndustrial,
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceSubtle,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        const Text('PERDA IND. (MÊS)', style: AppTextStyles.microHeader),
                        const SizedBox(height: 2),
                        Text(
                          '${goal.industrialPerdaUnits} un.',
                          style: AppTextStyles.metricNumber(
                            fontSize: 15,
                            color: goal.industrialPerdaUnits > 0 ? AppColors.metricPerda : AppColors.metricVenda,
                          ),
                        ),
                        Text(
                          '${goal.industrialPerdaCount} reg.',
                          style: AppTextStyles.bodySecondary.copyWith(fontSize: 10.5),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ExpiringItem {
  final String title;
  final String subtitle;
  final int daysLeft;
  final bool isIndustrial;
  final IndustrialWarningStage? industrialStage;

  const _ExpiringItem({
    required this.title,
    required this.subtitle,
    required this.daysLeft,
    required this.isIndustrial,
    this.industrialStage,
  });
}

/// Card "Próximos do Vencimento" (v3.0: Industriais Urgentes/Críticos ≤ 3d + Pós-Aberto ≤ 3d + contador de avisos 4–10d)
class ExpiringSoonCard extends ConsumerWidget {
  final VoidCallback onOpenIndustrial;
  final VoidCallback onOpenInventory;

  const ExpiringSoonCard({
    super.key,
    required this.onOpenIndustrial,
    required this.onOpenInventory,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final nearIndustrial = ref.watch(nearExpiryIndustrialBatchesProvider);
    final openPkgs = ref.watch(activeOpenPackagesStreamProvider).valueOrNull ?? [];
    final products = ref.watch(productsStreamProvider).valueOrNull ?? [];
    final prodMap = {for (final p in products) p.id: p};

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final brFmt = DateFormat('dd/MM');

    final items = <_ExpiringItem>[];
    int earlyWarningsCount = 0; // 5d, 7d, 10d aguardando acompanhamento em Perto de Vencimento

    for (final m in nearIndustrial) {
      if (!m.warningStage.incrementsGlobalAlertBadge) {
        earlyWarningsCount++;
        continue;
      }
      final b = m.batch;
      final stepLabel = kIndustrialPipelineLabels[b.status] ?? b.status;
      final exp = parseIsoDate(b.expiryDate);
      final graceTxt = (m.daysUntilExpiry < 0 && m.graceHoursLeft != null)
          ? ' • Fecha em ${m.graceHoursLeft}h'
          : '';
      items.add(
        _ExpiringItem(
          title: b.name,
          subtitle: 'Industrial (${b.brand}) • ${m.currentShelfQty} un. • DV ${brFmt.format(exp)} • $stepLabel$graceTxt',
          daysLeft: m.daysUntilExpiry,
          isIndustrial: true,
          industrialStage: m.warningStage,
        ),
      );
    }

    for (final pkg in openPkgs) {
      final expDate = DateTime(pkg.expiresAt.year, pkg.expiresAt.month, pkg.expiresAt.day);
      final days = expDate.difference(today).inDays;
      if (days <= 3) {
        final prod = prodMap[pkg.productId];
        items.add(
          _ExpiringItem(
            title: prod?.name ?? 'Pacote Aberto',
            subtitle: 'Pós-Aberto Freezer • Vence ${brFmt.format(pkg.expiresAt)}',
            daysLeft: days,
            isIndustrial: false,
          ),
        );
      }
    }

    items.sort((a, b) => a.daysLeft.compareTo(b.daysLeft));

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.event_busy_outlined, size: 18, color: AppColors.urgentOrange),
                const SizedBox(width: 6),
                const Expanded(
                  child: Text('Próximos do Vencimento (≤ 3d)', style: AppTextStyles.sectionTitle),
                ),
                if (earlyWarningsCount > 0)
                  Padding(
                    padding: const EdgeInsets.only(right: 4),
                    child: AppStatusBadge(
                      label: '+$earlyWarningsCount em 4–10d',
                      color: AppColors.info,
                      backgroundColor: AppColors.infoSoft,
                      fontSize: 10,
                    ),
                  ),
                TextButton(
                  onPressed: onOpenIndustrial,
                  style: TextButton.styleFrom(visualDensity: VisualDensity.compact),
                  child: const Text('Industriais'),
                ),
              ],
            ),
            const Divider(height: 12),
            if (items.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Center(
                  child: Text(
                    earlyWarningsCount > 0
                        ? 'Nenhuma urgência ≤ 3d. Há $earlyWarningsCount lote(s) em acompanhamento (4–10d) em Industriais.'
                        : 'Nenhum item industrial ou pós-aberto vencendo nos próximos 3 dias.',
                    style: AppTextStyles.bodySecondary,
                    textAlign: TextAlign.center,
                  ),
                ),
              )
            else
              ...items.take(5).map((item) {
                final (badgeTxt, color, bg) = item.daysLeft < 0
                    ? ('VENCIDO', AppColors.danger, AppColors.dangerSoft)
                    : item.daysLeft <= 1
                        ? (item.daysLeft == 0 ? 'HOJE' : '1d', AppColors.danger, AppColors.dangerSoft)
                        : ('${item.daysLeft}d', AppColors.urgentOrange, AppColors.urgentOrangeSoft);

                return ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  onTap: item.isIndustrial ? onOpenIndustrial : onOpenInventory,
                  leading: AppStatusBadge(label: badgeTxt, color: color, backgroundColor: bg, fontSize: 10.5),
                  title: Text(
                    item.title,
                    style: AppTextStyles.itemPrimary.copyWith(fontSize: 13),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  subtitle: Text(
                    item.subtitle,
                    style: AppTextStyles.bodySecondary.copyWith(fontSize: 11.5),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: const Icon(Icons.chevron_right, size: 18, color: AppColors.textMuted),
                );
              }),
          ],
        ),
      ),
    );
  }
}