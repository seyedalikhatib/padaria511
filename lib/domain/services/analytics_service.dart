import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/database/app_database.dart';
import 'alerts_service.dart';
import 'cleaning_service.dart';
import 'inventory_service.dart';
import 'production_service.dart';

const List<String> kWeekdayShortLabels = ['Seg', 'Ter', 'Qua', 'Qui', 'Sex', 'Sáb', 'Dom'];

/// Padrão acumulado e médio por dia da semana (1=Seg .. 7=Dom)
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

/// Snapshot completo de Análises para uma janela de N dias
class AnalyticsSnapshot {
  final int periodDays;
  final int totalFornada;
  final int totalPerda;
  final int totalVenda;
  final double overallLossPercent;
  final int qualityDefectsCount;
  final List<WeekdayPatternPoint> weekdayPattern;
  final List<ProductLossDiagnostic> productDiagnostics;
  final List<CauseBreakdownPoint> causeBreakdown;
  final List<DetectedAlert> stockoutTimeline;
  final List<CleaningComplianceStat> cleaningStats;
  final List<CleaningLog> recentDelayLogs;
  final Map<String, CleaningTask> taskMap;

  const AnalyticsSnapshot({
    required this.periodDays,
    required this.totalFornada,
    required this.totalPerda,
    required this.totalVenda,
    required this.overallLossPercent,
    required this.qualityDefectsCount,
    required this.weekdayPattern,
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

/// Provider reativo que recalcula todos os gráficos e métricas para a janela de dias escolhida
final analyticsSnapshotProvider = Provider.family<AsyncValue<AnalyticsSnapshot>, int>((ref, periodDays) {
  final productsAsync = ref.watch(productsStreamProvider);
  final fornadasAsync = ref.watch(allFornadaStreamProvider);
  final perdasAsync = ref.watch(allPerdaStreamProvider);
  final alertsAsync = ref.watch(liveAlertsProvider);
  final tasksAsync = ref.watch(cleaningTasksStreamProvider);
  final cleaningLogsAsync = ref.watch(allCleaningLogsStreamProvider);

  if (productsAsync.isLoading ||
      fornadasAsync.isLoading ||
      perdasAsync.isLoading ||
      alertsAsync.isLoading ||
      tasksAsync.isLoading ||
      cleaningLogsAsync.isLoading) {
    return const AsyncValue.loading();
  }

  final products = productsAsync.valueOrNull ?? [];
  final allFornadas = fornadasAsync.valueOrNull ?? [];
  final allPerdas = perdasAsync.valueOrNull ?? [];
  final liveAlerts = alertsAsync.valueOrNull ?? [];
  final tasks = tasksAsync.valueOrNull ?? [];
  final allCleaningLogs = cleaningLogsAsync.valueOrNull ?? [];

  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final cutoff = today.subtract(Duration(days: periodDays - 1));

  final prodMap = {for (final p in products) p.id: p};
  final taskMap = {for (final t in tasks) t.id: t};

  // Filtra Fornada e Perda pela data de origem dentro da janela escolhida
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

  // 2. Diagnóstico por Produto & Quebra por Causa
  final fornadaByProd = <String, int>{};
  final perdaByProd = <String, int>{};
  final causesByProd = <String, Map<String, int>>{};
  final causeTotals = <String, int>{};
  int qualityDefects = 0;

  for (final f in periodFornadas) {
    fornadaByProd[f.productId] = (fornadaByProd[f.productId] ?? 0) + f.retailPacksQty;
  }
  for (final p in periodPerdas) {
    perdaByProd[p.productId] = (perdaByProd[p.productId] ?? 0) + p.retailPacksQty;
    causeTotals[p.cause] = (causeTotals[p.cause] ?? 0) + p.retailPacksQty;
    causesByProd.putIfAbsent(p.productId, () => {});
    causesByProd[p.productId]![p.cause] = (causesByProd[p.productId]![p.cause] ?? 0) + p.retailPacksQty;
    if (p.cause == kCauseDefeito) {
      qualityDefects += p.retailPacksQty;
    }
  }

  final productIds = {...fornadaByProd.keys, ...perdaByProd.keys};
  final productDiagnostics = <ProductLossDiagnostic>[];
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
  }

  productDiagnostics.sort((a, b) {
    final pctCmp = b.lossPercent.compareTo(a.lossPercent);
    if (pctCmp != 0) return pctCmp;
    return b.perdaPacks.compareTo(a.perdaPacks);
  });

  final causeBreakdown = causeTotals.entries.map((e) {
    final share = totalPerda > 0 ? (e.value / totalPerda) * 100.0 : 0.0;
    return CauseBreakdownPoint(cause: e.key, packs: e.value, sharePercent: share);
  }).toList()
    ..sort((a, b) => b.packs.compareTo(a.packs));

  // 3. Linha do Tempo de Ruptura (Produtos & Consumíveis em alerta)
  final stockoutTimeline = liveAlerts
      .where((a) => a.itemType == 'product' || a.itemType == 'consumable')
      .toList()
    ..sort((a, b) => (a.daysRemainingEst ?? 99.0).compareTo(b.daysRemainingEst ?? 99.0));

  // 4. Conformidade de Limpeza (POP-14) no período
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
      totalFornada: totalFornada,
      totalPerda: totalPerda,
      totalVenda: totalVenda,
      overallLossPercent: overallLossPct,
      qualityDefectsCount: qualityDefects,
      weekdayPattern: weekdayPattern,
      productDiagnostics: productDiagnostics,
      causeBreakdown: causeBreakdown,
      stockoutTimeline: stockoutTimeline,
      cleaningStats: cleaningStats,
      recentDelayLogs: recentDelayLogs,
      taskMap: taskMap,
    ),
  );
});