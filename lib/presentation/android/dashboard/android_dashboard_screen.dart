import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_theme.dart';
import '../../../domain/services/alerts_service.dart';
import '../../../domain/services/cleaning_service.dart';
import '../../../domain/services/production_service.dart';
import '../../shared/daily_context_strip.dart';
import '../../shared/expiring_soon_card.dart';
import '../../shared/ui_kit.dart';

class AndroidDashboardScreen extends ConsumerWidget {
  final ValueChanged<int> onOpenPadariaFpTab; // 0 = Fornada, 1 = Perda, 2 = Venda
  final VoidCallback onOpenIndustrial;
  final VoidCallback onOpenInventory;
  final VoidCallback onOpenInventoryAudit;
  final VoidCallback onOpenCleaning;
  final VoidCallback onOpenAlerts;

  const AndroidDashboardScreen({
    super.key,
    required this.onOpenPadariaFpTab,
    required this.onOpenIndustrial,
    required this.onOpenInventory,
    required this.onOpenInventoryAudit,
    required this.onOpenCleaning,
    required this.onOpenAlerts,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = DateTime.now();
    final todayIso = formatIsoDate(now);
    final yesterdayIso = formatIsoDate(now.subtract(const Duration(days: 1)));
    final dayFmt = DateFormat('dd/MM (EEE)', 'pt_BR');
    final shortFmt = DateFormat('dd/MM');

    final yesterdayVenda = ref.watch(vendaSummaryByDateProvider(yesterdayIso)).valueOrNull ?? [];
    final todayFornada = ref.watch(fornadaByDateProvider(todayIso)).valueOrNull ?? [];
    final todaySessions = ref.watch(sessionsByDateProvider(todayIso)).valueOrNull ?? [];
    final liveAlerts = ref.watch(liveAlertsProvider).valueOrNull ?? [];
    final invAlertsCount = ref.watch(inventoryAlertsProvider).length;
    final expAlertsCount = ref.watch(expirationAlertsProvider).length;
    final latestProd = ref.watch(painelLatestProductionProvider);
    final allTasks = ref.watch(cleaningTasksStreamProvider).valueOrNull ?? [];
    final allLogs = ref.watch(allCleaningLogsStreamProvider).valueOrNull ?? [];
    final cleaningService = ref.read(cleaningServiceProvider);

    final yFornada = yesterdayVenda.fold<int>(0, (s, e) => s + e.fornadaPacks);
    final yPerda = yesterdayVenda.fold<int>(0, (s, e) => s + e.perdaPacks);
    final yVenda = yesterdayVenda.fold<int>(0, (s, e) => s + e.vendaPacks);
    final yLossPct = yFornada > 0 ? (yPerda / yFornada) * 100.0 : 0.0;

    final tPacks = todayFornada.fold<int>(0, (s, e) => s + e.retailPacksQty);
    final tBandejas = todayFornada.fold<int>(0, (s, e) => s + e.bandejasQty);

    final criticalCount = liveAlerts.where((a) => a.severity == AlertSeverity.critico).length;

    final dailyTasks = allTasks.where((t) => t.frequency == 'diaria').toList();
    final dailyDone = dailyTasks.where((t) {
      final log = cleaningService.findRelevantLog(task: t, allLogs: allLogs, selectedDate: now);
      return log?.status == kCleaningStatusDone;
    }).length;
    final cleanProgress = dailyTasks.isEmpty ? 0.0 : dailyDone / dailyTasks.length;

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        // Banner condicional de Conferência Semanal (só aparece quando pendente)
        WeeklyAuditReminderBanner(onOpenAudit: onOpenInventoryAudit),

        // Diário da Padaria (5 dias)
        const DailyContextStrip(compact: true),
        const SizedBox(height: 10),

        // 2x2 Grid de KPIs
        Row(
          children: [
            Expanded(
              child: _MobileKpiCard(
                title: 'Venda Ontem',
                value: '$yVenda pct',
                subtitle: yFornada == 0
                    ? 'Sem fornada'
                    : 'Perda: ${yLossPct.toStringAsFixed(1).replaceAll('.', ',')}%',
                icon: Icons.point_of_sale_outlined,
                color: yLossPct > 15 ? AppColors.danger : AppColors.success,
                bgColor: yLossPct > 15 ? AppColors.dangerSoft : AppColors.successSoft,
                onTap: () => onOpenPadariaFpTab(2),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _MobileKpiCard(
                title: 'Fornada Hoje',
                value: '$tPacks pct',
                subtitle: '${todaySessions.length} sess. • ${tBandejas}b PF',
                icon: Icons.local_fire_department_outlined,
                color: AppColors.diaRed,
                bgColor: AppColors.diaRedSoft,
                onTap: () => onOpenPadariaFpTab(0),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _MobileKpiCard(
                title: 'Alertas',
                value: '${liveAlerts.length}',
                subtitle: '$invAlertsCount est. • $expAlertsCount val.',
                icon: Icons.notifications_active_outlined,
                color: criticalCount > 0 ? AppColors.danger : AppColors.warning,
                bgColor: criticalCount > 0 ? AppColors.dangerSoft : AppColors.warningSoft,
                onTap: onOpenAlerts,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _MobileKpiCard(
                title: 'POP-14 Hoje',
                value: '$dailyDone/${dailyTasks.length}',
                subtitle: dailyDone == dailyTasks.length && dailyTasks.isNotEmpty
                    ? '100% concluído'
                    : 'Diária pendente',
                icon: Icons.cleaning_services_outlined,
                color: dailyDone == dailyTasks.length && dailyTasks.isNotEmpty
                    ? AppColors.success
                    : AppColors.info,
                bgColor: dailyDone == dailyTasks.length && dailyTasks.isNotEmpty
                    ? AppColors.successSoft
                    : AppColors.infoSoft,
                progress: cleanProgress,
                onTap: onOpenCleaning,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        // Meta Mensal ≤ 15% + Perda Ind. do Mês
        MonthLossGoalCard(
          onOpenVenda: () => onOpenPadariaFpTab(2),
          onOpenIndustrial: onOpenIndustrial,
        ),
        const SizedBox(height: 12),

        // Novo Card: Próximos do Vencimento (Industriais DV ≤ 3d + Pós-Aberto ≤ 3d)
        ExpiringSoonCard(
          onOpenIndustrial: onOpenIndustrial,
          onOpenInventory: onOpenInventory,
        ),
        const SizedBox(height: 12),

        // Últimas 2 Vendas & Perdas
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.history_outlined, size: 18, color: AppColors.info),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text('Últimas 2 Vendas & Perdas', style: Theme.of(context).textTheme.titleMedium),
                    ),
                    TextButton(
                      onPressed: () => onOpenPadariaFpTab(2),
                      style: TextButton.styleFrom(visualDensity: VisualDensity.compact),
                      child: const Text('Venda'),
                    ),
                  ],
                ),
                const Divider(height: 12),
                const Text(
                  'VENDAS RECENTES',
                  style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: AppColors.textSecondary),
                ),
                const SizedBox(height: 6),
                if (latestProd.latestTwoVendas.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 6),
                    child: Text(
                      'Nenhuma venda calculada ainda.',
                      style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                    ),
                  )
                else
                  ...latestProd.latestTwoVendas.map((recap) {
                    final dt = parseIsoDate(recap.dateIso);
                    final pctTxt = '${recap.lossPercent.toStringAsFixed(1).replaceAll('.', ',')}%';
                    final lossColor = recap.lossPercent == 0
                        ? AppColors.success
                        : recap.lossPercent <= 15
                            ? AppColors.info
                            : AppColors.danger;
                    return InkWell(
                      onTap: () => onOpenPadariaFpTab(2),
                      borderRadius: BorderRadius.circular(8),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 5),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    dayFmt.format(dt),
                                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                                  ),
                                  Text(
                                    'Fornada: ${recap.fornadaPacks} • Perda: ${recap.perdaPacks} pct',
                                    style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              '${recap.vendaPacks} pct',
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 13.5,
                                color: AppColors.success,
                              ),
                            ),
                            const SizedBox(width: 8),
                            AppStatusBadge(
                              label: pctTxt,
                              color: lossColor,
                              backgroundColor: lossColor.withValues(alpha: 0.12),
                              fontSize: 10.5,
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                const Divider(height: 16),
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'ÚLTIMAS 2 PERDAS REGISTRADAS',
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                    InkWell(
                      onTap: () => onOpenPadariaFpTab(1),
                      child: const Text(
                        'Ver Perdas',
                        style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: AppColors.diaRed),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                if (latestProd.latestTwoPerdas.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 6),
                    child: Text(
                      'Nenhuma perda registrada.',
                      style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                    ),
                  )
                else
                  ...latestProd.latestTwoPerdas.map((rec) {
                    final e = rec.entry;
                    final prod = rec.product;
                    final isPF = isPaoFrancesProduct(prod);
                    final uppTxt = (isPF && e.unitsPerPack != null) ? ' • ${e.unitsPerPack} un./emb.' : '';
                    return InkWell(
                      onTap: () => onOpenPadariaFpTab(1),
                      borderRadius: BorderRadius.circular(8),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 5),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    prod?.name ?? 'Produto',
                                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  Text(
                                    '${shortFmt.format(parseIsoDate(e.loggedDate))} • ${e.cause}$uppTxt',
                                    style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              '-${e.retailPacksQty} pct',
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 13,
                                color: AppColors.danger,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),

        // Ações Rápidas de Piso
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Ações Rápidas', style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () => onOpenPadariaFpTab(0),
                        icon: const Icon(Icons.local_fire_department, size: 18),
                        label: const Text('Fornada'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => onOpenPadariaFpTab(1),
                        icon: const Icon(Icons.delete_outline, size: 18, color: AppColors.danger),
                        label: const Text('Perda'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: onOpenIndustrial,
                        icon: const Icon(Icons.bakery_dining_outlined, size: 18),
                        label: const Text('Industriais'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: onOpenInventory,
                        icon: const Icon(Icons.inventory_2_outlined, size: 18),
                        label: const Text('Inventário'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),

        // Top 5 Alertas Prioritários
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.priority_high, size: 18, color: AppColors.diaRed),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text('Alertas Prioritários', style: Theme.of(context).textTheme.titleMedium),
                    ),
                    if (liveAlerts.isNotEmpty)
                      TextButton(
                        onPressed: onOpenAlerts,
                        child: const Text('Ver todos'),
                      ),
                  ],
                ),
                const Divider(height: 12),
                if (liveAlerts.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 16),
                    child: Center(
                      child: Text(
                        'Nenhum alerta pendente no momento.',
                        style: TextStyle(color: AppColors.textSecondary),
                      ),
                    ),
                  )
                else
                  ...liveAlerts.take(5).map((alert) {
                    final color = switch (alert.severity) {
                      AlertSeverity.critico => AppColors.danger,
                      AlertSeverity.urgente => AppColors.warning,
                      AlertSeverity.atencao => const Color(0xFF9A3412),
                      AlertSeverity.aviso => AppColors.info,
                    };
                    final domainTag = alert.isInventoryAlert
                        ? 'Estoque'
                        : alert.isExpirationAlert
                            ? 'Validade'
                            : 'Rotina';
                    return ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      onTap: onOpenAlerts,
                      leading: Icon(Icons.circle, size: 10, color: color),
                      title: Text(
                        alert.title,
                        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      subtitle: Text(
                        '[$domainTag] ${alert.detail}',
                        style: const TextStyle(fontSize: 11.5),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      trailing: const Icon(Icons.chevron_right, size: 18, color: AppColors.textSecondary),
                    );
                  }),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _MobileKpiCard extends StatelessWidget {
  final String title;
  final String value;
  final String subtitle;
  final IconData icon;
  final Color color;
  final Color bgColor;
  final double? progress;
  final VoidCallback onTap;

  const _MobileKpiCard({
    required this.title,
    required this.value,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.bgColor,
    this.progress,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(color: bgColor, borderRadius: BorderRadius.circular(7)),
                    child: Icon(icon, color: color, size: 17),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      title,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                value,
                style: TextStyle(fontSize: 21, fontWeight: FontWeight.w800, color: color),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              if (progress != null) ...[
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 5,
                    backgroundColor: AppColors.background,
                    color: color,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}