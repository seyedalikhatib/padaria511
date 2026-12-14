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
    AppColors.metricPerda,
    AppColors.warning,
    AppColors.info,
    AppColors.weatherTempestade,
    AppColors.calendarFerias,
    AppColors.metricFornada,
    AppColors.urgentOrange,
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
    if (pct == 0) return AppColors.metricVenda;
    if (pct <= 10) return AppColors.info;
    if (pct <= 15) return AppColors.warning;
    return AppColors.metricPerda;
  }

  Color _lossBg(double pct) {
    if (pct == 0) return AppColors.metricVendaSoft;
    if (pct <= 10) return AppColors.infoSoft;
    if (pct <= 15) return AppColors.warningSoft;
    return AppColors.metricPerdaSoft;
  }

  /// Camada 3: Cor exata de Clima, Temperatura, Feriado SP, Férias e Evento na Igreja
  (Color fg, Color soft) _contextPalette(
    String weatherKey, {
    bool isHoliday = false,
    bool isChurchEvent = false,
  }) {
    if (isChurchEvent) {
      return (AppColors.eventIgreja, AppColors.eventIgrejaSoft);
    }
    if (weatherKey == kWeatherTempestade) {
      return (AppColors.weatherTempestade, AppColors.weatherTempestadeSoft);
    }
    if (weatherKey == kWeatherCalorIntenso) {
      return (AppColors.weatherCalorIntenso, AppColors.weatherCalorIntensoSoft);
    }
    if (weatherKey == kWeatherChuva) {
      return (AppColors.weatherChuva, AppColors.weatherChuvaSoft);
    }
    if (weatherKey == kWeatherFerias) {
      return (AppColors.calendarFerias, AppColors.calendarFeriasSoft);
    }
    if (isHoliday) {
      return (AppColors.calendarFeriado, AppColors.calendarFeriadoSoft);
    }
    return (AppColors.weatherNormal, AppColors.weatherNormalSoft);
  }

  @override
  Widget build(BuildContext context) {
    final snapshotAsync = ref.watch(analyticsSnapshotProvider(_periodDays));
    final dayZeroFmt = DateFormat('dd/MM/yyyy');

    return snapshotAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Erro ao calcular análises: $e')),
      data: (snap) => Column(
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: Row(
                children: [
                  const Icon(Icons.date_range_outlined, size: 18, color: AppColors.diaRed),
                  const SizedBox(width: 8),
                  const Text('Período:', style: AppTextStyles.itemPrimary),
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
                  const SizedBox(width: 10),
                  AppStatusBadge(
                    icon: Icons.flag_outlined,
                    label: 'Assados desde ${dayZeroFmt.format(snap.effectiveStartDate)}',
                    color: AppColors.textSecondary,
                    backgroundColor: AppColors.surfaceSubtle,
                    fontSize: 11,
                  ),
                  const Spacer(),
                  _miniKpi('FORNADA', '${snap.totalFornada} pct', AppColors.metricFornada),
                  const SizedBox(width: 18),
                  _miniKpi('VENDA', '${snap.totalVenda} pct', AppColors.metricVenda),
                  const SizedBox(width: 18),
                  _miniKpi(
                    'PERDA',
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
                Tab(icon: Icon(Icons.show_chart, size: 18), text: 'Tendência, Clima & Igreja'),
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

  /// ABA 1: Tendência Diária + Impacto de Evento na Igreja + Clima (incluindo Calor Intenso)
  Widget _buildTrendAndWeatherTab(AnalyticsSnapshot snap) {
    final trend = snap.dailyTrend;
    final hasTrendData = trend.any((t) => t.fornada > 0 || t.perda > 0);
    final church = snap.churchEventImpact;

    double rawMaxFornada = 10.0;
    double rawMaxLossPct = 0.0;
    for (final t in trend) {
      if (t.fornada > rawMaxFornada) rawMaxFornada = t.fornada.toDouble();
      if (t.lossPercent > rawMaxLossPct) rawMaxLossPct = t.lossPercent;
    }
    final step = rawMaxFornada > 40 ? 20.0 : 10.0;
    final maxFornada = (((rawMaxFornada * 1.18) / step).ceil() * step).clamp(20.0, 9999.0);

    final double lossAxisMax = rawMaxLossPct <= 35.0
        ? 40.0
        : rawMaxLossPct <= 55.0
            ? 60.0
            : 100.0;
    final meta15Y = (15.0 / lossAxisMax) * maxFornada;

    final verticalBands = <VerticalRangeAnnotation>[];
    for (int i = 0; i < trend.length; i++) {
      final pt = trend[i];
      if (pt.weather != kWeatherNormal || pt.isHoliday || pt.isChurchEvent) {
        final (_, softBg) = _contextPalette(
          pt.weather,
          isHoliday: pt.isHoliday,
          isChurchEvent: pt.isChurchEvent,
        );
        verticalBands.add(
          VerticalRangeAnnotation(
            x1: i - 0.42,
            x2: i + 0.42,
            color: softBg.withValues(alpha: 0.72),
          ),
        );
      }
    }

    final weatherPoints = snap.weatherByCategory[_weatherCategory] ?? snap.weatherByCategory['Todas'] ?? [];
    double maxWeatherY = 10.0;
    for (final w in weatherPoints) {
      if (w.avgVenda > maxWeatherY) maxWeatherY = w.avgVenda;
      if (w.avgPerda > maxWeatherY) maxWeatherY = w.avgPerda;
    }
    maxWeatherY = (maxWeatherY * 1.25).ceilToDouble();

    return ListView(
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppSectionHeader(
                  title:
                      'Tendência Diária — Fornada vs. % Perda (${trend.length} dia[s] desde ${DateFormat('dd/MM').format(snap.effectiveStartDate)})',
                  subtitle:
                      'Linhas mostram produção e % de perda (eixo direito). Faixas e pinos destacam Clima, Calor Intenso, Evento na Igreja, Feriado SP e Férias.',
                ),
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceSubtle,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Wrap(
                    spacing: 12,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text('MÉTRICAS', style: AppTextStyles.microHeader),
                          SizedBox(width: 8),
                          AppLegendPill(
                            label: 'Fornada (pct)',
                            color: AppColors.metricFornada,
                            backgroundColor: AppColors.metricFornadaSoft,
                            style: AppLegendStyle.solidLine,
                          ),
                          SizedBox(width: 6),
                          AppLegendPill(
                            label: '% Perda',
                            color: AppColors.metricPerda,
                            backgroundColor: AppColors.metricPerdaSoft,
                            style: AppLegendStyle.dashedLine,
                          ),
                          SizedBox(width: 6),
                          AppLegendPill(
                            label: 'Meta 15%',
                            color: AppColors.metricGoalLine,
                            backgroundColor: AppColors.surface,
                            style: AppLegendStyle.dashedLine,
                          ),
                        ],
                      ),
                      Container(width: 1, height: 18, color: AppColors.border),
                      const Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text('CONTEXTO', style: AppTextStyles.microHeader),
                          AppLegendPill(
                            label: 'Chuva',
                            color: AppColors.weatherChuva,
                            backgroundColor: AppColors.weatherChuvaSoft,
                          ),
                          AppLegendPill(
                            label: 'Tempestade',
                            color: AppColors.weatherTempestade,
                            backgroundColor: AppColors.weatherTempestadeSoft,
                          ),
                          AppLegendPill(
                            label: 'Calor Intenso',
                            color: AppColors.weatherCalorIntenso,
                            backgroundColor: AppColors.weatherCalorIntensoSoft,
                          ),
                          AppLegendPill(
                            label: 'Evento Igreja',
                            color: AppColors.eventIgreja,
                            backgroundColor: AppColors.eventIgrejaSoft,
                          ),
                          AppLegendPill(
                            label: 'Feriado SP',
                            color: AppColors.calendarFeriado,
                            backgroundColor: AppColors.calendarFeriadoSoft,
                          ),
                          AppLegendPill(
                            label: 'Férias',
                            color: AppColors.calendarFerias,
                            backgroundColor: AppColors.calendarFeriasSoft,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                SizedBox(
                  height: 245,
                  child: !hasTrendData
                      ? const Center(
                          child: Text(
                            'Lance Fornadas e Perdas a partir de 07/12/2026 para visualizar a tendência diária.',
                            style: AppTextStyles.bodySecondary,
                          ),
                        )
                      : LineChart(
                          LineChartData(
                            minX: -0.5,
                            maxX: (trend.length - 1) + 0.5,
                            minY: 0,
                            maxY: maxFornada,
                            rangeAnnotations: RangeAnnotations(
                              verticalRangeAnnotations: verticalBands,
                            ),
                            extraLinesData: ExtraLinesData(
                              horizontalLines: [
                                HorizontalLine(
                                  y: meta15Y,
                                  color: AppColors.metricGoalLine.withValues(alpha: 0.75),
                                  strokeWidth: 1.3,
                                  dashArray: [6, 4],
                                  label: HorizontalLineLabel(
                                    show: true,
                                    alignment: Alignment.topRight,
                                    padding: const EdgeInsets.only(right: 4, bottom: 2),
                                    style: const TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.textMuted,
                                    ),
                                    labelResolver: (_) => 'Meta 15%',
                                  ),
                                ),
                              ],
                            ),
                            gridData: FlGridData(
                              show: true,
                              drawVerticalLine: false,
                              horizontalInterval: maxFornada / 4,
                              getDrawingHorizontalLine: (_) =>
                                  const FlLine(color: AppColors.border, strokeWidth: 1),
                            ),
                            borderData: FlBorderData(
                              show: true,
                              border: const Border(
                                bottom: BorderSide(color: AppColors.border),
                                left: BorderSide(color: AppColors.border),
                                right: BorderSide(color: AppColors.border),
                              ),
                            ),
                            lineTouchData: LineTouchData(
                              touchTooltipData: LineTouchTooltipData(
                                getTooltipColor: (_) => AppColors.sidebarBg,
                                getTooltipItems: (spots) {
                                  return spots.map((s) {
                                    final idx = s.x.round();
                                    if (idx < 0 || idx >= trend.length) return null;
                                    final pt = trend[idx];
                                    final dt = DateFormat('dd/MM (EEE)', 'pt_BR').format(pt.date);
                                    if (s.barIndex == 0) {
                                      final tags = <String>[
                                        kWeatherLabels[pt.weather] ?? 'Normal',
                                        if (pt.isChurchEvent) 'Evento na Igreja',
                                        if (pt.isHoliday) pt.holidayName ?? 'Feriado SP',
                                        if (pt.hasPromo) 'Promo/Desc.',
                                        if (pt.eveningDiscount) 'Desc. Noturno',
                                        if (pt.isAnomaly) 'Anomalia',
                                      ];
                                      return LineTooltipItem(
                                        '$dt\nFornada: ${pt.fornada} pct • Venda: ${pt.venda} pct\n${tags.join(" • ")}',
                                        const TextStyle(
                                          color: Colors.white,
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      );
                                    }
                                    return LineTooltipItem(
                                      'Perda: ${pt.perda} pct (${pt.lossPercent.toStringAsFixed(1).replaceAll('.', ',')}%)',
                                      const TextStyle(
                                        color: Color(0xFFFDA4AF),
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    );
                                  }).toList();
                                },
                              ),
                            ),
                            titlesData: FlTitlesData(
                              topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                              leftTitles: AxisTitles(
                                axisNameWidget: const Text(
                                  'Fornada (pct)',
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.metricFornada,
                                  ),
                                ),
                                axisNameSize: 18,
                                sideTitles: SideTitles(
                                  showTitles: true,
                                  reservedSize: 36,
                                  interval: maxFornada / 4,
                                  getTitlesWidget: (v, _) => Text(
                                    v.round().toString(),
                                    style: AppTextStyles.codePill(
                                      color: AppColors.metricFornada,
                                      fontSize: 11,
                                    ),
                                  ),
                                ),
                              ),
                              rightTitles: AxisTitles(
                                axisNameWidget: const Text(
                                  '% Perda',
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.metricPerda,
                                  ),
                                ),
                                axisNameSize: 18,
                                sideTitles: SideTitles(
                                  showTitles: true,
                                  reservedSize: 40,
                                  interval: maxFornada / 4,
                                  getTitlesWidget: (v, _) {
                                    final pct = (v / maxFornada) * lossAxisMax;
                                    return Padding(
                                      padding: const EdgeInsets.only(left: 6),
                                      child: Text(
                                        '${pct.round()}%',
                                        style: AppTextStyles.codePill(
                                          color: AppColors.metricPerda,
                                          fontSize: 11,
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              ),
                              bottomTitles: AxisTitles(
                                sideTitles: SideTitles(
                                  showTitles: true,
                                  reservedSize: 30,
                                  interval: 1,
                                  getTitlesWidget: (v, _) {
                                    if ((v - v.round()).abs() > 0.01) return const SizedBox.shrink();
                                    final idx = v.round();
                                    if (idx < 0 || idx >= trend.length) return const SizedBox.shrink();
                                    final stepLbl = trend.length > 16 ? 3 : (trend.length > 10 ? 2 : 1);
                                    if (idx % stepLbl != 0 && idx != trend.length - 1) {
                                      return const SizedBox.shrink();
                                    }
                                    final pt = trend[idx];
                                    final isContext =
                                        pt.weather != kWeatherNormal || pt.isHoliday || pt.isChurchEvent;
                                    final (ctxColor, _) = _contextPalette(
                                      pt.weather,
                                      isHoliday: pt.isHoliday,
                                      isChurchEvent: pt.isChurchEvent,
                                    );
                                    return Padding(
                                      padding: const EdgeInsets.only(top: 6),
                                      child: Text(
                                        DateFormat('dd/MM').format(pt.date),
                                        style: TextStyle(
                                          fontSize: 10.5,
                                          fontWeight: isContext ? FontWeight.w800 : FontWeight.w500,
                                          color: isContext ? ctxColor : AppColors.textSecondary,
                                          fontFeatures: AppTextStyles.tabular,
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              ),
                            ),
                            lineBarsData: [
                              LineChartBarData(
                                isCurved: true,
                                preventCurveOverShooting: true,
                                color: AppColors.metricFornada,
                                barWidth: 2.6,
                                belowBarData: BarAreaData(
                                  show: true,
                                  color: AppColors.metricFornada.withValues(alpha: 0.06),
                                ),
                                dotData: FlDotData(
                                  show: true,
                                  getDotPainter: (spot, _, _, idx) {
                                    final pt = trend[idx];
                                    final isContext =
                                        pt.weather != kWeatherNormal || pt.isHoliday || pt.isChurchEvent;
                                    final (ctxColor, _) = _contextPalette(
                                      pt.weather,
                                      isHoliday: pt.isHoliday,
                                      isChurchEvent: pt.isChurchEvent,
                                    );
                                    final dotColor = pt.isAnomaly
                                        ? AppColors.danger
                                        : isContext
                                            ? ctxColor
                                            : AppColors.weatherNormal;
                                    return FlDotCirclePainter(
                                      radius: isContext || pt.isAnomaly ? 5.2 : 3.2,
                                      color: dotColor,
                                      strokeColor: Colors.white,
                                      strokeWidth: 1.8,
                                    );
                                  },
                                ),
                                spots: List.generate(
                                  trend.length,
                                  (i) => FlSpot(i.toDouble(), trend[i].fornada.toDouble()),
                                ),
                              ),
                              LineChartBarData(
                                isCurved: true,
                                preventCurveOverShooting: true,
                                color: AppColors.metricPerda,
                                barWidth: 2.2,
                                dashArray: [6, 4],
                                dotData: FlDotData(
                                  show: trend.length <= 14,
                                  getDotPainter: (spot, _, _, idx) => FlDotCirclePainter(
                                    radius: 2.6,
                                    color: AppColors.metricPerda,
                                    strokeColor: Colors.white,
                                    strokeWidth: 1.2,
                                  ),
                                ),
                                spots: List.generate(
                                  trend.length,
                                  (i) => FlSpot(
                                    i.toDouble(),
                                    (trend[i].lossPercent.clamp(0.0, lossAxisMax) / lossAxisMax) * maxFornada,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                ),

                if (trend.any((t) => (t.labNote ?? '').isNotEmpty || t.isAnomaly || t.isChurchEvent)) ...[
                  const Divider(height: 22),
                  const Text('NOTAS & EVENTOS NO DIÁRIO DA PADARIA', style: AppTextStyles.microHeader),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: trend
                        .where((t) => (t.labNote ?? '').isNotEmpty || t.isAnomaly || t.isChurchEvent)
                        .toList()
                        .reversed
                        .take(8)
                        .map((t) {
                      final dt = DateFormat('dd/MM').format(t.date);
                      final detail = [
                        if (t.isChurchEvent) 'Evento na Igreja',
                        if (t.isAnomaly) t.anomalyReason ?? 'Anomalia',
                        if ((t.labNote ?? '').isNotEmpty) t.labNote!,
                      ].join(' — ');
                      final color = t.isAnomaly
                          ? AppColors.danger
                          : t.isChurchEvent
                              ? AppColors.eventIgreja
                              : AppColors.textPrimary;
                      final bg = t.isAnomaly
                          ? AppColors.dangerSoft
                          : t.isChurchEvent
                              ? AppColors.eventIgrejaSoft
                              : AppColors.surfaceSubtle;
                      return AppStatusBadge(
                        label: '$dt: $detail',
                        color: color,
                        backgroundColor: bg,
                      );
                    }).toList(),
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),

        // 1b. Card dedicado: Impacto de Evento na Igreja (isolado das médias regulares)
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: AppColors.eventIgrejaSoft,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.church_outlined, color: AppColors.eventIgreja, size: 22),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Impacto — Evento na Igreja (Anomalia de Pico Local)',
                          style: AppTextStyles.sectionTitle),
                      const SizedBox(height: 2),
                      Text(
                        church.churchDaysCount == 0
                            ? 'Nenhum dia marcado como Evento na Igreja neste período. Marque no Diário para medir o aumento de clientes.'
                            : '${church.churchDaysCount} dia(s) com evento • Média Venda: ${church.churchAvgVenda.toStringAsFixed(1).replaceAll('.', ',')} pct '
                                '(vs. ${church.normalAvgVenda.toStringAsFixed(1).replaceAll('.', ',')} pct em dias regulares) • '
                                'Perda: ${church.churchLossPercent.toStringAsFixed(1).replaceAll('.', ',')}%',
                        style: AppTextStyles.bodySecondary,
                      ),
                    ],
                  ),
                ),
                if (church.liftPercent != null)
                  AppStatusBadge(
                    label:
                        '${church.liftPercent! >= 0 ? "+" : ""}${church.liftPercent!.toStringAsFixed(0)}% demanda',
                    color: AppColors.eventIgreja,
                    backgroundColor: AppColors.eventIgrejaSoft,
                    fontSize: 12,
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),

        // 2. Impacto do Clima & Temperatura (Normal, Chuva, Tempestade, Calor Intenso, Férias)
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppSectionHeader(
                  title: 'Impacto do Clima & Temperatura — Normal × Chuva × Tempestade × Calor Intenso × Férias',
                  subtitle: 'Média diária de Venda (Esmeralda) e Perda (Coral) por contexto registrado no Diário.',
                  trailing: const Wrap(
                    spacing: 6,
                    children: [
                      AppLegendPill(
                        label: 'Venda média',
                        color: AppColors.metricVenda,
                        backgroundColor: AppColors.metricVendaSoft,
                      ),
                      AppLegendPill(
                        label: 'Perda média',
                        color: AppColors.metricPerda,
                        backgroundColor: AppColors.metricPerdaSoft,
                      ),
                    ],
                  ),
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
                        height: 225,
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
                                    style: AppTextStyles.codePill(color: AppColors.textMuted, fontSize: 11),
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
                                    final pt = weatherPoints[idx];
                                    final (ctxColor, _) = _contextPalette(pt.weatherKey);
                                    return Padding(
                                      padding: const EdgeInsets.only(top: 6),
                                      child: Text(
                                        pt.label,
                                        style: TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 11.5,
                                          color: ctxColor,
                                        ),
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
                                barsSpace: 6,
                                barRods: [
                                  BarChartRodData(
                                    toY: pt.avgVenda,
                                    color: AppColors.metricVenda,
                                    width: 18,
                                    borderRadius: const BorderRadius.vertical(top: Radius.circular(5)),
                                  ),
                                  BarChartRodData(
                                    toY: pt.avgPerda,
                                    color: AppColors.metricPerda,
                                    width: 18,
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
                          final (ctxColor, ctxSoft) = _contextPalette(pt.weatherKey);
                          return Container(
                            margin: const EdgeInsets.only(bottom: 7),
                            padding: const EdgeInsets.all(9),
                            decoration: BoxDecoration(
                              color: ctxSoft.withValues(alpha: 0.45),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: ctxColor.withValues(alpha: 0.25)),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 4,
                                  height: 30,
                                  decoration: BoxDecoration(
                                    color: ctxColor,
                                    borderRadius: BorderRadius.circular(2),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        '${pt.label} (${pt.daysCount} dia[s])',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 12.5,
                                          color: ctxColor,
                                        ),
                                      ),
                                      Text(
                                        pt.daysCount > 0
                                            ? 'Média: ${pt.avgVenda.toStringAsFixed(1).replaceAll('.', ',')} venda • ${pt.avgPerda.toStringAsFixed(1).replaceAll('.', ',')} perda'
                                            : 'Sem dias registrados',
                                        style: AppTextStyles.bodySecondary.copyWith(fontSize: 11.5),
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
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppSectionHeader(
                  title: 'Mapa de Calor de Perda — Produto × Dia da Semana (Top 15)',
                  subtitle:
                      'Identifica vazamentos específicos de cada dia da semana por produto (desde ${DateFormat('dd/MM').format(snap.effectiveStartDate)}).',
                  trailing: const Wrap(
                    spacing: 6,
                    children: [
                      AppStatusBadge(label: '0%', color: AppColors.metricVenda, backgroundColor: AppColors.metricVendaSoft, fontSize: 10.5),
                      AppStatusBadge(label: '≤10%', color: AppColors.info, backgroundColor: AppColors.infoSoft, fontSize: 10.5),
                      AppStatusBadge(label: '≤15%', color: AppColors.warning, backgroundColor: AppColors.warningSoft, fontSize: 10.5),
                      AppStatusBadge(label: '>15%', color: AppColors.metricPerda, backgroundColor: AppColors.metricPerdaSoft, fontSize: 10.5),
                    ],
                  ),
                ),
                const Divider(height: 18),
                if (snap.heatmapRows.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 28),
                    child: Center(
                      child: Text(
                        'Lance Fornadas e Perdas para preencher o Mapa de Calor.',
                        style: AppTextStyles.bodySecondary,
                      ),
                    ),
                  )
                else
                  Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Row(
                          children: [
                            const Expanded(flex: 4, child: Text('PRODUTO', style: AppTextStyles.microHeader)),
                            for (final lbl in kWeekdayShortLabels)
                              Expanded(
                                child: Text(
                                  lbl.toUpperCase(),
                                  textAlign: TextAlign.center,
                                  style: AppTextStyles.microHeader,
                                ),
                              ),
                            const SizedBox(
                              width: 58,
                              child: Text('TOTAL', textAlign: TextAlign.right, style: AppTextStyles.microHeader),
                            ),
                          ],
                        ),
                      ),
                      const Divider(height: 1),
                      ...snap.heatmapRows.map((row) {
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 5),
                          child: Row(
                            children: [
                              Expanded(
                                flex: 4,
                                child: Row(
                                  children: [
                                    AppCodeChip(code: row.product.scaleCode, fontSize: 11),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        row.product.name,
                                        style: AppTextStyles.itemPrimary.copyWith(fontSize: 13),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ],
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
                                            color: pct == null ? AppColors.surfaceSubtle : _lossBg(pct),
                                            borderRadius: BorderRadius.circular(5),
                                          ),
                                          child: Text(
                                            pct == null ? '—' : '${pct.toStringAsFixed(0)}%',
                                            style: AppTextStyles.metricNumber(
                                              fontSize: 11,
                                              color: pct == null ? AppColors.textMuted : _lossColor(pct),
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
                                  style: AppTextStyles.metricNumber(
                                    fontSize: 12,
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
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppSectionHeader(
                  title: _showWeeklyAverages
                      ? 'Média Diária por Dia da Semana'
                      : 'Acumulado por Dia da Semana (desde ${DateFormat('dd/MM').format(snap.effectiveStartDate)})',
                  subtitle: 'Esmeralda: Venda (Fornada − Perda)  •  Coral: Perda',
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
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
                ),
                const SizedBox(height: 16),
                SizedBox(
                  height: 210,
                  child: snap.totalFornada == 0
                      ? const Center(
                          child: Text(
                            'Lance Fornadas e Perdas para visualizar o Padrão Semanal.',
                            style: AppTextStyles.bodySecondary,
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
                                    style: AppTextStyles.codePill(color: AppColors.textMuted, fontSize: 11),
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
                                    color: AppColors.metricVenda,
                                    width: 16,
                                    borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
                                  ),
                                  BarChartRodData(
                                    toY: l,
                                    color: AppColors.metricPerda,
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
                color: AppColors.metricPerda,
                bg: AppColors.metricPerdaSoft,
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
        if (brands.isNotEmpty) ...[
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const AppSectionHeader(
                    title: 'Perdas por Marca — Demanda × Execução × Qualidade CD',
                    subtitle: 'Âmbar: Vencida (Demanda)  •  Coral: Execução/Forno  •  Azul: Defeito de Fabricação (CD)',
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
                                style: AppTextStyles.codePill(color: AppColors.textMuted, fontSize: 11),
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
                                  BarChartRodStackItem(dEnd, eEnd, AppColors.metricPerda),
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
                      const Text('Perdas por Causa', style: AppTextStyles.sectionTitle),
                      const Divider(height: 18),
                      if (snap.causeBreakdown.isEmpty)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 40),
                          child: Center(
                            child: Text('Nenhuma perda registrada neste período.', style: AppTextStyles.bodySecondary),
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
                                  style: AppTextStyles.metricNumber(fontSize: 12),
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
                      const Text('Ranking de Produtos por % Perda', style: AppTextStyles.sectionTitle),
                      const Divider(height: 18),
                      if (snap.productDiagnostics.isEmpty)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 40),
                          child: Center(
                            child: Text('Nenhum dado de produção/perda neste período.', style: AppTextStyles.bodySecondary),
                          ),
                        )
                      else
                        ...snap.productDiagnostics.take(15).map((row) {
                          return Column(
                            children: [
                              ListTile(
                                dense: true,
                                contentPadding: EdgeInsets.zero,
                                leading: AppCodeChip(code: row.product.scaleCode, fontSize: 11),
                                title: Text(
                                  '${row.product.name} (${row.product.brand})',
                                  style: AppTextStyles.itemPrimary.copyWith(fontSize: 13.5),
                                  overflow: TextOverflow.ellipsis,
                                ),
                                subtitle: Text(
                                  'Fornada: ${row.fornadaPacks} • Venda: ${row.vendaPacks} • Perda: ${row.perdaPacks}'
                                  '${row.perdaPacks > 0 ? " • Principal: ${row.topCause}" : ""}',
                                  style: AppTextStyles.bodySecondary,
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

  /// ABA 4: Horizonte DV & Divisão 3-Métricas — Pães Industriais (sem Dia Zero global; cada produto inicia no 1º caminhão CD)
  Widget _buildIndustrialHorizonTab(AnalyticsSnapshot snap) {
    final ind = snap.industrialHorizon;
    double maxY = 5.0;
    for (final b in ind.liveBuckets) {
      if (b.unitsCount > maxY) maxY = b.unitsCount.toDouble();
    }
    maxY = (maxY * 1.25).ceilToDouble();

    Color bucketColor(String key) => switch (key) {
          'vencido' => AppColors.danger,
          'd0_2' => AppColors.danger,
          'd3_5' => AppColors.urgentOrange,
          'd6_10' => AppColors.weatherChuva,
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
                  AppSectionHeader(
                    title: 'Horizonte de Validade (DV) — Prateleira Atual',
                    subtitle:
                        'Ativos: ${ind.totalActiveBatches} lote(s) • ${ind.totalActiveUnits} un. (Dia Zero individual por produto = 1º recebimento CD)',
                  ),
                  const SizedBox(height: 20),
                  Expanded(
                    child: ind.totalActiveUnits == 0
                        ? const AppEmptyState(
                            icon: Icons.bakery_dining_outlined,
                            title: 'Nenhum pão industrial ativo na prateleira',
                            subtitle: 'Registre entregas em Pães Industriais → Receber Mercadoria.',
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
                                      style: AppTextStyles.codePill(color: AppColors.textMuted, fontSize: 11),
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
              child: ListView(
                children: [
                  Text(
                    'Desempenho Real dos Lotes (Caminhão CD • ${_periodDays}d)',
                    style: AppTextStyles.sectionTitle,
                  ),
                  const SizedBox(height: 2),
                  const Text(
                    'Somente lotes recebidos do CD entram em % Perda e Venda Normal (estoque Pré-App separado abaixo).',
                    style: AppTextStyles.bodySecondary,
                  ),
                  const Divider(height: 18),
                  if (ind.receivedBatchesPeriod == 0)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 20),
                      child: Text(
                        'Nenhum lote recebido via "Receber Mercadoria (Caminhão)" nos últimos dias.',
                        textAlign: TextAlign.center,
                        style: AppTextStyles.bodySecondary,
                      ),
                    )
                  else ...[
                    Row(
                      children: [
                        Expanded(
                          child: _industrialMiniBox(
                            'PREÇO CHEIO',
                            '${ind.fullPriceSellThroughPercent.toStringAsFixed(0)}%',
                            '${ind.fullPriceSoldUnits}/${ind.totalReceivedUnits} un.',
                            AppColors.metricVenda,
                            AppColors.metricVendaSoft,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _industrialMiniBox(
                            'PERDA REAL',
                            '${ind.trueBatchLossPercent.toStringAsFixed(1).replaceAll('.', ',')}%',
                            '${ind.receivedLossUnits} un.',
                            ind.trueBatchLossPercent <= 10 ? AppColors.warning : AppColors.metricPerda,
                            ind.trueBatchLossPercent <= 10 ? AppColors.warningSoft : AppColors.metricPerdaSoft,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    _statRow('Lotes Recebidos (Caminhão CD)', '${ind.receivedBatchesPeriod}'),
                    _statRow('Total Recebido', '${ind.totalReceivedUnits} un.'),
                    _statRow('Venda a Preço Cheio', '${ind.fullPriceSoldUnits} un.', color: AppColors.metricVenda),
                    if (ind.discountedBatchesPeriod > 0) ...[
                      _statRow(
                        'Resgate no Carrinho Desconto',
                        '${ind.discountedRescuedUnits}/${ind.discountedInitialUnits} un. (${ind.rescueRatePercent.toStringAsFixed(0)}%)',
                        color: AppColors.info,
                      ),
                    ],
                    _statRow('Perda Real dos Lotes CD', '${ind.receivedLossUnits} un.', color: AppColors.metricPerda),
                  ],
                  if (ind.preAppLossUnits > 0) ...[
                    const Divider(height: 18),
                    _statRow(
                      'Perda Pré-App (fora do %)',
                      '${ind.preAppLossUnits} un.',
                      color: AppColors.textMuted,
                    ),
                  ],
                  const Divider(height: 22),
                  const Text('RESUMO POR FAIXA DE DV', style: AppTextStyles.microHeader),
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
                            style: AppTextStyles.metricNumber(fontSize: 12.5),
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

  Widget _industrialMiniBox(String title, String bigVal, String sub, Color fg, Color bg) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: fg.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: AppTextStyles.microHeader.copyWith(color: fg)),
          const SizedBox(height: 3),
          Text(bigVal, style: AppTextStyles.heroKpi(color: fg, compact: true)),
          Text(sub, style: AppTextStyles.bodySecondary.copyWith(fontSize: 11.5)),
        ],
      ),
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
                      const AppSectionHeader(
                        title: 'Mapa dos 3 Freezers por Categoria',
                        subtitle: 'Ardósia: Freezer Padaria  •  Azul: Reserva Branco  •  Esmeralda: Reserva Vidro',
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
                                    style: AppTextStyles.codePill(color: AppColors.textMuted, fontSize: 11),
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
                                      BarChartRodStackItem(0, pEnd, AppColors.metricFornada),
                                      BarChartRodStackItem(pEnd, bEnd, AppColors.info),
                                      BarChartRodStackItem(bEnd, vEnd, AppColors.metricVenda),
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
                      const Text('Transferências & Pós-Aberto', style: AppTextStyles.sectionTitle),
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
                        'PACOTES ABERTOS ATIVOS (${snap.agingOpenBags.length})',
                        style: AppTextStyles.microHeader,
                      ),
                      const SizedBox(height: 8),
                      if (snap.agingOpenBags.isEmpty)
                        const Text('Nenhum pacote aberto no momento.', style: AppTextStyles.bodySecondary)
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
                                    style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                AppStatusBadge(
                                  label: expired ? 'VENCIDO' : 'Vence ${info.daysUntilExpiry}d',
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
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const AppSectionHeader(
                  title: 'Linha do Tempo de Ruptura & Rendimento Dinâmico',
                  subtitle: 'Itens em janela de reposição (14d Consumíveis • 10d Produtos usando Rendimento real).',
                ),
                const Divider(height: 16),
                if (snap.stockoutTimeline.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 20),
                    child: Center(
                      child: Text(
                        'Nenhum produto ou consumível em risco de ruptura no momento.',
                        style: AppTextStyles.bodySecondary,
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
                      AlertSeverity.urgente => AppColors.urgentOrange,
                      AlertSeverity.atencao => AppColors.warning,
                      AlertSeverity.aviso => AppColors.info,
                    };
                    return Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceSubtle,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(item.title, style: AppTextStyles.itemPrimary.copyWith(fontSize: 13.5)),
                              ),
                              Text(
                                item.daysRemainingEst != null
                                    ? '~${item.daysRemainingEst!.toStringAsFixed(1).replaceAll('.', ',')} dias'
                                    : item.severity.stageLabel,
                                style: AppTextStyles.metricNumber(fontSize: 12, color: color),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(item.detail, style: AppTextStyles.bodySecondary),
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
                    'Taxa de Conformidade POP-14 (desde ${brFmt.format(snap.effectiveStartDate)})',
                    style: AppTextStyles.sectionTitle,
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
                            color: AppColors.surfaceSubtle,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Text(stat.label, style: AppTextStyles.itemPrimary),
                                  const Spacer(),
                                  Text(
                                    stat.evaluatedCount > 0
                                        ? '${pct.toStringAsFixed(0)}% concluído no prazo'
                                        : 'Sem registros no período',
                                    style: AppTextStyles.metricNumber(fontSize: 12.5, color: color),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'Concluídas: ${stat.doneCount}  •  Atrasadas: ${stat.delayedCount}  •  Folga: ${stat.dayOffCount}',
                                style: AppTextStyles.bodySecondary,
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
                  const Text('Ocorrências de Atraso (POP-14)', style: AppTextStyles.sectionTitle),
                  const Divider(height: 18),
                  Expanded(
                    child: snap.recentDelayLogs.isEmpty
                        ? const Center(
                            child: Text(
                              'Nenhum atraso de limpeza registrado neste período.',
                              textAlign: TextAlign.center,
                              style: AppTextStyles.bodySecondary,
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
                                  style: AppTextStyles.itemPrimary.copyWith(fontSize: 13),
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
                Expanded(child: Text(title, style: AppTextStyles.itemPrimary)),
                AppStatusBadge(
                  label: '${pct.toStringAsFixed(1).replaceAll('.', ',')}%',
                  color: color,
                  backgroundColor: bg,
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text('$packs pct', style: AppTextStyles.heroKpi(color: color, compact: true)),
            const SizedBox(height: 4),
            Text(subtitle, style: AppTextStyles.bodySecondary),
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
          Expanded(child: Text(label, style: AppTextStyles.bodySecondary)),
          Text(value, style: AppTextStyles.metricNumber(color: color ?? AppColors.textPrimary)),
        ],
      ),
    );
  }

  Widget _miniKpi(String label, String value, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(label, style: AppTextStyles.microHeader.copyWith(fontSize: 10)),
        const SizedBox(height: 2),
        Text(value, style: AppTextStyles.metricNumber(color: color, fontSize: 13.5)),
      ],
    );
  }
}