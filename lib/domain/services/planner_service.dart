import 'dart:io';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../../core/calendar/sp_holidays_calendar.dart';
import '../../data/database/app_database.dart';
import 'inventory_service.dart';
import 'production_service.dart';

const List<String> kWeekdayFullNames = [
  'Segunda-feira',
  'Terça-feira',
  'Quarta-feira',
  'Quinta-feira',
  'Sexta-feira',
  'Sábado',
  'Domingo',
];

/// Perfil técnico de assamento/preparo (com fallback automático por categoria/nome)
class BakingProfile {
  final String groupCode; // 1, 2, 2b, 3, 4, 5, 6, thaw_only
  final String groupLabel;
  final bool usesOven;
  final int tempC;
  final int steamCount;
  final int thawMinutes;
  final int bakeMinutes;
  final int coolingMinutes;
  final int packMinutes;

  const BakingProfile({
    required this.groupCode,
    required this.groupLabel,
    required this.usesOven,
    required this.tempC,
    required this.steamCount,
    required this.thawMinutes,
    required this.bakeMinutes,
    required this.coolingMinutes,
    required this.packMinutes,
  });

  int get totalCycleMinutes => thawMinutes + bakeMinutes + coolingMinutes + packMinutes;
}

/// Sugestão calculada de produção para um produto em uma data específica
class BakingSuggestionItem {
  final Product product;
  final BakingProfile profile;
  final int sampleWeeks;
  final double avgFornada;
  final double avgVenda;
  final double avgLossPct;
  final int suggestedPacks;
  final int suggestedBandejas; // apenas para Pães Franceses
  final String adjustmentNote;
  final int totalFreezerSealed;
  final int activeOpenCount;
  final double packagingAvailable;
  final String packagingLabel;

  const BakingSuggestionItem({
    required this.product,
    required this.profile,
    required this.sampleWeeks,
    required this.avgFornada,
    required this.avgVenda,
    required this.avgLossPct,
    required this.suggestedPacks,
    required this.suggestedBandejas,
    required this.adjustmentNote,
    required this.totalFreezerSealed,
    required this.activeOpenCount,
    required this.packagingAvailable,
    required this.packagingLabel,
  });

  bool get hasFreezerStock => totalFreezerSealed > 0 || activeOpenCount > 0;
  double packagingNeededFor(int packs) => packs * product.packagingFraction;
  bool hasPackagingFor(int packs) => packagingAvailable >= packagingNeededFor(packs);
}

/// Resultado completo do Planejador para uma data alvo (com status da 1ª semana e feriado SP)
class PlannerDayResult {
  final DateTime targetDate;
  final CalendarSpecialDay? specialDay;
  final bool isFirstWeekComplete;
  final int daysElapsedSinceStart; // 0..7+
  final int maxWeeksForTargetDay;
  final List<BakingSuggestionItem> suggestions;

  const PlannerDayResult({
    required this.targetDate,
    this.specialDay,
    required this.isFirstWeekComplete,
    required this.daysElapsedSinceStart,
    required this.maxWeeksForTargetDay,
    required this.suggestions,
  });
}

/// Item agendado dentro de um bloco do forno
class PlannedProductLoad {
  final Product product;
  final BakingProfile profile;
  final int packs;
  final int bandejas;

  const PlannedProductLoad({
    required this.product,
    required this.profile,
    required this.packs,
    required this.bandejas,
  });
}

/// Bloco sequencial no Cronograma do Turno (180°C -> 145°C -> 130°C)
class ShiftOvenBatch {
  final int orderNumber;
  final String groupLabel;
  final int tempC;
  final int steamCount;
  final int thawMinutes;
  final int bakeMinutes;
  final int coolingMinutes;
  final int packMinutes;
  final int startOffsetMin; // minutos a partir do início do turno
  final int bandejasUsed;
  final List<PlannedProductLoad> items;

  const ShiftOvenBatch({
    required this.orderNumber,
    required this.groupLabel,
    required this.tempC,
    required this.steamCount,
    required this.thawMinutes,
    required this.bakeMinutes,
    required this.coolingMinutes,
    required this.packMinutes,
    required this.startOffsetMin,
    required this.bandejasUsed,
    required this.items,
  });

  int get bakeEndOffsetMin => startOffsetMin + bakeMinutes;
  int get readyOffsetMin => bakeEndOffsetMin + coolingMinutes + packMinutes;
  int? get thawStartOffsetMin => thawMinutes > 0 ? (startOffsetMin - thawMinutes) : null;
  int get totalPacks => items.fold<int>(0, (s, e) => s + e.packs);
}

/// Resultado completo do Cronograma do Turno
class ShiftSchedulePlan {
  final List<ShiftOvenBatch> ovenBatches;
  final List<PlannedProductLoad> thawOnlyItems; // Donuts e Bolos (sem forno)
  final bool needsClimatizadora;
  final int totalOvenMinutes;

  const ShiftSchedulePlan({
    required this.ovenBatches,
    required this.thawOnlyItems,
    required this.needsClimatizadora,
    required this.totalOvenMinutes,
  });
}

final plannerServiceProvider = Provider<PlannerService>((ref) => PlannerService());

/// Provider reativo de sugestões de Fornada para uma data específica (YYYY-MM-DD):
/// - Só libera sugestões automáticas após 1 semana completa (7 dias) de dados
/// - Usa apenas dias passados completos do mesmo dia da semana (isolando feriados/eventos SP)
/// - Aprendizado semanal progressivo com peso maior para semanas mais recentes
final bakingSuggestionsProvider =
    Provider.family<AsyncValue<PlannerDayResult>, String>((ref, targetDateIso) {
  final productsAsync = ref.watch(productsStreamProvider);
  final fornadasAsync = ref.watch(allFornadaStreamProvider);
  final perdasAsync = ref.watch(allPerdaStreamProvider);
  final consumablesAsync = ref.watch(consumablesStreamProvider);
  final openPkgsAsync = ref.watch(activeOpenPackagesStreamProvider);
  final service = ref.read(plannerServiceProvider);

  if (productsAsync.isLoading ||
      fornadasAsync.isLoading ||
      perdasAsync.isLoading ||
      consumablesAsync.isLoading ||
      openPkgsAsync.isLoading) {
    return const AsyncValue.loading();
  }

  final targetDate = parseIsoDate(targetDateIso);
  final targetWeekday = targetDate.weekday;
  final targetSpecialDay = SpHolidaysCalendar.getSpecialDay(targetDate);
  final isTargetHoliday = targetSpecialDay != null;

  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final todayIso = formatIsoDate(today);

  final products = (productsAsync.valueOrNull ?? []).where((p) => p.isActive).toList();
  final fornadas = fornadasAsync.valueOrNull ?? [];
  final perdas = perdasAsync.valueOrNull ?? [];
  final consumables = consumablesAsync.valueOrNull ?? [];
  final openPkgs = openPkgsAsync.valueOrNull ?? [];

  // Verifica se a 1ª semana completa (7 dias) já foi concluída
  DateTime? earliestCompletedDate;
  for (final f in fornadas) {
    if (f.entryDate.compareTo(todayIso) >= 0) continue; // ignora hoje (dia ainda em andamento)
    final dt = parseIsoDate(f.entryDate);
    if (earliestCompletedDate == null || dt.isBefore(earliestCompletedDate)) {
      earliestCompletedDate = dt;
    }
  }

  final daysElapsed = earliestCompletedDate == null ? 0 : today.difference(earliestCompletedDate).inDays;
  final isFirstWeekComplete = daysElapsed >= 7;

  // Mapa de embalagens disponíveis por tipo
  final packStock = <String, double>{};
  for (final c in consumables) {
    final lower = c.name.toLowerCase();
    if (lower.contains('pão francês')) packStock['pao_frances'] = c.sealedQty;
    if (lower.contains('salgados') || lower.contains('kraft')) packStock['salgados'] = c.sealedQty;
    if (lower.contains('celofane')) packStock['celofane'] = c.sealedQty;
    if (lower.contains('donuts')) packStock['donuts'] = c.sealedQty;
    if (lower.contains('embalagem bolo')) packStock['bolo'] = c.sealedQty;
  }

  final openCountByProd = <String, int>{};
  for (final pkg in openPkgs) {
    openCountByProd[pkg.productId] = (openCountByProd[pkg.productId] ?? 0) + 1;
  }

  // Agrupa histórico de dias passados completos (últimos 120 dias)
  final cutoff = today.subtract(const Duration(days: 120));
  final fornadaByProdDate = <String, Map<String, int>>{};
  final bandejasByProdDate = <String, Map<String, int>>{};
  final perdaByProdDate = <String, Map<String, int>>{};

  for (final f in fornadas) {
    if (f.entryDate.compareTo(todayIso) >= 0) continue; // somente dias completos
    final dt = parseIsoDate(f.entryDate);
    if (dt.isBefore(cutoff)) continue;
    fornadaByProdDate.putIfAbsent(f.productId, () => {});
    fornadaByProdDate[f.productId]![f.entryDate] =
        (fornadaByProdDate[f.productId]![f.entryDate] ?? 0) + f.retailPacksQty;

    bandejasByProdDate.putIfAbsent(f.productId, () => {});
    bandejasByProdDate[f.productId]![f.entryDate] =
        (bandejasByProdDate[f.productId]![f.entryDate] ?? 0) + f.bandejasQty;
  }

  for (final p in perdas) {
    if (p.originDate.compareTo(todayIso) >= 0) continue;
    final dt = parseIsoDate(p.originDate);
    if (dt.isBefore(cutoff)) continue;
    perdaByProdDate.putIfAbsent(p.productId, () => {});
    perdaByProdDate[p.productId]![p.originDate] =
        (perdaByProdDate[p.productId]![p.originDate] ?? 0) + p.retailPacksQty;
  }

  final results = <BakingSuggestionItem>[];
  int maxWeeksForTarget = 0;

  for (final prod in products) {
    final profile = service.resolveProfile(prod);
    final prodDates = fornadaByProdDate[prod.id] ?? {};

    int sampleWeeks = 0;
    double avgFornada = 0;
    double avgVenda = 0;
    double avgLossPct = 0;
    int suggestedPacks = 0;
    int suggestedBandejas = 0;
    String adjustmentNote = isFirstWeekComplete
        ? 'Aguardando 1º dia completo (${kWeekdayFullNames[targetWeekday - 1]})'
        : 'Coletando 1ª semana ($daysElapsed/7d)';

    if (isFirstWeekComplete && prodDates.isNotEmpty) {
      List<String> matchedDates;
      bool usedHolidayHistory = false;

      if (isTargetHoliday) {
        // Para feriados/eventos: prioriza histórico de feriados/eventos anteriores; se não houver, usa domingos
        final holidayDates =
            prodDates.keys.where((iso) => SpHolidaysCalendar.isSpecialDay(parseIsoDate(iso))).toList();
        if (holidayDates.isNotEmpty) {
          matchedDates = holidayDates;
          usedHolidayHistory = true;
        } else {
          matchedDates =
              prodDates.keys.where((iso) => parseIsoDate(iso).weekday == DateTime.sunday).toList();
        }
      } else {
        // Para dias normais: usa estritamente o mesmo dia da semana, excluindo feriados/eventos SP
        matchedDates = prodDates.keys.where((iso) {
          final dt = parseIsoDate(iso);
          return dt.weekday == targetWeekday && !SpHolidaysCalendar.isSpecialDay(dt);
        }).toList();
      }

      // Ordena cronologicamente (do mais antigo ao mais recente) para ponderação progressiva
      matchedDates.sort();
      sampleWeeks = matchedDates.length;
      if (sampleWeeks > maxWeeksForTarget) maxWeeksForTarget = sampleWeeks;

      if (sampleWeeks > 0) {
        double weightSum = 0;
        double weightedFornada = 0;
        double weightedVenda = 0;
        double weightedPerda = 0;
        double weightedBandejas = 0;
        int zeroLossCount = 0;

        // Pesos crescentes (1, 2, 3...) -> semanas mais recentes influenciam mais o padrão
        for (int idx = 0; idx < matchedDates.length; idx++) {
          final d = matchedDates[idx];
          final w = (idx + 1).toDouble();
          final fQty = prodDates[d] ?? 0;
          final lQty = perdaByProdDate[prod.id]?[d] ?? 0;
          final vQty = (fQty - lQty).clamp(0, 999999);
          final bQty = bandejasByProdDate[prod.id]?[d] ?? 0;

          weightSum += w;
          weightedFornada += fQty * w;
          weightedPerda += lQty * w;
          weightedVenda += vQty * w;
          weightedBandejas += bQty * w;
          if (fQty > 0 && lQty == 0) zeroLossCount++;
        }

        avgFornada = weightedFornada / weightSum;
        avgVenda = weightedVenda / weightSum;
        avgLossPct = weightedFornada > 0 ? (weightedPerda / weightedFornada) * 100.0 : 0.0;

        final basisTag = isTargetHoliday
            ? (usedHolidayHistory ? 'Hist. feriados ($sampleWeeks)' : 'Ref. domingos ($sampleWeeks)')
            : '$sampleWeeks sem.';

        if (avgLossPct == 0 && zeroLossCount == sampleWeeks) {
          final bump = (avgFornada * 0.10).ceil().clamp(1, 3);
          suggestedPacks = avgFornada.round() + bump;
          adjustmentNote = 'Zero perda ($basisTag) • +$bump pct';
        } else if (avgLossPct > 20.0) {
          suggestedPacks = avgVenda.ceil().clamp(1, 999);
          adjustmentNote = 'Perda alta ${avgLossPct.toStringAsFixed(0)}% ($basisTag) • reduzido';
        } else if (avgLossPct > 10.0) {
          suggestedPacks = (avgFornada * 0.90).round().clamp(1, 999);
          adjustmentNote = 'Ajuste -10% ($basisTag)';
        } else {
          suggestedPacks = avgFornada.round().clamp(1, 999);
          adjustmentNote = 'Padrão progressivo ($basisTag)';
        }

        if (prod.category == 'Pães Franceses') {
          final avgB = weightedBandejas / weightSum;
          suggestedBandejas = avgB > 0 ? avgB.round().clamp(1, 16) : (suggestedPacks / 6).ceil().clamp(1, 8);
        }
      }
    }

    final totalSealed = prod.qtyPadariaFechados + prod.qtyReservaBranco + prod.qtyReservaVidro;
    final openCount = openCountByProd[prod.id] ?? 0;
    final embAvail = packStock[prod.packagingType] ?? 0.0;

    results.add(
      BakingSuggestionItem(
        product: prod,
        profile: profile,
        sampleWeeks: sampleWeeks,
        avgFornada: avgFornada,
        avgVenda: avgVenda,
        avgLossPct: avgLossPct,
        suggestedPacks: suggestedPacks,
        suggestedBandejas: suggestedBandejas,
        adjustmentNote: adjustmentNote,
        totalFreezerSealed: totalSealed,
        activeOpenCount: openCount,
        packagingAvailable: embAvail,
        packagingLabel: kPackagingLabels[prod.packagingType] ?? prod.packagingType,
      ),
    );
  }

  results.sort((a, b) {
    final aHas = a.suggestedPacks > 0 ? 0 : 1;
    final bHas = b.suggestedPacks > 0 ? 0 : 1;
    if (aHas != bHas) return aHas.compareTo(bHas);
    final aCat = kProductCategories.indexOf(a.product.category);
    final bCat = kProductCategories.indexOf(b.product.category);
    if (aCat != bCat) return (aCat == -1 ? 99 : aCat).compareTo(bCat == -1 ? 99 : bCat);
    return a.product.name.compareTo(b.product.name);
  });

  return AsyncValue.data(
    PlannerDayResult(
      targetDate: targetDate,
      specialDay: targetSpecialDay,
      isFirstWeekComplete: isFirstWeekComplete,
      daysElapsedSinceStart: daysElapsed,
      maxWeeksForTargetDay: maxWeeksForTarget,
      suggestions: results,
    ),
  );
});

class PlannerService {
  /// Resolve parâmetros de assamento respeitando a tabela técnica da Loja 511 (+5 min descanso)
  BakingProfile resolveProfile(Product p) {
    final cat = p.category;
    final name = p.name.toLowerCase();

    if (cat == 'Pães Franceses') {
      return BakingProfile(
        groupCode: '1',
        groupLabel: 'Grupo 1 — Pães Franceses (180°C • 1 Vapor)',
        usesOven: true,
        tempC: 180,
        steamCount: 1,
        thawMinutes: 0,
        bakeMinutes: p.bakeMinutes > 0 ? p.bakeMinutes : 14,
        coolingMinutes: p.coolingMinutes > 0 ? p.coolingMinutes : 15,
        packMinutes: p.packMinutes > 0 ? p.packMinutes : 3,
      );
    }

    if (cat == 'Baguetes') {
      final isPlain = name.contains('média') || name.contains('parmesão') || name.contains('gergelim');
      return BakingProfile(
        groupCode: isPlain ? '5' : '3',
        groupLabel: isPlain
            ? 'Grupo 5 — Baguetes Tradicionais (180°C • 1 Vapor)'
            : 'Grupo 3 — Baguetes Recheadas (180°C • 1 Vapor)',
        usesOven: true,
        tempC: 180,
        steamCount: 1,
        thawMinutes: 0,
        bakeMinutes: p.bakeMinutes > 0 ? p.bakeMinutes : (isPlain ? 8 : 9),
        coolingMinutes: p.coolingMinutes > 0 ? p.coolingMinutes : 15,
        packMinutes: p.packMinutes > 0 ? p.packMinutes : 1,
      );
    }

    if (cat == 'Pães Italianos') {
      return BakingProfile(
        groupCode: '4',
        groupLabel: 'Grupo 4 — Pães Italianos (180°C • 2 Vapores)',
        usesOven: true,
        tempC: 180,
        steamCount: 2,
        thawMinutes: p.thawMinutes > 0 ? p.thawMinutes : 60,
        bakeMinutes: p.bakeMinutes > 0 ? p.bakeMinutes : 7,
        coolingMinutes: p.coolingMinutes > 0 ? p.coolingMinutes : 20,
        packMinutes: p.packMinutes > 0 ? p.packMinutes : 1,
      );
    }

    if (cat == 'Pão de Queijo' || cat == 'Recheados') {
      return BakingProfile(
        groupCode: '2',
        groupLabel: 'Grupo 2 — Pão de Queijo & Recheados (145°C • Sem Vapor)',
        usesOven: true,
        tempC: 145,
        steamCount: 0,
        thawMinutes: 0,
        bakeMinutes: p.bakeMinutes > 0 ? p.bakeMinutes : 30,
        coolingMinutes: p.coolingMinutes > 0 ? p.coolingMinutes : 15,
        packMinutes: p.packMinutes > 0 ? p.packMinutes : 3,
      );
    }

    if (name.contains('broa')) {
      return BakingProfile(
        groupCode: '2b',
        groupLabel: 'Grupo 2b — Mini Broa de Milho (145°C • Sem Vapor)',
        usesOven: true,
        tempC: 145,
        steamCount: 0,
        thawMinutes: 0,
        bakeMinutes: p.bakeMinutes > 0 ? p.bakeMinutes : 30,
        coolingMinutes: p.coolingMinutes > 0 ? p.coolingMinutes : 20,
        packMinutes: p.packMinutes > 0 ? p.packMinutes : 3,
      );
    }

    if (cat == 'Croissants') {
      return BakingProfile(
        groupCode: '6',
        groupLabel: 'Grupo 6 — Croissants (130°C • Sem Vapor)',
        usesOven: true,
        tempC: 130,
        steamCount: 0,
        thawMinutes: p.thawMinutes > 0 ? p.thawMinutes : 40,
        bakeMinutes: p.bakeMinutes > 0 ? p.bakeMinutes : 10,
        coolingMinutes: p.coolingMinutes > 0 ? p.coolingMinutes : 15,
        packMinutes: p.packMinutes > 0 ? p.packMinutes : 1,
      );
    }

    return const BakingProfile(
      groupCode: 'thaw_only',
      groupLabel: 'Sem Forno — Descongelamento & Embalagem',
      usesOven: false,
      tempC: 0,
      steamCount: 0,
      thawMinutes: 30,
      bakeMinutes: 0,
      coolingMinutes: 0,
      packMinutes: 2,
    );
  }

  /// Monta o Cronograma do Turno em ordem decrescente de temperatura (180°C -> 145°C -> 130°C)
  ShiftSchedulePlan buildShiftSchedule({
    required List<BakingSuggestionItem> suggestions,
    required Map<String, int> packOverrides,
    required Map<String, int> bandejaOverrides,
  }) {
    final activeOvenLoads = <PlannedProductLoad>[];
    final thawOnlyLoads = <PlannedProductLoad>[];
    bool needsClimatizadora = false;

    for (final s in suggestions) {
      final packs = packOverrides[s.product.id] ?? s.suggestedPacks;
      if (packs <= 0) continue;

      final isPaoFrances = s.product.category == 'Pães Franceses';
      final bandejas = isPaoFrances
          ? (bandejaOverrides[s.product.id] ?? (s.suggestedBandejas > 0 ? s.suggestedBandejas : 1))
          : 1;

      if (isPaoFrances) needsClimatizadora = true;

      final load = PlannedProductLoad(
        product: s.product,
        profile: s.profile,
        packs: packs,
        bandejas: bandejas,
      );

      if (s.profile.usesOven) {
        activeOvenLoads.add(load);
      } else {
        thawOnlyLoads.add(load);
      }
    }

    const groupSequence = ['1', '3', '5', '4', '2', '2b', '6'];
    final batches = <ShiftOvenBatch>[];
    int cursorMin = 0;
    int lastTempC = 180;
    int orderCounter = 1;

    for (final gCode in groupSequence) {
      final groupItems = activeOvenLoads.where((l) => l.profile.groupCode == gCode).toList();
      if (groupItems.isEmpty) continue;

      final refProfile = groupItems.first.profile;

      if (batches.isNotEmpty && refProfile.tempC < lastTempC) {
        cursorMin += 10;
      }

      if (gCode == '1') {
        final expanded = <PlannedProductLoad>[];
        for (final item in groupItems) {
          int remBandejas = item.bandejas;
          int remPacks = item.packs;
          while (remBandejas > 0) {
            final takeB = remBandejas > 4 ? 4 : remBandejas;
            final takeP = remBandejas == takeB ? remPacks : ((remPacks * takeB) / remBandejas).round();
            expanded.add(
              PlannedProductLoad(
                product: item.product,
                profile: item.profile,
                packs: takeP,
                bandejas: takeB,
              ),
            );
            remBandejas -= takeB;
            remPacks -= takeP;
          }
        }

        List<PlannedProductLoad> current = [];
        int usedB = 0;
        for (final chunk in expanded) {
          if (usedB + chunk.bandejas > 4 && current.isNotEmpty) {
            batches.add(_makeBatch(orderCounter++, refProfile, cursorMin, usedB, current));
            cursorMin += refProfile.bakeMinutes + 2;
            current = [];
            usedB = 0;
          }
          current.add(chunk);
          usedB += chunk.bandejas;
        }
        if (current.isNotEmpty) {
          batches.add(_makeBatch(orderCounter++, refProfile, cursorMin, usedB, current));
          cursorMin += refProfile.bakeMinutes + 2;
        }
      } else {
        for (int i = 0; i < groupItems.length; i += 4) {
          final slice = groupItems.sublist(i, (i + 4).clamp(0, groupItems.length));
          final usedB = slice.length.clamp(1, 4);
          batches.add(_makeBatch(orderCounter++, refProfile, cursorMin, usedB, slice));
          cursorMin += refProfile.bakeMinutes + 2;
        }
      }

      lastTempC = refProfile.tempC;
    }

    return ShiftSchedulePlan(
      ovenBatches: batches,
      thawOnlyItems: thawOnlyLoads,
      needsClimatizadora: needsClimatizadora,
      totalOvenMinutes: cursorMin,
    );
  }

  ShiftOvenBatch _makeBatch(
    int orderNumber,
    BakingProfile profile,
    int startOffsetMin,
    int bandejasUsed,
    List<PlannedProductLoad> items,
  ) {
    return ShiftOvenBatch(
      orderNumber: orderNumber,
      groupLabel: profile.groupLabel,
      tempC: profile.tempC,
      steamCount: profile.steamCount,
      thawMinutes: profile.thawMinutes,
      bakeMinutes: profile.bakeMinutes,
      coolingMinutes: profile.coolingMinutes,
      packMinutes: profile.packMinutes,
      startOffsetMin: startOffsetMin,
      bandejasUsed: bandejasUsed,
      items: items,
    );
  }

  String formatClock(int startHour, int startMinute, int offsetMinutes) {
    final total = (startHour * 60 + startMinute + offsetMinutes) % (24 * 60);
    final normalized = total < 0 ? total + 24 * 60 : total;
    final h = (normalized ~/ 60).toString().padLeft(2, '0');
    final m = (normalized % 60).toString().padLeft(2, '0');
    return '$h:$m';
  }

  /// Exporta o Cronograma do Turno em PDF (pt-BR) e abre prévia de impressão
  Future<String> exportShiftSheetPdf({
    required DateTime targetDate,
    CalendarSpecialDay? specialDay,
    required int startHour,
    required int startMinute,
    required ShiftSchedulePlan plan,
  }) async {
    final now = DateTime.now();
    final weekdayName = kWeekdayFullNames[(targetDate.weekday - 1).clamp(0, 6)];
    final dateBr = DateFormat('dd/MM/yyyy').format(targetDate);
    final startClock = formatClock(startHour, startMinute, 0);

    final doc = pw.Document();

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(26),
        header: (ctx) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text(
                  'PADARIA 511 - CRONOGRAMA DO TURNO (ORDEM DE FORNADA)',
                  style: pw.TextStyle(
                    fontSize: 13.5,
                    fontWeight: pw.FontWeight.bold,
                    color: PdfColors.red800,
                  ),
                ),
                pw.Text(
                  '$dateBr ($weekdayName) | Inicio: $startClock',
                  style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold),
                ),
              ],
            ),
            if (specialDay != null) ...[
              pw.SizedBox(height: 3),
              pw.Text(
                'DATA ESPECIAL SP: ${specialDay.name} (${specialDay.typeLabel}) - Fluxo diferenciado de clientes',
                style: pw.TextStyle(fontSize: 8.5, fontWeight: pw.FontWeight.bold, color: PdfColors.deepOrange800),
              ),
            ],
            pw.SizedBox(height: 4),
            pw.Text(
              'Sequencia termica: 180C -> 145C -> 130C | Limite forno: 4 bandejas | Regra +5 min descanso aplicada',
              style: const pw.TextStyle(fontSize: 8.5, color: PdfColors.grey700),
            ),
            pw.Divider(color: PdfColors.grey400),
          ],
        ),
        build: (ctx) => [
          if (plan.needsClimatizadora)
            pw.Container(
              width: double.infinity,
              padding: const pw.EdgeInsets.all(8),
              margin: const pw.EdgeInsets.only(bottom: 10),
              decoration: pw.BoxDecoration(
                color: PdfColors.amber50,
                border: pw.Border.all(color: PdfColors.amber800),
              ),
              child: pw.Text(
                'LEMBRETE CLIMATIZADORA: Pao Frances deve entrar na climatizadora na noite anterior (minimo 3h antes do inicio as $startClock).',
                style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold, color: PdfColors.amber900),
              ),
            ),
          if (plan.ovenBatches.isEmpty)
            pw.Text('Nenhuma fornada selecionada para o forno.', style: const pw.TextStyle(fontSize: 10))
          else
            pw.TableHelper.fromTextArray(
              headerStyle: pw.TextStyle(
                fontSize: 9,
                fontWeight: pw.FontWeight.bold,
                color: PdfColors.white,
              ),
              headerDecoration: const pw.BoxDecoration(color: PdfColors.red800),
              cellStyle: const pw.TextStyle(fontSize: 8.5),
              columnWidths: {
                0: const pw.FixedColumnWidth(28),
                1: const pw.FixedColumnWidth(72),
                2: const pw.FixedColumnWidth(62),
                3: const pw.FlexColumnWidth(3.0),
                4: const pw.FixedColumnWidth(68),
                5: const pw.FixedColumnWidth(58),
              },
              headers: const ['#', 'Forno', 'Temp/Vapor', 'Produtos e Quantidades', 'Descongelar', 'Vitrine'],
              data: plan.ovenBatches.map((b) {
                final bakeRange =
                    '${formatClock(startHour, startMinute, b.startOffsetMin)}-${formatClock(startHour, startMinute, b.bakeEndOffsetMin)}';
                final readyAt = formatClock(startHour, startMinute, b.readyOffsetMin);
                final thawAt = b.thawStartOffsetMin != null
                    ? formatClock(startHour, startMinute, b.thawStartOffsetMin!)
                    : '-';
                final steamTxt = b.steamCount > 0 ? '${b.steamCount}V' : 'S/V';
                final itemsTxt = b.items
                    .map((i) =>
                        '${i.product.scaleCode} ${i.product.name} (${i.packs} pct${i.product.category == "Pães Franceses" ? " / ${i.bandejas}b" : ""})')
                    .join('\n');
                return [
                  '${b.orderNumber}',
                  bakeRange,
                  '${b.tempC}C / $steamTxt',
                  itemsTxt,
                  thawAt,
                  readyAt,
                ];
              }).toList(),
            ),
          if (plan.thawOnlyItems.isNotEmpty) ...[
            pw.SizedBox(height: 14),
            pw.Text(
              'ITENS SEM FORNO (DESCONGELAMENTO & VITRINE)',
              style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold, color: PdfColors.red800),
            ),
            pw.SizedBox(height: 6),
            ...plan.thawOnlyItems.map(
              (item) => pw.Text(
                '- ${item.product.scaleCode} ${item.product.name} (${item.product.brand}): ${item.packs} pct',
                style: const pw.TextStyle(fontSize: 9),
              ),
            ),
          ],
          pw.SizedBox(height: 18),
          pw.Text(
            'Gerado em ${DateFormat('dd/MM/yyyy HH:mm').format(now)} pelo Padaria 511 (Windows).',
            style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey600),
          ),
        ],
      ),
    );

    final bytes = await doc.save();

    final dir = await getApplicationDocumentsDirectory();
    final pdfDir = Directory(p.join(dir.path, 'padaria_511', 'relatorios_pdf'));
    if (!await pdfDir.exists()) {
      await pdfDir.create(recursive: true);
    }

    final fileName = 'cronograma_turno_${formatIsoDate(targetDate)}.pdf';
    final outFile = File(p.join(pdfDir.path, fileName));
    await outFile.writeAsBytes(bytes);

    await Printing.layoutPdf(name: fileName, onLayout: (format) async => bytes);
    return outFile.path;
  }
}