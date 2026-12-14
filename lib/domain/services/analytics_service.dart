import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/calendar/sp_holidays_calendar.dart';
import '../../data/database/app_database.dart';
import 'alerts_service.dart';
import 'app_settings_service.dart';
import 'cleaning_service.dart';
import 'daily_context_service.dart';
import 'industrial_bread_service.dart';
import 'inventory_service.dart';
import 'production_service.dart';

const List<String> kWeekdayShortLabels = ['Seg', 'Ter', 'Qua', 'Qui', 'Sex', 'Sáb', 'Dom'];

/// 1. Padrão semanal (Seg..Dom)
class WeekdayPatternPoint {
  final int weekday; // 1..7
  final String label;
  final int totalFornada;
  final int totalPerda;
  final int totalVenda;
  final int activeDaysCount;

  const WeekdayPatternPoint({
    required this.weekday,
    required this.label,
    required this.totalFornada,
    required this.totalPerda,
    required this.totalVenda,
    required this.activeDaysCount,
  });

  double get avgVenda => activeDaysCount > 0 ? totalVenda / activeDaysCount : 0.0;
  double get avgPerda => activeDaysCount > 0 ? totalPerda / activeDaysCount : 0.0;
  double get lossPercent => totalFornada > 0 ? (totalPerda / totalFornada) * 100.0 : 0.0;
}

/// 2. Impacto do Clima & Contexto (Normal, Chuva, Tempestade, Calor Intenso, Férias)
class WeatherImpactPoint {
  final String weatherKey;
  final String label;
  final int daysCount;
  final int totalFornada;
  final int totalVenda;
  final int totalPerda;

  const WeatherImpactPoint({
    required this.weatherKey,
    required this.label,
    required this.daysCount,
    required this.totalFornada,
    required this.totalVenda,
    required this.totalPerda,
  });

  double get avgFornada => daysCount > 0 ? totalFornada / daysCount : 0.0;
  double get avgVenda => daysCount > 0 ? totalVenda / daysCount : 0.0;
  double get avgPerda => daysCount > 0 ? totalPerda / daysCount : 0.0;
  double get lossPercent => totalFornada > 0 ? (totalPerda / totalFornada) * 100.0 : 0.0;
}

/// 2b. Impacto isolado de dias com Evento na Igreja vs. Dias Regulares
class ChurchEventImpactStat {
  final int churchDaysCount;
  final double churchAvgVenda;
  final double churchAvgPerda;
  final double churchLossPercent;
  final double normalAvgVenda;

  const ChurchEventImpactStat({
    required this.churchDaysCount,
    required this.churchAvgVenda,
    required this.churchAvgPerda,
    required this.churchLossPercent,
    required this.normalAvgVenda,
  });

  double? get liftPercent =>
      (churchDaysCount > 0 && normalAvgVenda > 0)
          ? ((churchAvgVenda - normalAvgVenda) / normalAvgVenda) * 100.0
          : null;
}

/// 3. Linha do Mapa de Calor (Produto x Dia da Semana)
class HeatmapCellStat {
  final int fornada;
  final int perda;

  const HeatmapCellStat({required this.fornada, required this.perda});

  double? get lossPercent => fornada > 0 ? (perda / fornada) * 100.0 : null;
}

class ProductHeatmapRow {
  final Product product;
  final Map<int, HeatmapCellStat> byWeekday; // 1..7
  final int totalFornada;
  final int totalPerda;

  const ProductHeatmapRow({
    required this.product,
    required this.byWeekday,
    required this.totalFornada,
    required this.totalPerda,
  });

  double get overallLossPercent => totalFornada > 0 ? (totalPerda / totalFornada) * 100.0 : 0.0;
}

/// 4. Tendência Diária com Contexto (Clima, Calor Intenso, Feriado SP, Férias, Evento na Igreja, Promo, Anomalia)
class DailyTrendPoint {
  final String dateIso;
  final DateTime date;
  final int fornada;
  final int perda;
  final int venda;
  final String weather; // normal, chuva, tempestade, calor_intenso, ferias
  final bool isHoliday;
  final String? holidayName;
  final bool isChurchEvent;
  final bool hasPromo;
  final bool eveningDiscount;
  final bool isAnomaly;
  final String? anomalyReason;
  final String? labNote;

  const DailyTrendPoint({
    required this.dateIso,
    required this.date,
    required this.fornada,
    required this.perda,
    required this.venda,
    required this.weather,
    required this.isHoliday,
    this.holidayName,
    this.isChurchEvent = false,
    required this.hasPromo,
    required this.eveningDiscount,
    required this.isAnomaly,
    this.anomalyReason,
    this.labNote,
  });

  double get lossPercent => fornada > 0 ? (perda / fornada) * 100.0 : 0.0;
}

/// 5. Diagnóstico 3 Vias de Perda (Demanda vs Execução vs Qualidade CD)
class ThreeWayWasteSummary {
  final int demandPacks; // Vencida
  final int executionPacks; // Queimada, Mal assada, Danificada, Equipamento quebrado, Outro
  final int cdQualityPacks; // Defeito de fabricação / Qualidade

  const ThreeWayWasteSummary({
    required this.demandPacks,
    required this.executionPacks,
    required this.cdQualityPacks,
  });

  int get total => demandPacks + executionPacks + cdQualityPacks;
  double get demandPct => total > 0 ? (demandPacks / total) * 100.0 : 0.0;
  double get executionPct => total > 0 ? (executionPacks / total) * 100.0 : 0.0;
  double get cdQualityPct => total > 0 ? (cdQualityPacks / total) * 100.0 : 0.0;
}

class BrandWasteSplit {
  final String brand;
  final int demandPacks;
  final int executionPacks;
  final int cdQualityPacks;

  const BrandWasteSplit({
    required this.brand,
    required this.demandPacks,
    required this.executionPacks,
    required this.cdQualityPacks,
  });

  int get total => demandPacks + executionPacks + cdQualityPacks;
}

/// 6. Horizonte de Validade (DV) & Métricas 3-Vias — Pães Industriais (sem Dia Zero global)
class IndustrialDvBucket {
  final String label;
  final String key; // vencido, d0_2, d3_5, d6_10, d10_plus
  final int batchCount;
  final int unitsCount;

  const IndustrialDvBucket({
    required this.label,
    required this.key,
    required this.batchCount,
    required this.unitsCount,
  });
}

class IndustrialHorizonStats {
  final List<IndustrialDvBucket> liveBuckets;
  final int totalActiveBatches;
  final int totalActiveUnits;

  // Métricas de Resgate no Carrinho de Desconto (compatível com Análises)
  final int discountedBatchesPeriod;
  final int discountedInitialUnits;
  final int discountedRescuedUnits;
  final int discountedRetiredUnits;

  // Divisão 3-Métricas v3.0 (somente lotes 'recebimento' — prateleira_inicial fora do denominador de %)
  final int receivedBatchesPeriod;
  final int totalReceivedUnits;
  final int fullPriceSoldUnits;
  final int receivedLossUnits;
  final int preAppLossUnits;

  const IndustrialHorizonStats({
    required this.liveBuckets,
    required this.totalActiveBatches,
    required this.totalActiveUnits,
    required this.discountedBatchesPeriod,
    required this.discountedInitialUnits,
    required this.discountedRescuedUnits,
    required this.discountedRetiredUnits,
    this.receivedBatchesPeriod = 0,
    this.totalReceivedUnits = 0,
    this.fullPriceSoldUnits = 0,
    this.receivedLossUnits = 0,
    this.preAppLossUnits = 0,
  });

  double get rescueRatePercent =>
      discountedInitialUnits > 0 ? (discountedRescuedUnits / discountedInitialUnits) * 100.0 : 0.0;

  double get fullPriceSellThroughPercent =>
      totalReceivedUnits > 0 ? (fullPriceSoldUnits / totalReceivedUnits) * 100.0 : 0.0;

  double get trueBatchLossPercent =>
      totalReceivedUnits > 0 ? (receivedLossUnits / totalReceivedUnits) * 100.0 : 0.0;
}

/// 7. Mapa dos 3 Freezers & Envelhecimento de Pacotes Abertos
class CategoryFreezerBalance {
  final String category;
  final int padariaQty;
  final int brancoQty;
  final int vidroQty;
  final int falseShortageCount;

  const CategoryFreezerBalance({
    required this.category,
    required this.padariaQty,
    required this.brancoQty,
    required this.vidroQty,
    required this.falseShortageCount,
  });

  int get total => padariaQty + brancoQty + vidroQty;
}

class AgingOpenBagInfo {
  final OpenPackage package;
  final Product product;
  final int daysOpen;
  final int daysUntilExpiry;

  const AgingOpenBagInfo({
    required this.package,
    required this.product,
    required this.daysOpen,
    required this.daysUntilExpiry,
  });

  bool get isWarning => daysOpen >= 10 || daysUntilExpiry <= 3;
}

/// Diagnóstico de perda por produto no período
class ProductLossDiagnostic {
  final Product product;
  final int fornadaPacks;
  final int perdaPacks;
  final int vendaPacks;
  final double lossPercent;
  final String topCause;

  const ProductLossDiagnostic({
    required this.product,
    required this.fornadaPacks,
    required this.perdaPacks,
    required this.vendaPacks,
    required this.lossPercent,
    required this.topCause,
  });
}

/// Quebra de perdas por causa
class CauseBreakdownPoint {
  final String cause;
  final int packs;
  final double sharePercent;

  const CauseBreakdownPoint({
    required this.cause,
    required this.packs,
    required this.sharePercent,
  });
}

/// Resumo de conformidade POP-14 por frequência
class CleaningComplianceStat {
  final String frequency;
  final String label;
  final int doneCount;
  final int delayedCount;
  final int dayOffCount;

  const CleaningComplianceStat({
    required this.frequency,
    required this.label,
    required this.doneCount,
    required this.delayedCount,
    required this.dayOffCount,
  });

  int get totalLogged => doneCount + delayedCount + dayOffCount;
  int get evaluatedCount => doneCount + delayedCount;
  double get compliancePercent => evaluatedCount > 0 ? (doneCount / evaluatedCount) * 100.0 : 100.0;
}

/// Snapshot completo de Análises para uma janela de N dias (Assados respeitam Dia Zero 07/12/2026)
class AnalyticsSnapshot {
  final int periodDays;
  final DateTime effectiveStartDate;
  final int totalFornada;
  final int totalPerda;
  final int totalVenda;
  final double overallLossPercent;
  final int qualityDefectsCount;
  final List<WeekdayPatternPoint> weekdayPattern;
  final Map<String, List<WeatherImpactPoint>> weatherByCategory;
  final ChurchEventImpactStat churchEventImpact;
  final List<ProductHeatmapRow> heatmapRows;
  final List<DailyTrendPoint> dailyTrend;
  final ThreeWayWasteSummary threeWayWaste;
  final List<BrandWasteSplit> wasteByBrand;
  final IndustrialHorizonStats industrialHorizon;
  final List<CategoryFreezerBalance> freezerByCategory;
  final List<Product> falseShortageProducts;
  final List<AgingOpenBagInfo> agingOpenBags;
  final List<ProductLossDiagnostic> productDiagnostics;
  final List<CauseBreakdownPoint> causeBreakdown;
  final List<DetectedAlert> stockoutTimeline;
  final List<CleaningComplianceStat> cleaningStats;
  final List<CleaningLog> recentDelayLogs;
  final Map<String, CleaningTask> taskMap;

  const AnalyticsSnapshot({
    required this.periodDays,
    required this.effectiveStartDate,
    required this.totalFornada,
    required this.totalPerda,
    required this.totalVenda,
    required this.overallLossPercent,
    required this.qualityDefectsCount,
    required this.weekdayPattern,
    required this.weatherByCategory,
    required this.churchEventImpact,
    required this.heatmapRows,
    required this.dailyTrend,
    required this.threeWayWaste,
    required this.wasteByBrand,
    required this.industrialHorizon,
    required this.freezerByCategory,
    required this.falseShortageProducts,
    required this.agingOpenBags,
    required this.productDiagnostics,
    required this.causeBreakdown,
    required this.stockoutTimeline,
    required this.cleaningStats,
    required this.recentDelayLogs,
    required this.taskMap,
  });

  double get overallCleaningCompliance {
    final done = cleaningStats.fold<int>(0, (s, e) => s + e.doneCount);
    final eval = cleaningStats.fold<int>(0, (s, e) => s + e.evaluatedCount);
    return eval > 0 ? (done / eval) * 100.0 : 100.0;
  }
}

/// Provider reativo que recalcula todos os gráficos e métricas (v3.0.0)
final analyticsSnapshotProvider = Provider.family<AsyncValue<AnalyticsSnapshot>, int>((ref, periodDays) {
  final productsAsync = ref.watch(productsStreamProvider);
  final fornadasAsync = ref.watch(allFornadaStreamProvider);
  final perdasAsync = ref.watch(allPerdaStreamProvider);
  final alertsAsync = ref.watch(liveAlertsProvider);
  final tasksAsync = ref.watch(cleaningTasksStreamProvider);
  final cleaningLogsAsync = ref.watch(allCleaningLogsStreamProvider);
  final contextsAsync = ref.watch(allDailyContextsStreamProvider);
  final industrialsAsync = ref.watch(industrialBreadsStreamProvider);
  final indPerdasAsync = ref.watch(industrialPerdaStreamProvider);
  final openPackagesAsync = ref.watch(activeOpenPackagesStreamProvider);
  final dayZero = ref.watch(registryDayZeroProvider);

  if (productsAsync.isLoading ||
      fornadasAsync.isLoading ||
      perdasAsync.isLoading ||
      alertsAsync.isLoading ||
      tasksAsync.isLoading ||
      cleaningLogsAsync.isLoading ||
      contextsAsync.isLoading ||
      industrialsAsync.isLoading ||
      indPerdasAsync.isLoading ||
      openPackagesAsync.isLoading) {
    return const AsyncValue.loading();
  }

  final products = productsAsync.valueOrNull ?? [];
  final allFornadas = fornadasAsync.valueOrNull ?? [];
  final allPerdas = perdasAsync.valueOrNull ?? [];
  final liveAlerts = alertsAsync.valueOrNull ?? [];
  final tasks = tasksAsync.valueOrNull ?? [];
  final allCleaningLogs = cleaningLogsAsync.valueOrNull ?? [];
  final allContexts = contextsAsync.valueOrNull ?? [];
  final allIndustrials = industrialsAsync.valueOrNull ?? [];
  final allIndPerdas = indPerdasAsync.valueOrNull ?? [];
  final activeOpenPackages = openPackagesAsync.valueOrNull ?? [];

  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  // Assados e POP-14 respeitam o Dia Zero (07/12/2026); Industriais NÃO usam Dia Zero global
  final cutoff = clampDateToDayZero(today.subtract(Duration(days: periodDays - 1)), dayZero);
  final industrialCutoff = today.subtract(Duration(days: periodDays - 1));

  final prodMap = {for (final p in products) p.id: p};
  final taskMap = {for (final t in tasks) t.id: t};
  final ctxMap = {for (final c in allContexts) c.dateIso: c};

  final periodFornadas = allFornadas.where((f) => !parseIsoDate(f.entryDate).isBefore(cutoff)).toList();
  final periodPerdas = allPerdas.where((p) => !parseIsoDate(p.originDate).isBefore(cutoff)).toList();

  // 1. Padrão Semanal (Seg..Dom)
  final fornadaByDay = <int, int>{for (int d = 1; d <= 7; d++) d: 0};
  final perdaByDay = <int, int>{for (int d = 1; d <= 7; d++) d: 0};
  final distinctDatesByWeekday = <int, Set<String>>{for (int d = 1; d <= 7; d++) d: <String>{}};

  for (final f in periodFornadas) {
    final dt = parseIsoDate(f.entryDate);
    fornadaByDay[dt.weekday] = (fornadaByDay[dt.weekday] ?? 0) + f.retailPacksQty;
    distinctDatesByWeekday[dt.weekday]!.add(f.entryDate);
  }
  for (final p in periodPerdas) {
    final dt = parseIsoDate(p.originDate);
    perdaByDay[dt.weekday] = (perdaByDay[dt.weekday] ?? 0) + p.retailPacksQty;
    distinctDatesByWeekday[dt.weekday]!.add(p.originDate);
  }

  final weekdayPattern = <WeekdayPatternPoint>[];
  for (int d = 1; d <= 7; d++) {
    final baked = fornadaByDay[d] ?? 0;
    final lost = perdaByDay[d] ?? 0;
    final sold = (baked - lost).clamp(0, 999999);
    weekdayPattern.add(
      WeekdayPatternPoint(
        weekday: d,
        label: kWeekdayShortLabels[d - 1],
        totalFornada: baked,
        totalPerda: lost,
        totalVenda: sold,
        activeDaysCount: distinctDatesByWeekday[d]!.length,
      ),
    );
  }

  final totalFornada = periodFornadas.fold<int>(0, (s, e) => s + e.retailPacksQty);
  final totalPerda = periodPerdas.fold<int>(0, (s, e) => s + e.retailPacksQty);
  final totalVenda = (totalFornada - totalPerda).clamp(0, 999999);
  final overallLossPct = totalFornada > 0 ? (totalPerda / totalFornada) * 100.0 : 0.0;

  // 2. Impacto do Clima & Contexto (Normal, Chuva, Tempestade, Calor Intenso, Férias)
  const weatherOrder = [
    kWeatherNormal,
    kWeatherChuva,
    kWeatherTempestade,
    kWeatherCalorIntenso,
    kWeatherFerias,
  ];

  List<WeatherImpactPoint> buildWeatherList(String? categoryFilter) {
    final fByW = <String, int>{for (final k in weatherOrder) k: 0};
    final pByW = <String, int>{for (final k in weatherOrder) k: 0};
    final datesByW = <String, Set<String>>{for (final k in weatherOrder) k: <String>{}};

    for (final f in periodFornadas) {
      if (categoryFilter != null && prodMap[f.productId]?.category != categoryFilter) continue;
      final w = ctxMap[f.entryDate]?.weather ?? kWeatherNormal;
      final key = fByW.containsKey(w) ? w : kWeatherNormal;
      fByW[key] = (fByW[key] ?? 0) + f.retailPacksQty;
      datesByW[key]!.add(f.entryDate);
    }
    for (final p in periodPerdas) {
      if (categoryFilter != null && prodMap[p.productId]?.category != categoryFilter) continue;
      final w = ctxMap[p.originDate]?.weather ?? kWeatherNormal;
      final key = pByW.containsKey(w) ? w : kWeatherNormal;
      pByW[key] = (pByW[key] ?? 0) + p.retailPacksQty;
      datesByW[key]!.add(p.originDate);
    }

    return weatherOrder.map((key) {
      final f = fByW[key] ?? 0;
      final l = pByW[key] ?? 0;
      final v = (f - l).clamp(0, 999999);
      return WeatherImpactPoint(
        weatherKey: key,
        label: kWeatherLabels[key] ?? key,
        daysCount: datesByW[key]!.length,
        totalFornada: f,
        totalVenda: v,
        totalPerda: l,
      );
    }).toList();
  }

  final weatherByCategory = <String, List<WeatherImpactPoint>>{
    'Todas': buildWeatherList(null),
    for (final cat in kProductCategories) cat: buildWeatherList(cat),
  };

  // 2b. Impacto de Evento na Igreja vs. Dias Regulares (sem evento/feriado/anomalia)
  final periodFornByDate = <String, int>{};
  final periodPerdaByDate = <String, int>{};
  for (final f in periodFornadas) {
    periodFornByDate[f.entryDate] = (periodFornByDate[f.entryDate] ?? 0) + f.retailPacksQty;
  }
  for (final p in periodPerdas) {
    periodPerdaByDate[p.originDate] = (periodPerdaByDate[p.originDate] ?? 0) + p.retailPacksQty;
  }
  int churchDays = 0;
  int churchForn = 0;
  int churchPerda = 0;
  int churchVenda = 0;
  int regularDays = 0;
  int regularVenda = 0;
  for (final dateIso in periodFornByDate.keys) {
    final ctx = ctxMap[dateIso];
    final f = periodFornByDate[dateIso] ?? 0;
    final l = periodPerdaByDate[dateIso] ?? 0;
    final v = (f - l).clamp(0, 999999);
    if (ctx?.isChurchEvent == true) {
      churchDays++;
      churchForn += f;
      churchPerda += l;
      churchVenda += v;
    } else if (ctx?.isAnomaly != true && !SpHolidaysCalendar.isSpecialDay(parseIsoDate(dateIso))) {
      regularDays++;
      regularVenda += v;
    }
  }
  final churchEventImpact = ChurchEventImpactStat(
    churchDaysCount: churchDays,
    churchAvgVenda: churchDays > 0 ? churchVenda / churchDays : 0.0,
    churchAvgPerda: churchDays > 0 ? churchPerda / churchDays : 0.0,
    churchLossPercent: churchForn > 0 ? (churchPerda / churchForn) * 100.0 : 0.0,
    normalAvgVenda: regularDays > 0 ? regularVenda / regularDays : 0.0,
  );

  // 3. Tendência Diária (começa no máximo em Dia Zero 07/12/2026)
  final maxTrendDays = periodDays > 30 ? 30 : periodDays;
  final trendStart = clampDateToDayZero(today.subtract(Duration(days: maxTrendDays - 1)), dayZero);
  final actualTrendDays = (today.difference(trendStart).inDays + 1).clamp(1, maxTrendDays);

  final fornByDate = <String, int>{};
  final promoByDate = <String, bool>{};
  final perdaByDate = <String, int>{};

  for (final f in allFornadas) {
    final dt = parseIsoDate(f.entryDate);
    if (dt.isBefore(trendStart) || dt.isAfter(today)) continue;
    fornByDate[f.entryDate] = (fornByDate[f.entryDate] ?? 0) + f.retailPacksQty;
    if (f.promoType != kPromoNormal || f.isPromo) {
      promoByDate[f.entryDate] = true;
    }
  }
  for (final p in allPerdas) {
    final dt = parseIsoDate(p.originDate);
    if (dt.isBefore(trendStart) || dt.isAfter(today)) continue;
    perdaByDate[p.originDate] = (perdaByDate[p.originDate] ?? 0) + p.retailPacksQty;
  }

  final dailyTrend = <DailyTrendPoint>[];
  for (int i = 0; i < actualTrendDays; i++) {
    final d = trendStart.add(Duration(days: i));
    final iso = formatIsoDate(d);
    final f = fornByDate[iso] ?? 0;
    final l = perdaByDate[iso] ?? 0;
    final v = (f - l).clamp(0, 999999);
    final ctx = ctxMap[iso];
    final holiday = SpHolidaysCalendar.getSpecialDay(d);
    dailyTrend.add(
      DailyTrendPoint(
        dateIso: iso,
        date: d,
        fornada: f,
        perda: l,
        venda: v,
        weather: ctx?.weather ?? kWeatherNormal,
        isHoliday: holiday != null,
        holidayName: holiday?.name,
        isChurchEvent: ctx?.isChurchEvent ?? false,
        hasPromo: promoByDate[iso] ?? false,
        eveningDiscount: ctx?.eveningSupervisorDiscount ?? false,
        isAnomaly: ctx?.isAnomaly ?? false,
        anomalyReason: ctx?.anomalyReason,
        labNote: ctx?.labNote,
      ),
    );
  }

  // 4. Mapa de Calor (Produto x Dia da Semana) + Diagnóstico 3 Vias + Diagnóstico por Produto
  final fornadaByProd = <String, int>{};
  final perdaByProd = <String, int>{};
  final fornByProdDay = <String, Map<int, int>>{};
  final perdaByProdDay = <String, Map<int, int>>{};
  final causesByProd = <String, Map<String, int>>{};
  final causeTotals = <String, int>{};

  int demandWaste = 0;
  int executionWaste = 0;
  int cdQualityWaste = 0;

  final brandDemand = <String, int>{};
  final brandExec = <String, int>{};
  final brandCd = <String, int>{};

  for (final f in periodFornadas) {
    final wd = parseIsoDate(f.entryDate).weekday;
    fornadaByProd[f.productId] = (fornadaByProd[f.productId] ?? 0) + f.retailPacksQty;
    fornByProdDay.putIfAbsent(f.productId, () => {});
    fornByProdDay[f.productId]![wd] = (fornByProdDay[f.productId]![wd] ?? 0) + f.retailPacksQty;
  }

  for (final p in periodPerdas) {
    final wd = parseIsoDate(p.originDate).weekday;
    perdaByProd[p.productId] = (perdaByProd[p.productId] ?? 0) + p.retailPacksQty;
    perdaByProdDay.putIfAbsent(p.productId, () => {});
    perdaByProdDay[p.productId]![wd] = (perdaByProdDay[p.productId]![wd] ?? 0) + p.retailPacksQty;

    causeTotals[p.cause] = (causeTotals[p.cause] ?? 0) + p.retailPacksQty;
    causesByProd.putIfAbsent(p.productId, () => {});
    causesByProd[p.productId]![p.cause] = (causesByProd[p.productId]![p.cause] ?? 0) + p.retailPacksQty;

    final brand = (prodMap[p.productId]?.brand ?? 'OUTRA').trim().toUpperCase();
    if (p.cause == kCauseVencida) {
      demandWaste += p.retailPacksQty;
      brandDemand[brand] = (brandDemand[brand] ?? 0) + p.retailPacksQty;
    } else if (p.cause == kCauseDefeito) {
      cdQualityWaste += p.retailPacksQty;
      brandCd[brand] = (brandCd[brand] ?? 0) + p.retailPacksQty;
    } else {
      executionWaste += p.retailPacksQty;
      brandExec[brand] = (brandExec[brand] ?? 0) + p.retailPacksQty;
    }
  }

  final productIds = {...fornadaByProd.keys, ...perdaByProd.keys};
  final productDiagnostics = <ProductLossDiagnostic>[];
  final heatmapRows = <ProductHeatmapRow>[];

  for (final pid in productIds) {
    final prod = prodMap[pid];
    if (prod == null) continue;
    final baked = fornadaByProd[pid] ?? 0;
    final lost = perdaByProd[pid] ?? 0;
    final sold = (baked - lost).clamp(0, 999999);
    final pct = baked > 0 ? (lost / baked) * 100.0 : (lost > 0 ? 100.0 : 0.0);

    String topCause = '-';
    final prodCauses = causesByProd[pid];
    if (prodCauses != null && prodCauses.isNotEmpty) {
      final sortedCauses = prodCauses.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
      topCause = sortedCauses.first.key;
    }

    productDiagnostics.add(
      ProductLossDiagnostic(
        product: prod,
        fornadaPacks: baked,
        perdaPacks: lost,
        vendaPacks: sold,
        lossPercent: pct,
        topCause: topCause,
      ),
    );

    final cells = <int, HeatmapCellStat>{};
    for (int d = 1; d <= 7; d++) {
      cells[d] = HeatmapCellStat(
        fornada: fornByProdDay[pid]?[d] ?? 0,
        perda: perdaByProdDay[pid]?[d] ?? 0,
      );
    }
    heatmapRows.add(
      ProductHeatmapRow(
        product: prod,
        byWeekday: cells,
        totalFornada: baked,
        totalPerda: lost,
      ),
    );
  }

  productDiagnostics.sort((a, b) {
    final pctCmp = b.lossPercent.compareTo(a.lossPercent);
    if (pctCmp != 0) return pctCmp;
    return b.perdaPacks.compareTo(a.perdaPacks);
  });

  heatmapRows.sort((a, b) {
    final perdaCmp = b.totalPerda.compareTo(a.totalPerda);
    if (perdaCmp != 0) return perdaCmp;
    return b.totalFornada.compareTo(a.totalFornada);
  });

  final causeBreakdown = causeTotals.entries.map((e) {
    final share = totalPerda > 0 ? (e.value / totalPerda) * 100.0 : 0.0;
    return CauseBreakdownPoint(cause: e.key, packs: e.value, sharePercent: share);
  }).toList()
    ..sort((a, b) => b.packs.compareTo(a.packs));

  final allBrands = {...brandDemand.keys, ...brandExec.keys, ...brandCd.keys};
  final wasteByBrand = allBrands
      .map(
        (b) => BrandWasteSplit(
          brand: b,
          demandPacks: brandDemand[b] ?? 0,
          executionPacks: brandExec[b] ?? 0,
          cdQualityPacks: brandCd[b] ?? 0,
        ),
      )
      .toList()
    ..sort((a, b) => b.total.compareTo(a.total));

  // 5. Horizonte DV & Divisão 3-Métricas — Pães Industriais (SEM Dia Zero global!)
  final lossByBatch = <String, int>{};
  int preAppLossUnits = 0;
  final batchOriginById = {for (final b in allIndustrials) b.id: b.batchOrigin};
  for (final ip in allIndPerdas) {
    final bid = ip.breadBatchId;
    if (bid != null && bid.isNotEmpty) {
      lossByBatch[bid] = (lossByBatch[bid] ?? 0) + ip.quantity;
    }
    final inPeriod = !parseIsoDate(ip.loggedDate).isBefore(industrialCutoff);
    if (inPeriod && (bid == null || batchOriginById[bid] != kIndustrialOriginRecebimento)) {
      preAppLossUnits += ip.quantity;
    }
  }

  final liveIndustrials = allIndustrials.where((b) => !isIndustrialBatchClosed(b.status) && b.quantity > 0).toList();
  int bVenc = 0, uVenc = 0;
  int b01 = 0, u01 = 0;
  int b23 = 0, u23 = 0;
  int b410 = 0, u410 = 0;
  int b10p = 0, u10p = 0;

  for (final b in liveIndustrials) {
    final days = parseIsoDate(b.expiryDate).difference(today).inDays;
    if (days < 0) {
      bVenc++;
      uVenc += b.quantity;
    } else if (days <= 1) {
      b01++;
      u01 += b.quantity;
    } else if (days <= 3) {
      b23++;
      u23 += b.quantity;
    } else if (days <= 10) {
      b410++;
      u410 += b.quantity;
    } else {
      b10p++;
      u10p += b.quantity;
    }
  }

  // Métricas de % Perda, Venda Normal e Resgate somente em lotes 'recebimento' (Caminhão CD)
  int recBatches = 0;
  int totalRecUnits = 0;
  int fullPriceSold = 0;
  int recLossUnits = 0;

  int discBatches = 0;
  int discInitUnits = 0;
  int discRescuedUnits = 0;
  int discRetiredUnits = 0;

  for (final b in allIndustrials) {
    if (b.batchOrigin != kIndustrialOriginRecebimento) continue;
    final refDateIso = (b.receivedDate != null && b.receivedDate!.trim().isNotEmpty)
        ? b.receivedDate!.trim()
        : b.expiryDate;
    if (parseIsoDate(refDateIso).isBefore(industrialCutoff)) continue;

    final metrics = computeBatchMetrics(b, linkedLossQty: lossByBatch[b.id] ?? 0, now: now);
    recBatches++;
    totalRecUnits += metrics.receivedQty ?? 0;
    fullPriceSold += metrics.fullPriceSoldQty ?? 0;
    recLossUnits += metrics.lossQty;

    if (metrics.discountEntryQty != null && metrics.discountEntryQty! > 0) {
      discBatches++;
      discInitUnits += metrics.discountEntryQty!;
      discRescuedUnits += metrics.discountRescuedQty ?? 0;
      discRetiredUnits += metrics.lossQty.clamp(0, metrics.discountEntryQty!);
    }
  }

  final industrialHorizon = IndustrialHorizonStats(
    liveBuckets: [
      IndustrialDvBucket(label: 'Vencidos', key: 'vencido', batchCount: bVenc, unitsCount: uVenc),
      IndustrialDvBucket(label: '≤1d Crítico', key: 'd0_2', batchCount: b01, unitsCount: u01),
      IndustrialDvBucket(label: '2–3d Urgente', key: 'd3_5', batchCount: b23, unitsCount: u23),
      IndustrialDvBucket(label: '4–10d Avisos', key: 'd6_10', batchCount: b410, unitsCount: u410),
      IndustrialDvBucket(label: '10+ dias', key: 'd10_plus', batchCount: b10p, unitsCount: u10p),
    ],
    totalActiveBatches: liveIndustrials.length,
    totalActiveUnits: liveIndustrials.fold<int>(0, (s, b) => s + b.quantity),
    discountedBatchesPeriod: discBatches,
    discountedInitialUnits: discInitUnits,
    discountedRescuedUnits: discRescuedUnits,
    discountedRetiredUnits: discRetiredUnits,
    receivedBatchesPeriod: recBatches,
    totalReceivedUnits: totalRecUnits,
    fullPriceSoldUnits: fullPriceSold,
    receivedLossUnits: recLossUnits,
    preAppLossUnits: preAppLossUnits,
  );

  // 6. Mapa dos 3 Freezers & Pacotes Abertos
  final activeProds = products.where((p) => p.isActive).toList();
  final freezerByCategory = <CategoryFreezerBalance>[];
  final falseShortages = <Product>[];

  for (final cat in kProductCategories) {
    final catProds = activeProds.where((p) => p.category == cat).toList();
    int pad = 0, bra = 0, vid = 0, fs = 0;
    for (final pr in catProds) {
      pad += pr.qtyPadariaFechados;
      bra += pr.qtyReservaBranco;
      vid += pr.qtyReservaVidro;
      if (pr.qtyPadariaFechados == 0 && (pr.qtyReservaBranco + pr.qtyReservaVidro) > 0) {
        fs++;
        falseShortages.add(pr);
      }
    }
    freezerByCategory.add(
      CategoryFreezerBalance(
        category: cat,
        padariaQty: pad,
        brancoQty: bra,
        vidroQty: vid,
        falseShortageCount: fs,
      ),
    );
  }

  final agingOpenBags = <AgingOpenBagInfo>[];
  for (final pkg in activeOpenPackages) {
    final pr = prodMap[pkg.productId];
    if (pr == null) continue;
    final daysOpen = now.difference(pkg.openedAt).inDays;
    final daysUntilExp = pkg.expiresAt.difference(now).inDays;
    agingOpenBags.add(
      AgingOpenBagInfo(
        package: pkg,
        product: pr,
        daysOpen: daysOpen,
        daysUntilExpiry: daysUntilExp,
      ),
    );
  }
  agingOpenBags.sort((a, b) => a.daysUntilExpiry.compareTo(b.daysUntilExpiry));

  // 7. Linha do Tempo de Ruptura (Produtos & Consumíveis em alerta)
  final stockoutTimeline = liveAlerts
      .where((a) => a.itemType == 'product' || a.itemType == 'consumable')
      .toList()
    ..sort((a, b) => (a.daysRemainingEst ?? 99.0).compareTo(b.daysRemainingEst ?? 99.0));

  // 8. Conformidade de Limpeza (POP-14 a partir do Dia Zero)
  final periodCleanLogs =
      allCleaningLogs.where((l) => !parseIsoDate(l.scheduledDate).isBefore(cutoff)).toList();

  final cleaningStats = <CleaningComplianceStat>[];
  for (final freq in ['diaria', 'semanal', 'quinzenal', 'mensal']) {
    final freqLogs = periodCleanLogs.where((l) => taskMap[l.taskId]?.frequency == freq).toList();
    cleaningStats.add(
      CleaningComplianceStat(
        frequency: freq,
        label: kCleaningFrequencyLabels[freq] ?? freq,
        doneCount: freqLogs.where((l) => l.status == kCleaningStatusDone).length,
        delayedCount: freqLogs.where((l) => l.status == kCleaningStatusDelayed).length,
        dayOffCount: freqLogs.where((l) => l.status == kCleaningStatusDayOff).length,
      ),
    );
  }

  final recentDelayLogs = periodCleanLogs
      .where((l) => l.status == kCleaningStatusDelayed)
      .take(15)
      .toList();

  return AsyncValue.data(
    AnalyticsSnapshot(
      periodDays: periodDays,
      effectiveStartDate: cutoff,
      totalFornada: totalFornada,
      totalPerda: totalPerda,
      totalVenda: totalVenda,
      overallLossPercent: overallLossPct,
      qualityDefectsCount: cdQualityWaste,
      weekdayPattern: weekdayPattern,
      weatherByCategory: weatherByCategory,
      churchEventImpact: churchEventImpact,
      heatmapRows: heatmapRows.take(15).toList(),
      dailyTrend: dailyTrend,
      threeWayWaste: ThreeWayWasteSummary(
        demandPacks: demandWaste,
        executionPacks: executionWaste,
        cdQualityPacks: cdQualityWaste,
      ),
      wasteByBrand: wasteByBrand,
      industrialHorizon: industrialHorizon,
      freezerByCategory: freezerByCategory,
      falseShortageProducts: falseShortages,
      agingOpenBags: agingOpenBags,
      productDiagnostics: productDiagnostics,
      causeBreakdown: causeBreakdown,
      stockoutTimeline: stockoutTimeline,
      cleaningStats: cleaningStats,
      recentDelayLogs: recentDelayLogs,
      taskMap: taskMap,
    ),
  );
});