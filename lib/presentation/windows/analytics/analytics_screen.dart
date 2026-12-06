import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_theme.dart';
import '../../../domain/services/alerts_service.dart';
import '../../../domain/services/analytics_service.dart';
import '../../../domain/services/production_service.dart';

class AnalyticsScreen extends ConsumerStatefulWidget {
  const AnalyticsScreen({super.key});

  @override
  ConsumerState<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends ConsumerState<AnalyticsScreen> with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  int _periodDays = 30;
  bool _showWeeklyAverages = false;

  static const List<Color> _causeColors = [
    AppColors.diaRed,
    AppColors.warning,
    AppColors.info,
    Color(0xFF7C3AED),
    Color(0xFF0D9488),
    Color(0xFF4B5563),
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Color _lossColor(double pct) {
    if (pct == 0) return AppColors.success;
    if (pct <= 10) return AppColors.info;
    if (pct <= 20) return AppColors.warning;
    return AppColors.danger;
  }

  Color _lossBg(double pct) {
    if (pct == 0) return AppColors.successSoft;
    if (pct <= 10) return AppColors.infoSoft;
    if (pct <= 20) return AppColors.warningSoft;
    return AppColors.dangerSoft;
  }

  @override
  Widget build(BuildContext context) {
    final snapshotAsync = ref.watch(analyticsSnapshotProvider(_periodDays));

    return snapshotAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Erro ao calcular análises: $e')),
      data: (snap) => Column(
        children: [
          // Barra de Período + KPIs Gerais
          Card(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: Row(
                children: [
                  const Icon(Icons.date_range_outlined, size: 18, color: AppColors.diaRed),
                  const SizedBox(width: 8),
                  const Text('Período:', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
                  const SizedBox(width: 10),
                  Wrap(
                    spacing: 6,
                    children: [
                      for (final d in [7, 14, 30, 90])
                        ChoiceChip(
                          label: Text('${d}d'),
                          selected: _periodDays == d,
                          onSelected: (_) => setState(() => _periodDays = d),
                        ),
                    ],
                  ),
                  const Spacer(),
                  _miniKpi('Fornada', '${snap.totalFornada} pct', AppColors.info),
                  const SizedBox(width: 18),
                  _miniKpi('Venda', '${snap.totalVenda} pct', AppColors.success),
                  const SizedBox(width: 18),
                  _miniKpi(
                    'Perda',
                    '${snap.totalPerda} (${snap.overallLossPercent.toStringAsFixed(1).replaceAll('.', ',')}%)',
                    _lossColor(snap.overallLossPercent),
                  ),
                  const SizedBox(width: 18),
                  _miniKpi(
                    'POP-14',
                    '${snap.overallCleaningCompliance.toStringAsFixed(0)}%',
                    snap.overallCleaningCompliance >= 90 ? AppColors.success : AppColors.warning,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Abas da Central de Análises
          Container(
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.border),
            ),
            child: TabBar(
              controller: _tabController,
              labelColor: AppColors.diaRed,
              unselectedLabelColor: AppColors.textSecondary,
              indicatorColor: AppColors.diaRed,
              tabs: const [
                Tab(icon: Icon(Icons.bar_chart_outlined), text: 'Padrão Semanal (Venda × Perda)'),
                Tab(icon: Icon(Icons.pie_chart_outline), text: 'Diagnóstico de Perdas'),
                Tab(icon: Icon(Icons.timeline_outlined), text: 'Burn-Rate & Ruptura'),
                Tab(icon: Icon(Icons.cleaning_services_outlined), text: 'Conformidade POP-14'),
              ],
            ),
          ),
          const SizedBox(height: 14),

          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildWeeklyPatternTab(snap),
                _buildLossDiagnosticsTab(snap),
                _buildBurnRateTab(snap),
                _buildCleaningComplianceTab(snap),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Aba 1: Padrão Semanal (Venda vs Perda por dia da semana)
  Widget _buildWeeklyPatternTab(AnalyticsSnapshot snap) {
    final points = snap.weekdayPattern;
    double maxY = 10.0;
    for (final pt in points) {
      final v = _showWeeklyAverages ? pt.avgVenda : pt.totalVenda.toDouble();
      final l = _showWeeklyAverages ? pt.avgPerda : pt.totalPerda.toDouble();
      if (v > maxY) maxY = v;
      if (l > maxY) maxY = l;
    }
    maxY = (maxY * 1.2).ceilToDouble();

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Gráfico de Barras Agrupadas (fl_chart)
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
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _showWeeklyAverages
                                  ? 'Média Diária por Dia da Semana (Padrão)'
                                  : 'Acumulado por Dia da Semana (últimos ${snap.periodDays}d)',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            const SizedBox(height: 2),
                            const Text(
                              'Verde: Venda (Fornada − Perda)  •  Vermelho: Perda',
                              style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                            ),
                          ],
                        ),
                      ),
                      ChoiceChip(
                        label: const Text('Acumulado'),
                        selected: !_showWeeklyAverages,
                        onSelected: (_) => setState(() => _showWeeklyAverages = false),
                      ),
                      const SizedBox(width: 6),
                      ChoiceChip(
                        label: const Text('Média / Dia'),
                        selected: _showWeeklyAverages,
                        onSelected: (_) => setState(() => _showWeeklyAverages = true),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Expanded(
                    child: snap.totalFornada == 0
                        ? const Center(
                            child: Text(
                              'Lance Fornadas e Perdas para visualizar o Padrão Semanal.',
                              style: TextStyle(color: AppColors.textSecondary),
                            ),
                          )
                        : BarChart(
                            BarChartData(
                              maxY: maxY,
                              barTouchData: BarTouchData(enabled: true),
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
                                    reservedSize: 38,
                                    getTitlesWidget: (val, meta) => Text(
                                      val.toInt().toString(),
                                      style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                                    ),
                                  ),
                                ),
                                bottomTitles: AxisTitles(
                                  sideTitles: SideTitles(
                                    showTitles: true,
                                    reservedSize: 28,
                                    getTitlesWidget: (val, meta) {
                                      final idx = val.toInt();
                                      if (idx < 0 || idx >= points.length) return const SizedBox.shrink();
                                      return Padding(
                                        padding: const EdgeInsets.only(top: 6),
                                        child: Text(
                                          points[idx].label,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w700,
                                            fontSize: 12,
                                            color: AppColors.textPrimary,
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                ),
                              ),
                              barGroups: List.generate(points.length, (i) {
                                final pt = points[i];
                                final v = _showWeeklyAverages ? pt.avgVenda : pt.totalVenda.toDouble();
                                final l = _showWeeklyAverages ? pt.avgPerda : pt.totalPerda.toDouble();
                                return BarChartGroupData(
                                  x: i,
                                  barsSpace: 6,
                                  barRods: [
                                    BarChartRodData(
                                      toY: v,
                                      color: AppColors.success,
                                      width: 16,
                                      borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
                                    ),
                                    BarChartRodData(
                                      toY: l,
                                      color: AppColors.danger,
                                      width: 16,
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
          ),
        ),
        const SizedBox(width: 16),

        // Tabela Resumo por Dia da Semana
        Expanded(
          flex: 2,
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Detalhamento por Dia (Padrão)', style: Theme.of(context).textTheme.titleMedium),
                  const Divider(height: 18),
                  Expanded(
                    child: ListView.separated(
                      itemCount: points.length,
                      separatorBuilder: (context, index) => const Divider(height: 1),
                      itemBuilder: (context, index) {
                        final pt = points[index];
                        return ListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          leading: SizedBox(
                            width: 40,
                            child: Text(
                              pt.label,
                              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5),
                            ),
                          ),
                          title: Text(
                            'Venda: ${pt.totalVenda} pct  •  Perda: ${pt.totalPerda} pct',
                            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                          ),
                          subtitle: Text(
                            pt.activeDaysCount > 0
                                ? 'Média: ${pt.avgVenda.toStringAsFixed(1).replaceAll('.', ',')} venda / ${pt.avgPerda.toStringAsFixed(1).replaceAll('.', ',')} perda (${pt.activeDaysCount} dia[s])'
                                : 'Sem registros neste dia da semana',
                            style: const TextStyle(fontSize: 11.5),
                          ),
                          trailing: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: _lossBg(pt.lossPercent),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              '${pt.lossPercent.toStringAsFixed(1).replaceAll('.', ',')}%',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: _lossColor(pt.lossPercent),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  /// Aba 2: Diagnóstico de Perdas (Pizza por Causa + Ranking por Produto)
  Widget _buildLossDiagnosticsTab(AnalyticsSnapshot snap) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Esquerda: Pizza por Causa
        Expanded(
          flex: 2,
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Perdas por Causa', style: Theme.of(context).textTheme.titleMedium),
                  if (snap.qualityDefectsCount > 0) ...[
                    const SizedBox(height: 4),
                    Text(
                      'Defeito de fabricação (rastreio CD): ${snap.qualityDefectsCount} pct',
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.info),
                    ),
                  ],
                  const Divider(height: 18),
                  if (snap.causeBreakdown.isEmpty)
                    const Expanded(
                      child: Center(
                        child: Text(
                          'Nenhuma perda registrada neste período.',
                          style: TextStyle(color: AppColors.textSecondary),
                        ),
                      ),
                    )
                  else ...[
                    SizedBox(
                      height: 210,
                      child: PieChart(
                        PieChartData(
                          sectionsSpace: 2,
                          centerSpaceRadius: 42,
                          sections: List.generate(snap.causeBreakdown.length, (i) {
                            final item = snap.causeBreakdown[i];
                            final color = _causeColors[i % _causeColors.length];
                            return PieChartSectionData(
                              value: item.packs.toDouble(),
                              color: color,
                              radius: 56,
                              title: '${item.sharePercent.toStringAsFixed(0)}%',
                              titleStyle: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            );
                          }),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Expanded(
                      child: ListView.separated(
                        itemCount: snap.causeBreakdown.length,
                        separatorBuilder: (context, index) => const SizedBox(height: 6),
                        itemBuilder: (context, index) {
                          final item = snap.causeBreakdown[index];
                          final color = _causeColors[index % _causeColors.length];
                          return Row(
                            children: [
                              Container(
                                width: 12,
                                height: 12,
                                decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(3)),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(item.cause, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
                              ),
                              Text(
                                '${item.packs} pct (${item.sharePercent.toStringAsFixed(1).replaceAll('.', ',')}%)',
                                style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                              ),
                            ],
                          );
                        },
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: 16),

        // Direita: Ranking de Produtos por % Perda
        Expanded(
          flex: 3,
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Ranking de Produtos por % Perda', style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 4),
                  const Text(
                    'Ordenado da maior para a menor taxa de perda no período selecionado.',
                    style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                  ),
                  const Divider(height: 18),
                  Expanded(
                    child: snap.productDiagnostics.isEmpty
                        ? const Center(
                            child: Text(
                              'Nenhum dado de produção/perda neste período.',
                              style: TextStyle(color: AppColors.textSecondary),
                            ),
                          )
                        : ListView.separated(
                            itemCount: snap.productDiagnostics.length,
                            separatorBuilder: (context, index) => const Divider(height: 1),
                            itemBuilder: (context, index) {
                              final row = snap.productDiagnostics[index];
                              return ListTile(
                                dense: true,
                                contentPadding: EdgeInsets.zero,
                                title: Text(
                                  '${row.product.scaleCode} | ${row.product.name} (${row.product.brand})',
                                  style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                                  overflow: TextOverflow.ellipsis,
                                ),
                                subtitle: Text(
                                  'Fornada: ${row.fornadaPacks} • Venda: ${row.vendaPacks} • Perda: ${row.perdaPacks}'
                                  '${row.perdaPacks > 0 ? " • Principal causa: ${row.topCause}" : ""}',
                                  style: const TextStyle(fontSize: 12),
                                ),
                                trailing: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: _lossBg(row.lossPercent),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    '${row.lossPercent.toStringAsFixed(1).replaceAll('.', ',')}%',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w800,
                                      color: _lossColor(row.lossPercent),
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  /// Aba 3: Burn-Rate & Linha do Tempo de Ruptura (14d Consumíveis / 10d Produtos)
  Widget _buildBurnRateTab(AnalyticsSnapshot snap) {
    final items = snap.stockoutTimeline;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Linha do Tempo de Ruptura & Burn-Rate', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 4),
            const Text(
              'Itens em janela de reposição (14 dias para Consumíveis • 10 dias para Produtos da Padaria), ordenados pelos que acabam primeiro.',
              style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
            ),
            const Divider(height: 18),
            Expanded(
              child: items.isEmpty
                  ? const Center(
                      child: Text(
                        'Nenhum produto ou consumível em risco de ruptura no momento.',
                        style: TextStyle(color: AppColors.textSecondary),
                      ),
                    )
                  : ListView.separated(
                      itemCount: items.length,
                      separatorBuilder: (context, index) => const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        final item = items[index];
                        final maxLead = item.itemType == 'consumable'
                            ? kConsumableFirstAlertDays.toDouble()
                            : kProductFirstAlertDays.toDouble();
                        final days = (item.daysRemainingEst ?? 0.0).clamp(0.0, maxLead);
                        final fill = (days / maxLead).clamp(0.0, 1.0);

                        final color = switch (item.severity) {
                          AlertSeverity.critico => AppColors.danger,
                          AlertSeverity.urgente => AppColors.warning,
                          AlertSeverity.atencao => const Color(0xFF9A3412),
                          AlertSeverity.aviso => AppColors.info,
                        };

                        return Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppColors.background,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      item.title,
                                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
                                    ),
                                  ),
                                  Text(
                                    item.daysRemainingEst != null
                                        ? '~${item.daysRemainingEst!.toStringAsFixed(1).replaceAll('.', ',')} dias restantes'
                                        : item.severity.stageLabel,
                                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5, color: color),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(item.detail, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                              const SizedBox(height: 8),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(4),
                                child: LinearProgressIndicator(
                                  value: fill == 0 ? 0.03 : fill,
                                  minHeight: 8,
                                  backgroundColor: AppColors.surface,
                                  color: color,
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  /// Aba 4: Conformidade de Limpeza POP-14
  Widget _buildCleaningComplianceTab(AnalyticsSnapshot snap) {
    final brFmt = DateFormat('dd/MM/yyyy');

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Esquerda: Taxas por Frequência
        Expanded(
          flex: 3,
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Taxa de Conformidade POP-14 (últimos ${snap.periodDays}d)',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const Divider(height: 18),
                  Expanded(
                    child: ListView.separated(
                      itemCount: snap.cleaningStats.length,
                      separatorBuilder: (context, index) => const SizedBox(height: 12),
                      itemBuilder: (context, index) {
                        final stat = snap.cleaningStats[index];
                        final pct = stat.compliancePercent;
                        final color = pct >= 90
                            ? AppColors.success
                            : pct >= 70
                                ? AppColors.warning
                                : AppColors.danger;

                        return Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: AppColors.background,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Text(
                                    stat.label,
                                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                                  ),
                                  const Spacer(),
                                  Text(
                                    stat.evaluatedCount > 0
                                        ? '${pct.toStringAsFixed(0)}% concluído no prazo'
                                        : 'Sem registros no período',
                                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5, color: color),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'Concluídas: ${stat.doneCount}  •  Atrasadas: ${stat.delayedCount}  •  Folga: ${stat.dayOffCount}',
                                style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                              ),
                              const SizedBox(height: 8),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(4),
                                child: LinearProgressIndicator(
                                  value: stat.evaluatedCount > 0 ? (pct / 100.0) : 0.0,
                                  minHeight: 8,
                                  backgroundColor: AppColors.surface,
                                  color: color,
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: 16),

        // Direita: Notas de Atraso Recentes
        Expanded(
          flex: 2,
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Ocorrências de Atraso (POP-14)', style: Theme.of(context).textTheme.titleMedium),
                  const Divider(height: 18),
                  Expanded(
                    child: snap.recentDelayLogs.isEmpty
                        ? const Center(
                            child: Text(
                              'Nenhum atraso de limpeza registrado neste período.',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: AppColors.textSecondary),
                            ),
                          )
                        : ListView.separated(
                            itemCount: snap.recentDelayLogs.length,
                            separatorBuilder: (context, index) => const Divider(height: 1),
                            itemBuilder: (context, index) {
                              final log = snap.recentDelayLogs[index];
                              final task = snap.taskMap[log.taskId];
                              return ListTile(
                                dense: true,
                                contentPadding: EdgeInsets.zero,
                                title: Text(
                                  '${task?.equipment ?? "Tarefa"} • ${brFmt.format(parseIsoDate(log.scheduledDate))}',
                                  style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                                ),
                                subtitle: Text(
                                  log.delayNote ?? 'Sem observação registrada.',
                                  style: const TextStyle(fontSize: 12, color: AppColors.warning),
                                ),
                              );
                            },
                          ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _miniKpi(String label, String value, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(label, style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
        Text(value, style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: color)),
      ],
    );
  }
}