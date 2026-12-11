import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_theme.dart';
import '../../../domain/services/alerts_service.dart';
import '../../../domain/services/analytics_service.dart';
import '../../../domain/services/daily_context_service.dart';
import '../../../domain/services/inventory_service.dart';
import '../../../domain/services/production_service.dart';
import '../../shared/ui_kit.dart';

class AnalyticsScreen extends ConsumerStatefulWidget {
  const AnalyticsScreen({super.key});

  @override
  ConsumerState<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends ConsumerState<AnalyticsScreen> with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  int _periodDays = 30;
  bool _showWeeklyAverages = false;
  String _weatherCategory = 'Todas';

  static const List<Color> _causeColors = [
    AppColors.diaRed,
    AppColors.warning,
    AppColors.info,
    Color(0xFF7C3AED),
    Color(0xFF0D9488),
    Color(0xFF4B5563),
    Color(0xFFDB2777),
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 6, vsync: this);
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

          // Abas Científicas da Central de Análises
          Container(
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.border),
            ),
            child: TabBar(
              controller: _tabController,
              isScrollable: true,
              tabAlignment: TabAlignment.start,
              labelColor: AppColors.diaRed,
              unselectedLabelColor: AppColors.textSecondary,
              indicatorColor: AppColors.diaRed,
              tabs: const [
                Tab(icon: Icon(Icons.show_chart, size: 18), text: 'Tendência & Clima'),
                Tab(icon: Icon(Icons.grid_on_outlined, size: 18), text: 'Mapa de Calor & Semana'),
                Tab(icon: Icon(Icons.pie_chart_outline, size: 18), text: 'Perdas (3 Vias)'),
                Tab(icon: Icon(Icons.bakery_dining_outlined, size: 18), text: 'Industriais (DV)'),
                Tab(icon: Icon(Icons.kitchen_outlined, size: 18), text: '3 Freezers & Ruptura'),
                Tab(icon: Icon(Icons.cleaning_services_outlined, size: 18), text: 'POP-14'),
              ],
            ),
          ),
          const SizedBox(height: 14),

          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildTrendAndWeatherTab(snap),
                _buildHeatmapAndWeeklyTab(snap),
                _buildLossDiagnosticsTab(snap),
                _buildIndustrialHorizonTab(snap),
                _buildFreezersAndBurnRateTab(snap),
                _buildCleaningComplianceTab(snap),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// ABA 1: Tendência 30d com Pins de Contexto + Impacto do Clima (Normal / Chuva / Tempestade)
  Widget _buildTrendAndWeatherTab(AnalyticsSnapshot snap) {
    final trend = snap.dailyTrend;
    final hasTrendData = trend.any((t) => t.fornada > 0 || t.perda > 0);
    double maxFornada = 10.0;
    for (final t in trend) {
      if (t.fornada > maxFornada) maxFornada = t.fornada.toDouble();
    }
    maxFornada = (maxFornada * 1.2).ceilToDouble();

    final weatherPoints = snap.weatherByCategory[_weatherCategory] ?? snap.weatherByCategory['Todas'] ?? [];
    double maxWeatherY = 10.0;
    for (final w in weatherPoints) {
      if (w.avgVenda > maxWeatherY) maxWeatherY = w.avgVenda;
      if (w.avgPerda > maxWeatherY) maxWeatherY = w.avgPerda;
    }
    maxWeatherY = (maxWeatherY * 1.25).ceilToDouble();

    return ListView(
      children: [
        // 1. Gráfico de Tendência Diária com Pins
        Card(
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
                          Text('Tendência Diária — Fornada vs. % Perda (últimos ${trend.length}d)',
                              style: Theme.of(context).textTheme.titleMedium),
                          const SizedBox(height: 2),
                          const Text(
                            'Azul: Fornada (pct)  •  Vermelho: % Perda (escala 0–100% proporcional)  •  Pins de Clima, Feriado SP e Promo',
                            style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                          ),
                        ],
                      ),
                    ),
                    const Wrap(
                      spacing: 6,
                      children: [
                        AppStatusBadge(label: 'Chuva', color: AppColors.info, backgroundColor: AppColors.infoSoft, fontSize: 10.5),
                        AppStatusBadge(label: 'Tempestade', color: AppColors.danger, backgroundColor: AppColors.dangerSoft, fontSize: 10.5),
                        AppStatusBadge(label: 'Feriado SP', color: AppColors.warning, backgroundColor: AppColors.warningSoft, fontSize: 10.5),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                SizedBox(
                  height: 220,
                  child: !hasTrendData
                      ? const Center(
                          child: Text(
                            'Lance Fornadas e Perdas para visualizar a tendência diária.',
                            style: TextStyle(color: AppColors.textSecondary),
                          ),
                        )
                      : LineChart(
                          LineChartData(
                            minY: 0,
                            maxY: maxFornada,
                            gridData: FlGridData(
                              show: true,
                              drawVerticalLine: false,
                              getDrawingHorizontalLine: (_) =>
                                  const FlLine(color: AppColors.border, strokeWidth: 1),
                            ),
                            borderData: FlBorderData(show: false),
                            lineTouchData: LineTouchData(
                              touchTooltipData: LineTouchTooltipData(
                                getTooltipItems: (spots) {
                                  return spots.map((s) {
                                    final idx = s.x.toInt();
                                    if (idx < 0 || idx >= trend.length) return null;
                                    final pt = trend[idx];
                                    final dt = DateFormat('dd/MM').format(pt.date);
                                    if (s.barIndex == 0) {
                                      final tags = <String>[
                                        if (pt.weather != kWeatherNormal) kWeatherLabels[pt.weather] ?? pt.weather,
                                        if (pt.isHoliday) pt.holidayName ?? 'Feriado',
                                        if (pt.hasPromo) 'Promo/Desc.',
                                        if (pt.eveningDiscount) 'Desc. Noturno',
                                        if (pt.isAnomaly) 'Anomalia',
                                      ];
                                      return LineTooltipItem(
                                        '$dt • Fornada: ${pt.fornada} pct\nVenda: ${pt.venda} • Perda: ${pt.perda} (${pt.lossPercent.toStringAsFixed(1)}%)'
                                        '${tags.isNotEmpty ? "\n${tags.join(" • ")}" : ""}',
                                        const TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.w600),
                                      );
                                    }
                                    return LineTooltipItem(
                                      '% Perda: ${pt.lossPercent.toStringAsFixed(1)}%',
                                      const TextStyle(color: Color(0xFFFCA5A5), fontSize: 11.5, fontWeight: FontWeight.w700),
                                    );
                                  }).toList();
                                },
                              ),
                            ),
                            titlesData: FlTitlesData(
                              topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                              rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                              leftTitles: AxisTitles(
                                sideTitles: SideTitles(
                                  showTitles: true,
                                  reservedSize: 36,
                                  getTitlesWidget: (v, _) => Text(
                                    v.toInt().toString(),
                                    style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                                  ),
                                ),
                              ),
                              bottomTitles: AxisTitles(
                                sideTitles: SideTitles(
                                  showTitles: true,
                                  reservedSize: 28,
                                  interval: trend.length > 14 ? 3 : 1,
                                  getTitlesWidget: (v, _) {
                                    final idx = v.toInt();
                                    if (idx < 0 || idx >= trend.length) return const SizedBox.shrink();
                                    return Padding(
                                      padding: const EdgeInsets.only(top: 6),
                                      child: Text(
                                        DateFormat('dd/MM').format(trend[idx].date),
                                        style: const TextStyle(fontSize: 10.5, color: AppColors.textSecondary),
                                      ),
                                    );
                                  },
                                ),
                              ),
                            ),
                            lineBarsData: [
                              // Linha 1: Fornada (pct)
                              LineChartBarData(
                                isCurved: true,
                                color: AppColors.info,
                                barWidth: 2.5,
                                belowBarData: BarAreaData(
                                  show: true,
                                  color: AppColors.info.withValues(alpha: 0.08),
                                ),
                                dotData: FlDotData(
                                  show: true,
                                  getDotPainter: (spot, _, _, idx) {
                                    final pt = trend[idx];
                                    Color c = AppColors.info;
                                    double r = 3;
                                    if (pt.weather == kWeatherTempestade || pt.isAnomaly) {
                                      c = AppColors.danger;
                                      r = 5;
                                    } else if (pt.isHoliday) {
                                      c = AppColors.warning;
                                      r = 5;
                                    } else if (pt.weather == kWeatherChuva) {
                                      c = const Color(0xFF0284C7);
                                      r = 4.5;
                                    }
                                    return FlDotCirclePainter(radius: r, color: c, strokeColor: Colors.white, strokeWidth: 1.5);
                                  },
                                ),
                                spots: List.generate(
                                  trend.length,
                                  (i) => FlSpot(i.toDouble(), trend[i].fornada.toDouble()),
                                ),
                              ),
                              // Linha 2: % Perda (normalizada na altura do gráfico)
                              LineChartBarData(
                                isCurved: true,
                                color: AppColors.diaRed,
                                barWidth: 2,
                                dashArray: [5, 4],
                                dotData: const FlDotData(show: false),
                                spots: List.generate(
                                  trend.length,
                                  (i) => FlSpot(
                                    i.toDouble(),
                                    (trend[i].lossPercent.clamp(0, 100) / 100.0) * maxFornada,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                ),
                // Notas recentes do Diário da Padaria
                if (trend.any((t) => (t.labNote ?? '').isNotEmpty || t.isAnomaly)) ...[
                  const Divider(height: 22),
                  const Text('Notas & Eventos Registrados no Diário',
                      style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: trend
                        .where((t) => (t.labNote ?? '').isNotEmpty || t.isAnomaly)
                        .toList()
                        .reversed
                        .take(8)
                        .map((t) {
                      final dt = DateFormat('dd/MM').format(t.date);
                      final detail = [
                        if (t.isAnomaly) t.anomalyReason ?? 'Anomalia',
                        if ((t.labNote ?? '').isNotEmpty) t.labNote!,
                      ].join(' — ');
                      return AppStatusBadge(
                        label: '$dt: $detail',
                        color: t.isAnomaly ? AppColors.danger : AppColors.textPrimary,
                        backgroundColor: t.isAnomaly ? AppColors.dangerSoft : AppColors.background,
                      );
                    }).toList(),
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),

        // 2. Impacto do Clima (Normal vs Chuva vs Tempestade)
        Card(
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
                          Text('Impacto do Clima — Normal vs. Chuva vs. Tempestade',
                              style: Theme.of(context).textTheme.titleMedium),
                          const SizedBox(height: 2),
                          const Text(
                            'Média diária de Venda (verde) e Perda (vermelho) agrupada pelo clima registrado no Diário da Padaria.',
                            style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: ['Todas', ...kProductCategories]
                        .map(
                          (cat) => Padding(
                            padding: const EdgeInsets.only(right: 6),
                            child: ChoiceChip(
                              visualDensity: VisualDensity.compact,
                              label: Text(cat, style: const TextStyle(fontSize: 12)),
                              selected: _weatherCategory == cat,
                              onSelected: (_) => setState(() => _weatherCategory = cat),
                            ),
                          ),
                        )
                        .toList(),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 3,
                      child: SizedBox(
                        height: 200,
                        child: BarChart(
                          BarChartData(
                            maxY: maxWeatherY,
                            gridData: FlGridData(
                              show: true,
                              drawVerticalLine: false,
                              getDrawingHorizontalLine: (_) =>
                                  const FlLine(color: AppColors.border, strokeWidth: 1),
                            ),
                            borderData: FlBorderData(show: false),
                            titlesData: FlTitlesData(
                              topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                              rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                              leftTitles: AxisTitles(
                                sideTitles: SideTitles(
                                  showTitles: true,
                                  reservedSize: 36,
                                  getTitlesWidget: (v, _) => Text(
                                    v.toInt().toString(),
                                    style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                                  ),
                                ),
                              ),
                              bottomTitles: AxisTitles(
                                sideTitles: SideTitles(
                                  showTitles: true,
                                  reservedSize: 28,
                                  getTitlesWidget: (v, _) {
                                    final idx = v.toInt();
                                    if (idx < 0 || idx >= weatherPoints.length) return const SizedBox.shrink();
                                    return Padding(
                                      padding: const EdgeInsets.only(top: 6),
                                      child: Text(
                                        weatherPoints[idx].label,
                                        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
                                      ),
                                    );
                                  },
                                ),
                              ),
                            ),
                            barGroups: List.generate(weatherPoints.length, (i) {
                              final pt = weatherPoints[i];
                              return BarChartGroupData(
                                x: i,
                                barsSpace: 8,
                                barRods: [
                                  BarChartRodData(
                                    toY: pt.avgVenda,
                                    color: AppColors.success,
                                    width: 24,
                                    borderRadius: const BorderRadius.vertical(top: Radius.circular(5)),
                                  ),
                                  BarChartRodData(
                                    toY: pt.avgPerda,
                                    color: AppColors.danger,
                                    width: 24,
                                    borderRadius: const BorderRadius.vertical(top: Radius.circular(5)),
                                  ),
                                ],
                              );
                            }),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 18),
                    Expanded(
                      flex: 2,
                      child: Column(
                        children: weatherPoints.map((pt) {
                          return Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: AppColors.background,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: AppColors.border),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        '${pt.label} (${pt.daysCount} dia[s])',
                                        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                                      ),
                                      Text(
                                        pt.daysCount > 0
                                            ? 'Média: ${pt.avgVenda.toStringAsFixed(1).replaceAll('.', ',')} venda • ${pt.avgPerda.toStringAsFixed(1).replaceAll('.', ',')} perda'
                                            : 'Sem dias registrados',
                                        style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
                                      ),
                                    ],
                                  ),
                                ),
                                AppStatusBadge(
                                  label: '${pt.lossPercent.toStringAsFixed(1).replaceAll('.', ',')}%',
                                  color: _lossColor(pt.lossPercent),
                                  backgroundColor: _lossBg(pt.lossPercent),
                                ),
                              ],
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  /// ABA 2: Mapa de Calor (Produto x Dia da Semana) + Padrão Semanal
  Widget _buildHeatmapAndWeeklyTab(AnalyticsSnapshot snap) {
    final points = snap.weekdayPattern;
    double maxY = 10.0;
    for (final pt in points) {
      final v = _showWeeklyAverages ? pt.avgVenda : pt.totalVenda.toDouble();
      final l = _showWeeklyAverages ? pt.avgPerda : pt.totalPerda.toDouble();
      if (v > maxY) maxY = v;
      if (l > maxY) maxY = l;
    }
    maxY = (maxY * 1.2).ceilToDouble();

    return ListView(
      children: [
        // 1. Mapa de Calor de Perda (Produto x Dia da Semana)
        Card(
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
                          Text('Mapa de Calor de Perda — Produto × Dia da Semana (Top 15)',
                              style: Theme.of(context).textTheme.titleMedium),
                          const SizedBox(height: 2),
                          const Text(
                            'Identifica vazamentos específicos de cada dia da semana por produto.',
                            style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                          ),
                        ],
                      ),
                    ),
                    const Wrap(
                      spacing: 6,
                      children: [
                        AppStatusBadge(label: '0%', color: AppColors.success, backgroundColor: AppColors.successSoft, fontSize: 10.5),
                        AppStatusBadge(label: '≤10%', color: AppColors.info, backgroundColor: AppColors.infoSoft, fontSize: 10.5),
                        AppStatusBadge(label: '≤20%', color: AppColors.warning, backgroundColor: AppColors.warningSoft, fontSize: 10.5),
                        AppStatusBadge(label: '>20%', color: AppColors.danger, backgroundColor: AppColors.dangerSoft, fontSize: 10.5),
                      ],
                    ),
                  ],
                ),
                const Divider(height: 18),
                if (snap.heatmapRows.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 28),
                    child: Center(
                      child: Text(
                        'Lance Fornadas e Perdas para preencher o Mapa de Calor.',
                        style: TextStyle(color: AppColors.textSecondary),
                      ),
                    ),
                  )
                else
                  Column(
                    children: [
                      // Cabeçalho da grade
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Row(
                          children: [
                            const Expanded(
                              flex: 4,
                              child: Text('Produto', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12)),
                            ),
                            for (final lbl in kWeekdayShortLabels)
                              Expanded(
                                child: Text(
                                  lbl,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
                                ),
                              ),
                            const SizedBox(
                              width: 58,
                              child: Text('Total',
                                  textAlign: TextAlign.right,
                                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12)),
                            ),
                          ],
                        ),
                      ),
                      const Divider(height: 1),
                      ...snap.heatmapRows.map((row) {
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Row(
                            children: [
                              Expanded(
                                flex: 4,
                                child: Text(
                                  '${row.product.scaleCode} ${row.product.name}',
                                  style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              for (int d = 1; d <= 7; d++)
                                Expanded(
                                  child: Builder(
                                    builder: (_) {
                                      final cell = row.byWeekday[d];
                                      final pct = cell?.lossPercent;
                                      return Tooltip(
                                        message: pct == null
                                            ? '${kWeekdayShortLabels[d - 1]}: Sem fornada'
                                            : '${kWeekdayShortLabels[d - 1]}: Fornada ${cell!.fornada} • Perda ${cell.perda} (${pct.toStringAsFixed(1)}%)',
                                        child: Container(
                                          margin: const EdgeInsets.symmetric(horizontal: 2),
                                          padding: const EdgeInsets.symmetric(vertical: 5),
                                          alignment: Alignment.center,
                                          decoration: BoxDecoration(
                                            color: pct == null ? AppColors.background : _lossBg(pct),
                                            borderRadius: BorderRadius.circular(5),
                                          ),
                                          child: Text(
                                            pct == null ? '—' : '${pct.toStringAsFixed(0)}%',
                                            style: TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w700,
                                              color: pct == null ? AppColors.textSecondary : _lossColor(pct),
                                            ),
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                ),
                              SizedBox(
                                width: 58,
                                child: Text(
                                  '${row.overallLossPercent.toStringAsFixed(1).replaceAll('.', ',')}%',
                                  textAlign: TextAlign.right,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w800,
                                    color: _lossColor(row.overallLossPercent),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      }),
                    ],
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),

        // 2. Gráfico Padrão Semanal (Venda vs Perda)
        Card(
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
                                ? 'Média Diária por Dia da Semana'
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
                const SizedBox(height: 16),
                SizedBox(
                  height: 210,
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
                              getDrawingHorizontalLine: (_) =>
                                  const FlLine(color: AppColors.border, strokeWidth: 1),
                            ),
                            borderData: FlBorderData(show: false),
                            titlesData: FlTitlesData(
                              topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                              rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                              leftTitles: AxisTitles(
                                sideTitles: SideTitles(
                                  showTitles: true,
                                  reservedSize: 38,
                                  getTitlesWidget: (val, _) => Text(
                                    val.toInt().toString(),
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
                                    return Padding(
                                      padding: const EdgeInsets.only(top: 6),
                                      child: Text(
                                        points[idx].label,
                                        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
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
      ],
    );
  }

  /// ABA 3: Diagnóstico de Perdas 3 Vias (Demanda vs Execução vs Qualidade CD/Marca)
  Widget _buildLossDiagnosticsTab(AnalyticsSnapshot snap) {
    final w3 = snap.threeWayWaste;
    final brands = snap.wasteByBrand.take(8).toList();
    double maxBrandY = 5.0;
    for (final b in brands) {
      if (b.total > maxBrandY) maxBrandY = b.total.toDouble();
    }
    maxBrandY = (maxBrandY * 1.2).ceilToDouble();

    return ListView(
      children: [
        // Cartões 3 Vias: Demanda | Execução | Qualidade CD
        Row(
          children: [
            Expanded(
              child: _wasteBucketCard(
                title: 'Erro de Demanda (Previsão)',
                subtitle: 'Causa: Vencida',
                packs: w3.demandPacks,
                pct: w3.demandPct,
                color: AppColors.warning,
                bg: AppColors.warningSoft,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _wasteBucketCard(
                title: 'Erro de Execução (Forno / Processo)',
                subtitle: 'Queimada, Crua, Queda, Equipamento quebrado',
                packs: w3.executionPacks,
                pct: w3.executionPct,
                color: AppColors.diaRed,
                bg: AppColors.diaRedSoft,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _wasteBucketCard(
                title: 'Qualidade CD / Marca',
                subtitle: 'Defeito de fabricação (rastreio CD)',
                packs: w3.cdQualityPacks,
                pct: w3.cdQualityPct,
                color: AppColors.info,
                bg: AppColors.infoSoft,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),

        // Barras Empilhadas por Marca (Controlável vs Qualidade CD)
        if (brands.isNotEmpty) ...[
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Perdas por Marca — Demanda × Execução × Qualidade CD',
                      style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 4),
                  const Text(
                    'Âmbar: Vencida (Demanda)  •  Vermelho: Execução/Forno  •  Azul: Defeito de Fabricação (CD)',
                    style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    height: 190,
                    child: BarChart(
                      BarChartData(
                        maxY: maxBrandY,
                        gridData: FlGridData(
                          show: true,
                          drawVerticalLine: false,
                          getDrawingHorizontalLine: (_) =>
                              const FlLine(color: AppColors.border, strokeWidth: 1),
                        ),
                        borderData: FlBorderData(show: false),
                        titlesData: FlTitlesData(
                          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                          leftTitles: AxisTitles(
                            sideTitles: SideTitles(
                              showTitles: true,
                              reservedSize: 34,
                              getTitlesWidget: (v, _) => Text(
                                v.toInt().toString(),
                                style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                              ),
                            ),
                          ),
                          bottomTitles: AxisTitles(
                            sideTitles: SideTitles(
                              showTitles: true,
                              reservedSize: 28,
                              getTitlesWidget: (v, _) {
                                final idx = v.toInt();
                                if (idx < 0 || idx >= brands.length) return const SizedBox.shrink();
                                final name = brands[idx].brand;
                                final short = name.length > 10 ? '${name.substring(0, 9)}.' : name;
                                return Padding(
                                  padding: const EdgeInsets.only(top: 6),
                                  child: Text(short,
                                      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                                );
                              },
                            ),
                          ),
                        ),
                        barGroups: List.generate(brands.length, (i) {
                          final b = brands[i];
                          final dEnd = b.demandPacks.toDouble();
                          final eEnd = dEnd + b.executionPacks.toDouble();
                          final cEnd = eEnd + b.cdQualityPacks.toDouble();
                          return BarChartGroupData(
                            x: i,
                            barRods: [
                              BarChartRodData(
                                toY: cEnd,
                                width: 26,
                                borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
                                rodStackItems: [
                                  BarChartRodStackItem(0, dEnd, AppColors.warning),
                                  BarChartRodStackItem(dEnd, eEnd, AppColors.diaRed),
                                  BarChartRodStackItem(eEnd, cEnd, AppColors.info),
                                ],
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
          const SizedBox(height: 16),
        ],

        // Pizza por Causa + Ranking de Produtos por % Perda
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 2,
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Perdas por Causa', style: Theme.of(context).textTheme.titleMedium),
                      const Divider(height: 18),
                      if (snap.causeBreakdown.isEmpty)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 40),
                          child: Center(
                            child: Text(
                              'Nenhuma perda registrada neste período.',
                              style: TextStyle(color: AppColors.textSecondary),
                            ),
                          ),
                        )
                      else ...[
                        SizedBox(
                          height: 190,
                          child: PieChart(
                            PieChartData(
                              sectionsSpace: 2,
                              centerSpaceRadius: 38,
                              sections: List.generate(snap.causeBreakdown.length, (i) {
                                final item = snap.causeBreakdown[i];
                                final color = _causeColors[i % _causeColors.length];
                                return PieChartSectionData(
                                  value: item.packs.toDouble(),
                                  color: color,
                                  radius: 50,
                                  title: '${item.sharePercent.toStringAsFixed(0)}%',
                                  titleStyle: const TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.white,
                                  ),
                                );
                              }),
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        ...List.generate(snap.causeBreakdown.length, (index) {
                          final item = snap.causeBreakdown[index];
                          final color = _causeColors[index % _causeColors.length];
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 6),
                            child: Row(
                              children: [
                                Container(
                                  width: 11,
                                  height: 11,
                                  decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(3)),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(item.cause,
                                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                                ),
                                Text(
                                  '${item.packs} pct (${item.sharePercent.toStringAsFixed(1).replaceAll('.', ',')}%)',
                                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                                ),
                              ],
                            ),
                          );
                        }),
                      ],
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              flex: 3,
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Ranking de Produtos por % Perda', style: Theme.of(context).textTheme.titleMedium),
                      const Divider(height: 18),
                      if (snap.productDiagnostics.isEmpty)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 40),
                          child: Center(
                            child: Text(
                              'Nenhum dado de produção/perda neste período.',
                              style: TextStyle(color: AppColors.textSecondary),
                            ),
                          ),
                        )
                      else
                        ...snap.productDiagnostics.take(15).map((row) {
                          return Column(
                            children: [
                              ListTile(
                                dense: true,
                                contentPadding: EdgeInsets.zero,
                                title: Text(
                                  '${row.product.scaleCode} | ${row.product.name} (${row.product.brand})',
                                  style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                                  overflow: TextOverflow.ellipsis,
                                ),
                                subtitle: Text(
                                  'Fornada: ${row.fornadaPacks} • Venda: ${row.vendaPacks} • Perda: ${row.perdaPacks}'
                                  '${row.perdaPacks > 0 ? " • Principal: ${row.topCause}" : ""}',
                                  style: const TextStyle(fontSize: 12),
                                ),
                                trailing: AppStatusBadge(
                                  label: '${row.lossPercent.toStringAsFixed(1).replaceAll('.', ',')}%',
                                  color: _lossColor(row.lossPercent),
                                  backgroundColor: _lossBg(row.lossPercent),
                                ),
                              ),
                              const Divider(height: 1),
                            ],
                          );
                        }),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  /// ABA 4: Horizonte DV & Taxa de Resgate — Pães Industriais
  Widget _buildIndustrialHorizonTab(AnalyticsSnapshot snap) {
    final ind = snap.industrialHorizon;
    double maxY = 5.0;
    for (final b in ind.liveBuckets) {
      if (b.unitsCount > maxY) maxY = b.unitsCount.toDouble();
    }
    maxY = (maxY * 1.25).ceilToDouble();

    Color bucketColor(String key) => switch (key) {
          'vencido' => AppColors.danger,
          'd0_2' => AppColors.warning,
          'd3_5' => const Color(0xFF0284C7),
          'd6_10' => AppColors.info,
          _ => AppColors.success,
        };

    return Row(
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
                  Text('Horizonte de Validade (DV) — Prateleira Atual',
                      style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 4),
                  Text(
                    'Total na prateleira: ${ind.totalActiveBatches} lote(s) • ${ind.totalActiveUnits} unidade(s)',
                    style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: 20),
                  Expanded(
                    child: ind.totalActiveUnits == 0
                        ? const AppEmptyState(
                            icon: Icons.bakery_dining_outlined,
                            title: 'Nenhum pão industrial ativo na prateleira',
                            subtitle: 'Registre lotes em Pães Industriais ou pelo Scanner Android.',
                          )
                        : BarChart(
                            BarChartData(
                              maxY: maxY,
                              gridData: FlGridData(
                                show: true,
                                drawVerticalLine: false,
                                getDrawingHorizontalLine: (_) =>
                                    const FlLine(color: AppColors.border, strokeWidth: 1),
                              ),
                              borderData: FlBorderData(show: false),
                              titlesData: FlTitlesData(
                                topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                                rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                                leftTitles: AxisTitles(
                                  sideTitles: SideTitles(
                                    showTitles: true,
                                    reservedSize: 36,
                                    getTitlesWidget: (v, _) => Text(
                                      v.toInt().toString(),
                                      style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                                    ),
                                  ),
                                ),
                                bottomTitles: AxisTitles(
                                  sideTitles: SideTitles(
                                    showTitles: true,
                                    reservedSize: 32,
                                    getTitlesWidget: (v, _) {
                                      final idx = v.toInt();
                                      if (idx < 0 || idx >= ind.liveBuckets.length) return const SizedBox.shrink();
                                      return Padding(
                                        padding: const EdgeInsets.only(top: 6),
                                        child: Text(
                                          ind.liveBuckets[idx].label,
                                          style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
                                        ),
                                      );
                                    },
                                  ),
                                ),
                              ),
                              barGroups: List.generate(ind.liveBuckets.length, (i) {
                                final b = ind.liveBuckets[i];
                                return BarChartGroupData(
                                  x: i,
                                  barRods: [
                                    BarChartRodData(
                                      toY: b.unitsCount.toDouble(),
                                      color: bucketColor(b.key),
                                      width: 34,
                                      borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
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
        Expanded(
          flex: 2,
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Taxa de Resgate — Preço Reduzido (${snap.periodDays}d)',
                      style: Theme.of(context).textTheme.titleMedium),
                  const Divider(height: 18),
                  if (ind.discountedBatchesPeriod == 0)
                    const Expanded(
                      child: Center(
                        child: Text(
                          'Nenhum lote entrou em Preço Reduzido neste período.\nQuando marcar lotes como "Reduzir Preço", a taxa de escoamento aparecerá aqui.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: AppColors.textSecondary, fontSize: 12.5),
                        ),
                      ),
                    )
                  else ...[
                    Center(
                      child: Column(
                        children: [
                          Text(
                            '${ind.rescueRatePercent.toStringAsFixed(0)}%',
                            style: TextStyle(
                              fontSize: 40,
                              fontWeight: FontWeight.w800,
                              color: ind.rescueRatePercent >= 70 ? AppColors.success : AppColors.warning,
                            ),
                          ),
                          const Text('das unidades reduzidas foram escoadas',
                              style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary)),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    _statRow('Lotes com Preço Reduzido', '${ind.discountedBatchesPeriod}'),
                    _statRow('Unidades Iniciais', '${ind.discountedInitialUnits} un'),
                    _statRow('Escoadas / Resgatadas', '${ind.discountedRescuedUnits} un', color: AppColors.success),
                    _statRow('Retiradas Vencidas', '${ind.discountedRetiredUnits} un', color: AppColors.danger),
                    const SizedBox(height: 14),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: (ind.rescueRatePercent / 100.0).clamp(0.0, 1.0),
                        minHeight: 10,
                        backgroundColor: AppColors.dangerSoft,
                        color: AppColors.success,
                      ),
                    ),
                  ],
                  const Divider(height: 24),
                  const Text('Resumo por Faixa de DV', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                  const SizedBox(height: 8),
                  ...ind.liveBuckets.map(
                    (b) => Padding(
                      padding: const EdgeInsets.only(bottom: 5),
                      child: Row(
                        children: [
                          Container(
                            width: 10,
                            height: 10,
                            decoration: BoxDecoration(color: bucketColor(b.key), borderRadius: BorderRadius.circular(3)),
                          ),
                          const SizedBox(width: 8),
                          Expanded(child: Text(b.label, style: const TextStyle(fontSize: 12.5))),
                          Text(
                            '${b.unitsCount} un (${b.batchCount} lote[s])',
                            style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                          ),
                        ],
                      ),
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

  /// ABA 5: Mapa dos 3 Freezers + Pacotes Abertos + Linha do Tempo de Ruptura
  Widget _buildFreezersAndBurnRateTab(AnalyticsSnapshot snap) {
    final cats = snap.freezerByCategory;
    double maxCatY = 5.0;
    for (final c in cats) {
      if (c.total > maxCatY) maxCatY = c.total.toDouble();
    }
    maxCatY = (maxCatY * 1.2).ceilToDouble();

    return ListView(
      children: [
        // 1. Mapa dos 3 Freezers + Falsa Falta + Pacotes Abertos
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
                      Text('Mapa dos 3 Freezers por Categoria', style: Theme.of(context).textTheme.titleMedium),
                      const SizedBox(height: 4),
                      const Text(
                        'Vermelho: Freezer Padaria  •  Azul: Reserva Branco  •  Verde: Reserva Vidro',
                        style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        height: 210,
                        child: BarChart(
                          BarChartData(
                            maxY: maxCatY,
                            gridData: FlGridData(
                              show: true,
                              drawVerticalLine: false,
                              getDrawingHorizontalLine: (_) =>
                                  const FlLine(color: AppColors.border, strokeWidth: 1),
                            ),
                            borderData: FlBorderData(show: false),
                            titlesData: FlTitlesData(
                              topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                              rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                              leftTitles: AxisTitles(
                                sideTitles: SideTitles(
                                  showTitles: true,
                                  reservedSize: 34,
                                  getTitlesWidget: (v, _) => Text(
                                    v.toInt().toString(),
                                    style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                                  ),
                                ),
                              ),
                              bottomTitles: AxisTitles(
                                sideTitles: SideTitles(
                                  showTitles: true,
                                  reservedSize: 28,
                                  getTitlesWidget: (v, _) {
                                    final idx = v.toInt();
                                    if (idx < 0 || idx >= cats.length) return const SizedBox.shrink();
                                    final raw = cats[idx].category;
                                    final short = raw.length > 9 ? '${raw.substring(0, 8)}.' : raw;
                                    return Padding(
                                      padding: const EdgeInsets.only(top: 6),
                                      child: Text(short,
                                          style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700)),
                                    );
                                  },
                                ),
                              ),
                            ),
                            barGroups: List.generate(cats.length, (i) {
                              final c = cats[i];
                              final pEnd = c.padariaQty.toDouble();
                              final bEnd = pEnd + c.brancoQty.toDouble();
                              final vEnd = bEnd + c.vidroQty.toDouble();
                              return BarChartGroupData(
                                x: i,
                                barRods: [
                                  BarChartRodData(
                                    toY: vEnd,
                                    width: 24,
                                    borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
                                    rodStackItems: [
                                      BarChartRodStackItem(0, pEnd, AppColors.diaRed),
                                      BarChartRodStackItem(pEnd, bEnd, AppColors.info),
                                      BarChartRodStackItem(bEnd, vEnd, AppColors.success),
                                    ],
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
            Expanded(
              flex: 2,
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Transferências & Pós-Aberto', style: Theme.of(context).textTheme.titleMedium),
                      const Divider(height: 16),
                      if (snap.falseShortageProducts.isNotEmpty) ...[
                        const Text(
                          'Falsa Falta (0 na Padaria, mas há na Reserva):',
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.warning),
                        ),
                        const SizedBox(height: 6),
                        ...snap.falseShortageProducts.take(5).map(
                              (pr) => Padding(
                                padding: const EdgeInsets.only(bottom: 4),
                                child: Text(
                                  '• ${pr.name}: Branco ${pr.qtyReservaBranco} | Vidro ${pr.qtyReservaVidro}',
                                  style: const TextStyle(fontSize: 12),
                                ),
                              ),
                            ),
                        const Divider(height: 16),
                      ],
                      Text(
                        'Pacotes Abertos Ativos (${snap.agingOpenBags.length})',
                        style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 6),
                      if (snap.agingOpenBags.isEmpty)
                        const Text('Nenhum pacote aberto no momento.',
                            style: TextStyle(fontSize: 12, color: AppColors.textSecondary))
                      else
                        ...snap.agingOpenBags.take(6).map((info) {
                          final expired = info.daysUntilExpiry < 0;
                          final color = expired
                              ? AppColors.danger
                              : info.isWarning
                                  ? AppColors.warning
                                  : AppColors.success;
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 5),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    '${info.product.name} (${info.daysOpen}d aberto)',
                                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                AppStatusBadge(
                                  label: expired
                                      ? 'VENCIDO'
                                      : 'Vence ${info.daysUntilExpiry}d',
                                  color: color,
                                  backgroundColor: expired
                                      ? AppColors.dangerSoft
                                      : info.isWarning
                                          ? AppColors.warningSoft
                                          : AppColors.successSoft,
                                  fontSize: 10.5,
                                ),
                              ],
                            ),
                          );
                        }),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),

        // 2. Burn-Rate & Linha do Tempo de Ruptura
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Linha do Tempo de Ruptura & Burn-Rate', style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 4),
                const Text(
                  'Itens em janela de reposição (14d Consumíveis • 10d Produtos), ordenados pelos que acabam primeiro.',
                  style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                ),
                const Divider(height: 16),
                if (snap.stockoutTimeline.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 20),
                    child: Center(
                      child: Text(
                        'Nenhum produto ou consumível em risco de ruptura no momento.',
                        style: TextStyle(color: AppColors.textSecondary),
                      ),
                    ),
                  )
                else
                  ...snap.stockoutTimeline.map((item) {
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
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.all(10),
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
                                child: Text(item.title,
                                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                              ),
                              Text(
                                item.daysRemainingEst != null
                                    ? '~${item.daysRemainingEst!.toStringAsFixed(1).replaceAll('.', ',')} dias'
                                    : item.severity.stageLabel,
                                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12, color: color),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(item.detail, style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary)),
                          const SizedBox(height: 6),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: LinearProgressIndicator(
                              value: fill == 0 ? 0.03 : fill,
                              minHeight: 7,
                              backgroundColor: AppColors.surface,
                              color: color,
                            ),
                          ),
                        ],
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

  /// ABA 6: Conformidade de Limpeza POP-14
  Widget _buildCleaningComplianceTab(AnalyticsSnapshot snap) {
    final brFmt = DateFormat('dd/MM/yyyy');

    return Row(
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
                  Text(
                    'Taxa de Conformidade POP-14 (últimos ${snap.periodDays}d)',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const Divider(height: 18),
                  Expanded(
                    child: ListView.separated(
                      itemCount: snap.cleaningStats.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 12),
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
                                  Text(stat.label,
                                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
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
                            separatorBuilder: (_, _) => const Divider(height: 1),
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

  Widget _wasteBucketCard({
    required String title,
    required String subtitle,
    required int packs,
    required double pct,
    required Color color,
    required Color bg,
  }) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
                ),
                AppStatusBadge(
                  label: '${pct.toStringAsFixed(1).replaceAll('.', ',')}%',
                  color: color,
                  backgroundColor: bg,
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text('$packs pct', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: color)),
            const SizedBox(height: 2),
            Text(subtitle, style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary)),
          ],
        ),
      ),
    );
  }

  Widget _statRow(String label, String value, {Color? color}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(child: Text(label, style: const TextStyle(fontSize: 13, color: AppColors.textSecondary))),
          Text(value, style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: color)),
        ],
      ),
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