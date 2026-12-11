import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/database/database_provider.dart';
import '../../../domain/services/alerts_service.dart';
import '../../../domain/services/app_settings_service.dart';
import '../../../domain/services/cleaning_service.dart';
import '../../../domain/services/production_service.dart';
import '../../shared/daily_context_strip.dart';
import '../../shared/expiring_soon_card.dart';
import '../../shared/ui_kit.dart';

class DashboardScreen extends ConsumerStatefulWidget {
  final String itemFilePath;
  final ValueChanged<int> onNavigate; // 0=Painel, 1=PadariaFp, 2=Industriais, 3=Inventário, 4=Limpeza, 5=Alertas
  final ValueChanged<int> onOpenPadariaFpTab; // 0=Fornada, 1=Perda, 2=Venda
  final ValueChanged<int> onOpenInventoryTab; // 0=Produtos, 1=Consumíveis, 2=Conferência

  const DashboardScreen({
    super.key,
    required this.itemFilePath,
    required this.onNavigate,
    required this.onOpenPadariaFpTab,
    required this.onOpenInventoryTab,
  });

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  int _chartDays = 7; // 7 ou 14 dias

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final todayIso = formatIsoDate(now);
    final yesterdayIso = formatIsoDate(now.subtract(const Duration(days: 1)));
    final dayFmt = DateFormat('dd/MM (EEE)', 'pt_BR');
    final shortFmt = DateFormat('dd/MM');

    final yesterdayVendaAsync = ref.watch(vendaSummaryByDateProvider(yesterdayIso));
    final todayFornadaAsync = ref.watch(fornadaByDateProvider(todayIso));
    final todaySessionsAsync = ref.watch(sessionsByDateProvider(todayIso));
    final liveAlertsAsync = ref.watch(liveAlertsProvider);
    final invAlertsCount = ref.watch(inventoryAlertsProvider).length;
    final expAlertsCount = ref.watch(expirationAlertsProvider).length;
    final pipelineAsync = ref.watch(stockAlertsStreamProvider);
    final latestProd = ref.watch(painelLatestProductionProvider);
    final trendPoints = ref.watch(dailyVendaPerdaTrendProvider(_chartDays));
    final highLossFlags = ref.watch(highLossSkuFlagsProvider);
    final guardrailEnabled = ref.watch(weekdayGuardrailEnabledProvider);
    final cleaningTasksAsync = ref.watch(cleaningTasksStreamProvider);
    final cleaningLogsAsync = ref.watch(allCleaningLogsStreamProvider);
    final catalogAsync = ref.watch(catalogSummaryProvider);
    final cleaningService = ref.read(cleaningServiceProvider);

    // 1. Venda de Ontem
    final yItems = yesterdayVendaAsync.valueOrNull ?? [];
    final yFornada = yItems.fold<int>(0, (s, e) => s + e.fornadaPacks);
    final yPerda = yItems.fold<int>(0, (s, e) => s + e.perdaPacks);
    final yVenda = yItems.fold<int>(0, (s, e) => s + e.vendaPacks);
    final yLossPct = yFornada > 0 ? (yPerda / yFornada) * 100.0 : 0.0;

    // 2. Fornada de Hoje
    final tEntries = todayFornadaAsync.valueOrNull ?? [];
    final tSessions = todaySessionsAsync.valueOrNull ?? [];
    final tPacks = tEntries.fold<int>(0, (s, e) => s + e.retailPacksQty);
    final tBandejas = tEntries.fold<int>(0, (s, e) => s + e.bandejasQty);

    // 3. Alertas Ativos & Pipeline
    final liveAlerts = liveAlertsAsync.valueOrNull ?? [];
    final criticalCount = liveAlerts.where((a) => a.severity == AlertSeverity.critico).length;
    final openPipelineCount =
        (pipelineAsync.valueOrNull ?? []).where((a) => a.status != kAlertStatusResolvido).length;

    // 4. Limpeza POP-14 (Hoje)
    final allTasks = cleaningTasksAsync.valueOrNull ?? [];
    final allLogs = cleaningLogsAsync.valueOrNull ?? [];
    final dailyTasks = allTasks.where((t) => t.frequency == 'diaria').toList();
    final dailyDone = dailyTasks.where((t) {
      final log = cleaningService.findRelevantLog(task: t, allLogs: allLogs, selectedDate: now);
      return log?.status == kCleaningStatusDone;
    }).length;
    final cleaningProgress = dailyTasks.isEmpty ? 0.0 : dailyDone / dailyTasks.length;

    final highLossSorted = highLossFlags.values.toList()
      ..sort((a, b) => b.lossPercent.compareTo(a.lossPercent));

    return ListView(
      children: [
        // Banner condicional de Conferência Semanal
        WeeklyAuditReminderBanner(onOpenAudit: () => widget.onOpenInventoryTab(2)),

        // Diário da Padaria (5 dias)
        const DailyContextStrip(compact: false),
        const SizedBox(height: 14),

        // Linha 1: 4 Cards Principais do Painel
        Row(
          children: [
            _DashboardMetricCard(
              title: 'Venda de Ontem',
              value: '$yVenda pct',
              subtitle: yFornada == 0
                  ? 'Sem fornada registrada ontem'
                  : 'Fornada: $yFornada • Perda: $yPerda (${yLossPct.toStringAsFixed(1).replaceAll('.', ',')}%)',
              icon: Icons.point_of_sale_outlined,
              color: yLossPct > 15 ? AppColors.danger : AppColors.success,
              bgColor: yLossPct > 15 ? AppColors.dangerSoft : AppColors.successSoft,
              onTap: () => widget.onOpenPadariaFpTab(2),
            ),
            const SizedBox(width: 14),
            _DashboardMetricCard(
              title: 'Fornada de Hoje',
              value: '$tPacks pct',
              subtitle: tSessions.isEmpty
                  ? 'Nenhuma sessão lançada hoje'
                  : '${tSessions.length} sessão(ões) • $tBandejas bandejas (Pão Francês)',
              icon: Icons.local_fire_department_outlined,
              color: AppColors.diaRed,
              bgColor: AppColors.diaRedSoft,
              onTap: () => widget.onOpenPadariaFpTab(0),
            ),
            const SizedBox(width: 14),
            _DashboardMetricCard(
              title: 'Alertas & Pedidos',
              value: '${liveAlerts.length}',
              subtitle: '$invAlertsCount estoque • $expAlertsCount validades • $openPipelineCount pipeline',
              icon: Icons.notifications_active_outlined,
              color: criticalCount > 0 ? AppColors.danger : AppColors.warning,
              bgColor: criticalCount > 0 ? AppColors.dangerSoft : AppColors.warningSoft,
              onTap: () => widget.onNavigate(5),
            ),
            const SizedBox(width: 14),
            _DashboardMetricCard(
              title: 'Limpeza POP-14 (Hoje)',
              value: '$dailyDone / ${dailyTasks.length}',
              subtitle: dailyDone == dailyTasks.length && dailyTasks.isNotEmpty
                  ? 'Rotina diária 100% concluída'
                  : 'Tarefas diárias pendentes',
              icon: Icons.cleaning_services_outlined,
              color: dailyDone == dailyTasks.length && dailyTasks.isNotEmpty
                  ? AppColors.success
                  : AppColors.info,
              bgColor: dailyDone == dailyTasks.length && dailyTasks.isNotEmpty
                  ? AppColors.successSoft
                  : AppColors.infoSoft,
              progress: cleaningProgress,
              onTap: () => widget.onNavigate(4),
            ),
          ],
        ),
        const SizedBox(height: 16),

        // Linha 2: Meta Mensal ≤ 15% + Próximos do Vencimento (lado a lado)
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: MonthLossGoalCard(
                onOpenVenda: () => widget.onOpenPadariaFpTab(2),
                onOpenIndustrial: () => widget.onNavigate(2),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: ExpiringSoonCard(
                onOpenIndustrial: () => widget.onNavigate(2),
                onOpenInventory: () => widget.onOpenInventoryTab(0),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),

        // Linha 3: NOVO Gráfico Venda × Perda (2 variáveis — 7d / 14d)
        _buildVendaPerdaChartCard(trendPoints),
        const SizedBox(height: 16),

        // Linha 4: Últimas 2 Vendas & Perdas
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.history_outlined, size: 20, color: AppColors.info),
                    const SizedBox(width: 8),
                    Text('Últimas 2 Vendas & Perdas', style: Theme.of(context).textTheme.titleMedium),
                    const Spacer(),
                    TextButton(
                      onPressed: () => widget.onOpenPadariaFpTab(2),
                      child: const Text('Abrir Venda'),
                    ),
                    const SizedBox(width: 4),
                    TextButton(
                      onPressed: () => widget.onOpenPadariaFpTab(1),
                      child: const Text('Abrir Perda'),
                    ),
                  ],
                ),
                const Divider(height: 16),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'VENDAS RECENTES (ÚLTIMOS 2 DIAS)',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 8),
                          if (latestProd.latestTwoVendas.isEmpty)
                            const Text(
                              'Nenhuma venda calculada ainda.',
                              style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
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
                                onTap: () => widget.onOpenPadariaFpTab(2),
                                borderRadius: BorderRadius.circular(8),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 6),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              dayFmt.format(dt),
                                              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
                                            ),
                                            Text(
                                              'Fornada: ${recap.fornadaPacks} pct • Perda: ${recap.perdaPacks} pct',
                                              style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                                            ),
                                          ],
                                        ),
                                      ),
                                      Text(
                                        '${recap.vendaPacks} pct',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w800,
                                          fontSize: 14,
                                          color: AppColors.success,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      AppStatusBadge(
                                        label: pctTxt,
                                        color: lossColor,
                                        backgroundColor: lossColor.withValues(alpha: 0.12),
                                        fontSize: 11,
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            }),
                        ],
                      ),
                    ),
                    const SizedBox(width: 24),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'ÚLTIMAS 2 PERDAS REGISTRADAS',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 8),
                          if (latestProd.latestTwoPerdas.isEmpty)
                            const Text(
                              'Nenhuma perda registrada ainda.',
                              style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
                            )
                          else
                            ...latestProd.latestTwoPerdas.map((rec) {
                              final e = rec.entry;
                              final prod = rec.product;
                              final isPF = isPaoFrancesProduct(prod);
                              final uppTxt = (isPF && e.unitsPerPack != null) ? ' • ${e.unitsPerPack} un./emb.' : '';
                              return InkWell(
                                onTap: () => widget.onOpenPadariaFpTab(1),
                                borderRadius: BorderRadius.circular(8),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 6),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              '${prod?.scaleCode ?? ""} ${prod?.name ?? "Produto"}',
                                              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                            Text(
                                              '${shortFmt.format(parseIsoDate(e.loggedDate))} • ${e.cause}$uppTxt',
                                              style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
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
                                          fontSize: 13.5,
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
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),

        // Curva ABC: SKUs com Alta Perda (> 25% nos últimos 14d) — sugestão de alternar dias
        if (highLossSorted.isNotEmpty) ...[
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.trending_down, size: 19, color: AppColors.danger),
                      const SizedBox(width: 8),
                      Text(
                        'Curva ABC — Alta Perda (> 25% nos últimos 14 dias)',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const Spacer(),
                      TextButton(
                        onPressed: () => widget.onNavigate(6),
                        child: const Text('Ver Análises'),
                      ),
                    ],
                  ),
                  const Divider(height: 14),
                  ...highLossSorted.take(5).map((flag) {
                    return ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: AppStatusBadge(
                        label: '${flag.lossPercent.toStringAsFixed(0)}%',
                        color: AppColors.danger,
                        backgroundColor: AppColors.dangerSoft,
                      ),
                      title: Text(
                        '${flag.product.scaleCode} | ${flag.product.name} (${flag.product.brand})',
                        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                      ),
                      subtitle: Text(
                        '14d: ${flag.perdaPacks} perdidos de ${flag.fornadaPacks} assados • Sugestão: ${flag.recommendation}',
                        style: const TextStyle(fontSize: 12),
                      ),
                    );
                  }),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
        ],

        // Linha Inferior: Alertas Prioritários (Esquerda) + Ações Rápidas & Base Local (Direita)
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 3,
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.priority_high, size: 20, color: AppColors.diaRed),
                          const SizedBox(width: 6),
                          Text('Alertas Prioritários', style: Theme.of(context).textTheme.titleMedium),
                          const Spacer(),
                          TextButton(
                            onPressed: () => widget.onNavigate(5),
                            child: const Text('Ver todos'),
                          ),
                        ],
                      ),
                      const Divider(height: 16),
                      if (liveAlerts.isEmpty)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 28),
                          child: Center(
                            child: Text(
                              'Nenhum alerta pendente no momento.',
                              style: TextStyle(color: AppColors.textSecondary),
                            ),
                          ),
                        )
                      else
                        ...liveAlerts.take(6).map((alert) {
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
                            leading: Icon(Icons.circle, size: 10, color: color),
                            title: Text(
                              alert.title,
                              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5),
                              overflow: TextOverflow.ellipsis,
                            ),
                            subtitle: Text(
                              '[$domainTag] ${alert.detail}',
                              style: const TextStyle(fontSize: 12),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            trailing: TextButton(
                              onPressed: () => widget.onNavigate(5),
                              child: const Text('Abrir'),
                            ),
                          );
                        }),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              flex: 2,
              child: Column(
                children: [
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Ações Rápidas', style: Theme.of(context).textTheme.titleMedium),
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              FilledButton.icon(
                                onPressed: () => widget.onOpenPadariaFpTab(0),
                                icon: const Icon(Icons.local_fire_department_outlined, size: 17),
                                label: const Text('Lançar Fornada'),
                              ),
                              OutlinedButton.icon(
                                onPressed: () => widget.onOpenPadariaFpTab(1),
                                icon: const Icon(Icons.delete_outline, size: 17),
                                label: const Text('Lançar Perda'),
                              ),
                              OutlinedButton.icon(
                                onPressed: () => widget.onNavigate(2),
                                icon: const Icon(Icons.bakery_dining_outlined, size: 17),
                                label: const Text('Pães Industriais'),
                              ),
                              OutlinedButton.icon(
                                onPressed: () => widget.onOpenInventoryTab(0),
                                icon: const Icon(Icons.inventory_2_outlined, size: 17),
                                label: const Text('Inventário'),
                              ),
                              OutlinedButton.icon(
                                onPressed: () => widget.onOpenInventoryTab(2),
                                icon: const Icon(Icons.fact_check_outlined, size: 17),
                                label: const Text('Conferência'),
                              ),
                              OutlinedButton.icon(
                                onPressed: () => widget.onNavigate(4),
                                icon: const Icon(Icons.cleaning_services_outlined, size: 17),
                                label: const Text('POP-14 Limpeza'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            dense: true,
                            title: const Text(
                              'Aviso de Média por Dia na Fornada',
                              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                            ),
                            subtitle: const Text(
                              'Mostra média das últimas 4 semanas ao lançar Fornada (rollback imediato).',
                              style: TextStyle(fontSize: 11.5),
                            ),
                            value: guardrailEnabled,
                            onChanged: (v) =>
                                ref.read(appSettingsServiceProvider).setWeekdayGuardrailEnabled(v),
                          ),
                          const Divider(height: 14),
                          Row(
                            children: [
                              const Icon(Icons.storage_outlined, size: 18, color: AppColors.success),
                              const SizedBox(width: 8),
                              Text('Base Local (${AppTheme.appVersion})',
                                  style: Theme.of(context).textTheme.titleMedium),
                            ],
                          ),
                          const SizedBox(height: 8),
                          catalogAsync.when(
                            loading: () => const SizedBox.shrink(),
                            error: (_, _) => const SizedBox.shrink(),
                            data: (stats) => Text(
                              '${stats['productsActive']} produtos ativos • ${stats['consumables']} consumíveis • ${stats['cleaningTasks']} tarefas POP-14',
                              style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
                            ),
                          ),
                          const SizedBox(height: 8),
                          SelectableText(
                            widget.itemFilePath,
                            style: const TextStyle(
                              fontFamily: 'Consolas',
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }

  /// Gráfico de 2 variáveis (Venda × Perda por dia) usando fl_chart
  Widget _buildVendaPerdaChartCard(List<DailyTrendPoint> points) {
    final maxVal = points.fold<int>(0, (m, p) {
      final hi = p.vendaPacks > p.perdaPacks ? p.vendaPacks : p.perdaPacks;
      return hi > m ? hi : m;
    });
    final maxY = (maxVal < 5 ? 5 : (maxVal * 1.2).ceil()).toDouble();
    final hasAnyData = points.any((p) => p.fornadaPacks > 0 || p.perdaPacks > 0);
    final shortFmt = DateFormat('dd/MM');

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.bar_chart_outlined, size: 20, color: AppColors.diaRed),
                const SizedBox(width: 8),
                Text('Gráfico Venda × Perda (Pacotes / Dia)', style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(width: 14),
                _legendDot(AppColors.success, 'Venda'),
                const SizedBox(width: 10),
                _legendDot(AppColors.danger, 'Perda'),
                const Spacer(),
                SegmentedButton<int>(
                  showSelectedIcon: false,
                  style: SegmentedButton.styleFrom(visualDensity: VisualDensity.compact),
                  segments: const [
                    ButtonSegment(value: 7, label: Text('7 dias')),
                    ButtonSegment(value: 14, label: Text('14 dias')),
                  ],
                  selected: {_chartDays},
                  onSelectionChanged: (sel) => setState(() => _chartDays = sel.first),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (!hasAnyData)
              const SizedBox(
                height: 140,
                child: Center(
                  child: Text(
                    'Sem registros de Fornada/Perda nos últimos dias para exibir o gráfico.',
                    style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
                  ),
                ),
              )
            else
              SizedBox(
                height: 210,
                child: BarChart(
                  BarChartData(
                    maxY: maxY,
                    alignment: BarChartAlignment.spaceAround,
                    gridData: FlGridData(
                      show: true,
                      drawVerticalLine: false,
                      getDrawingHorizontalLine: (_) => const FlLine(
                        color: AppColors.border,
                        strokeWidth: 1,
                      ),
                    ),
                    borderData: FlBorderData(show: false),
                    titlesData: FlTitlesData(
                      topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                      rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                      leftTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          reservedSize: 34,
                          getTitlesWidget: (val, _) => Text(
                            '${val.toInt()}',
                            style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                          ),
                        ),
                      ),
                      bottomTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          reservedSize: 28,
                          getTitlesWidget: (val, _) {
                            final idx = val.toInt();
                            if (idx < 0 || idx >= points.length) return const SizedBox.shrink();
                            final dt = parseIsoDate(points[idx].dateIso);
                            return Padding(
                              padding: const EdgeInsets.only(top: 6),
                              child: Text(
                                shortFmt.format(dt),
                                style: const TextStyle(fontSize: 10.5, color: AppColors.textSecondary),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                    barTouchData: BarTouchData(
                      touchTooltipData: BarTouchTooltipData(
                        getTooltipColor: (_) => AppColors.sidebarBg,
                        getTooltipItem: (group, groupIndex, rod, rodIndex) {
                          if (groupIndex < 0 || groupIndex >= points.length) return null;
                          final pt = points[groupIndex];
                          final dtStr = DateFormat('dd/MM (EEE)', 'pt_BR').format(parseIsoDate(pt.dateIso));
                          final pctStr = '${pt.lossPercent.toStringAsFixed(1).replaceAll('.', ',')}%';
                          return BarTooltipItem(
                            '$dtStr\nVenda: ${pt.vendaPacks} pct\nPerda: ${pt.perdaPacks} pct ($pctStr)',
                            const TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.w600),
                          );
                        },
                      ),
                    ),
                    barGroups: List.generate(points.length, (i) {
                      final pt = points[i];
                      final rodWidth = _chartDays == 7 ? 14.0 : 8.5;
                      return BarChartGroupData(
                        x: i,
                        barsSpace: 3,
                        barRods: [
                          BarChartRodData(
                            toY: pt.vendaPacks.toDouble(),
                            color: AppColors.success,
                            width: rodWidth,
                            borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
                          ),
                          BarChartRodData(
                            toY: pt.perdaPacks.toDouble(),
                            color: AppColors.danger,
                            width: rodWidth,
                            borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
                          ),
                        ],
                      );
                    }),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _legendDot(Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(3)),
        ),
        const SizedBox(width: 4),
        Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
      ],
    );
  }
}

class _DashboardMetricCard extends StatelessWidget {
  final String title;
  final String value;
  final String subtitle;
  final IconData icon;
  final Color color;
  final Color bgColor;
  final double? progress;
  final VoidCallback onTap;

  const _DashboardMetricCard({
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
    return Expanded(
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: bgColor,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(icon, color: color, size: 20),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        title,
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textSecondary,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  value,
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(color: color),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                if (progress != null) ...[
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: progress,
                      minHeight: 6,
                      backgroundColor: AppColors.background,
                      color: color,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}