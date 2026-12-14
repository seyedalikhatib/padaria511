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
  final VoidCallback onOpenScanner;
  final ValueChanged<int> onOpenPadariaFpTab; // 0 = Fornada, 1 = Perda, 2 = Venda
  final VoidCallback onOpenIndustrial;
  final VoidCallback onOpenInventory;
  final VoidCallback onOpenInventoryAudit;
  final VoidCallback onOpenCleaning;
  final VoidCallback onOpenAlerts;

  const AndroidDashboardScreen({
    super.key,
    required this.onOpenScanner,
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
      padding: const EdgeInsets.fromLTRB(
        AppLayout.mobileHorizontalPadding,
        12,
        AppLayout.mobileHorizontalPadding,
        28,
      ),
      children: [
        WeeklyAuditReminderBanner(onOpenAudit: onOpenInventoryAudit),

        // 1. Diário da Padaria (Clima, Calor Intenso, Evento na Igreja, Desconto Noturno)
        const DailyContextStrip(compact: true),
        const SizedBox(height: 10),

        // 2. Ações Rápidas no Topo (Zona do Polegar — OnePlus 12R, com Escanear direto)
        Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('AÇÕES RÁPIDAS', style: AppTextStyles.microHeader),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
                        onPressed: onOpenScanner,
                        icon: const Icon(Icons.qr_code_scanner, size: 18),
                        label: const Text('Escanear'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: AppTonalButton(
                        label: 'Fornada',
                        icon: Icons.local_fire_department_outlined,
                        color: AppColors.metricFornada,
                        backgroundColor: AppColors.metricFornadaSoft,
                        onPressed: () => onOpenPadariaFpTab(0),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: AppTonalButton(
                        label: 'Perda',
                        icon: Icons.delete_outline,
                        color: AppColors.metricPerda,
                        backgroundColor: AppColors.metricPerdaSoft,
                        onPressed: () => onOpenPadariaFpTab(1),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(visualDensity: VisualDensity.compact),
                        onPressed: onOpenIndustrial,
                        icon: const Icon(Icons.bakery_dining_outlined, size: 17),
                        label: const Text('Industriais', style: TextStyle(fontSize: 12.5)),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(visualDensity: VisualDensity.compact),
                        onPressed: onOpenInventory,
                        icon: const Icon(Icons.inventory_2_outlined, size: 17),
                        label: const Text('Inventário', style: TextStyle(fontSize: 12.5)),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(visualDensity: VisualDensity.compact),
                        onPressed: onOpenCleaning,
                        icon: const Icon(Icons.cleaning_services_outlined, size: 16),
                        label: Text('POP ($dailyDone/${dailyTasks.length})', style: const TextStyle(fontSize: 12)),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),

        // 3. Urgências de Hoje (Perto de Vencimento <= 3d + Top 5 Alertas Prioritários)
        ExpiringSoonCard(
          onOpenIndustrial: onOpenIndustrial,
          onOpenInventory: onOpenInventory,
        ),
        const SizedBox(height: 12),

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
                    const Expanded(
                      child: Text('Alertas Prioritários', style: AppTextStyles.sectionTitle),
                    ),
                    if (liveAlerts.isNotEmpty)
                      TextButton(
                        onPressed: onOpenAlerts,
                        style: TextButton.styleFrom(visualDensity: VisualDensity.compact),
                        child: const Text('Ver todos'),
                      ),
                  ],
                ),
                const Divider(height: 12),
                if (liveAlerts.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: Center(
                      child: Text('Nenhum alerta pendente no momento.', style: AppTextStyles.bodySecondary),
                    ),
                  )
                else
                  ...liveAlerts.take(5).map((alert) {
                    final color = switch (alert.severity) {
                      AlertSeverity.critico => AppColors.danger,
                      AlertSeverity.urgente => AppColors.urgentOrange,
                      AlertSeverity.atencao => AppColors.warning,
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
                        style: AppTextStyles.itemPrimary.copyWith(fontSize: 13),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      subtitle: Text(
                        '[$domainTag] ${alert.detail}',
                        style: AppTextStyles.bodySecondary,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      trailing: const Icon(Icons.chevron_right, size: 18, color: AppColors.textMuted),
                    );
                  }),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),

        // 4. Grid 2x2 de KPIs do Turno
        Row(
          children: [
            Expanded(
              child: _MobileKpiCard(
                title: 'VENDA ONTEM',
                value: '$yVenda pct',
                subtitle: yFornada == 0
                    ? 'Sem fornada'
                    : 'Perda: ${yLossPct.toStringAsFixed(1).replaceAll('.', ',')}%',
                icon: Icons.point_of_sale_outlined,
                color: yLossPct > 15 ? AppColors.metricPerda : AppColors.metricVenda,
                bgColor: yLossPct > 15 ? AppColors.metricPerdaSoft : AppColors.metricVendaSoft,
                onTap: () => onOpenPadariaFpTab(2),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _MobileKpiCard(
                title: 'FORNADA HOJE',
                value: '$tPacks pct',
                subtitle: '${todaySessions.length} sess. • ${tBandejas}b PF',
                icon: Icons.local_fire_department_outlined,
                color: AppColors.metricFornada,
                bgColor: AppColors.metricFornadaSoft,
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
                title: 'ALERTAS',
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
                title: 'POP-14 HOJE',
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

        // 5. Meta Mensal <= 15% + Perda Ind. do Mês
        MonthLossGoalCard(
          onOpenVenda: () => onOpenPadariaFpTab(2),
          onOpenIndustrial: onOpenIndustrial,
        ),
        const SizedBox(height: 12),

        // 6. Últimas 2 Vendas & Perdas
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
                    const Expanded(
                      child: Text('Últimas 2 Vendas & Perdas', style: AppTextStyles.sectionTitle),
                    ),
                    TextButton(
                      onPressed: () => onOpenPadariaFpTab(2),
                      style: TextButton.styleFrom(visualDensity: VisualDensity.compact),
                      child: const Text('Venda'),
                    ),
                  ],
                ),
                const Divider(height: 12),
                const Text('VENDAS RECENTES', style: AppTextStyles.microHeader),
                const SizedBox(height: 6),
                if (latestProd.latestTwoVendas.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 6),
                    child: Text('Nenhuma venda calculada ainda.', style: AppTextStyles.bodySecondary),
                  )
                else
                  ...latestProd.latestTwoVendas.map((recap) {
                    final dt = parseIsoDate(recap.dateIso);
                    final pctTxt = '${recap.lossPercent.toStringAsFixed(1).replaceAll('.', ',')}%';
                    final lossColor = recap.lossPercent == 0
                        ? AppColors.metricVenda
                        : recap.lossPercent <= 15
                            ? AppColors.info
                            : AppColors.metricPerda;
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
                                  Text(dayFmt.format(dt), style: AppTextStyles.itemPrimary.copyWith(fontSize: 13.5)),
                                  Text(
                                    'Fornada: ${recap.fornadaPacks} • Perda: ${recap.perdaPacks} pct',
                                    style: AppTextStyles.bodySecondary,
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              '${recap.vendaPacks} pct',
                              style: AppTextStyles.metricNumber(
                                fontSize: 13.5,
                                color: AppColors.metricVenda,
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
                      child: Text('ÚLTIMAS 2 PERDAS REGISTRADAS', style: AppTextStyles.microHeader),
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
                    child: Text('Nenhuma perda registrada.', style: AppTextStyles.bodySecondary),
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
                                    style: AppTextStyles.itemPrimary.copyWith(fontSize: 13.5),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  Text(
                                    '${shortFmt.format(parseIsoDate(e.loggedDate))} • ${e.cause}$uppTxt',
                                    style: AppTextStyles.bodySecondary,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              '-${e.retailPacksQty} pct',
                              style: AppTextStyles.metricNumber(
                                fontSize: 13,
                                color: AppColors.metricPerda,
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
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(color: bgColor, borderRadius: BorderRadius.circular(7)),
                    child: Icon(icon, color: color, size: 16),
                  ),
                  const SizedBox(width: 7),
                  Expanded(
                    child: Text(
                      title,
                      style: AppTextStyles.microHeader.copyWith(fontSize: 10),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(value, style: AppTextStyles.heroKpi(color: color, compact: true)),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: AppTextStyles.bodySecondary.copyWith(fontSize: 11.5),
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