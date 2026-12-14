import 'dart:io';
import 'dart:math' as math;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../../core/calendar/sp_holidays_calendar.dart';
import '../../data/database/app_database.dart';
import 'app_settings_service.dart';
import 'daily_context_service.dart';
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

/// Parâmetros da consulta do Planejador (v3.0.0: inclui Calor Intenso e Evento na Igreja)
class PlannerQuery {
  final String targetDateIso;
  final String expectedWeather; // normal, chuva, tempestade, calor_intenso, ferias
  final bool expectEveningDiscount; // Sim/Não para itens de 24h
  final bool expectChurchEvent; // Sim/Não para pico de clientes por Evento na Igreja

  const PlannerQuery({
    required this.targetDateIso,
    this.expectedWeather = kWeatherNormal,
    this.expectEveningDiscount = false,
    this.expectChurchEvent = false,
  });

  @override
  bool operator ==(Object other) =>
      other is PlannerQuery &&
      other.targetDateIso == targetDateIso &&
      other.expectedWeather == expectedWeather &&
      other.expectEveningDiscount == expectEveningDiscount &&
      other.expectChurchEvent == expectChurchEvent;

  @override
  int get hashCode => Object.hash(
        targetDateIso,
        expectedWeather,
        expectEveningDiscount,
        expectChurchEvent,
      );
}

/// Perfil técnico de assamento de cada produto (usado na Ordem de Fornada 180°C -> 145°C -> 130°C)
class BakingProfile {
  final String groupCode;
  final String groupLabel;
  final bool usesOven;
  final int tempC;
  final int steamCount;
  final int thawMinutes;
  final int bakeMinutes;
  final int coolingMinutes;
  final int packMinutes;
  final int sortPriority;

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
    required this.sortPriority,
  });
}

class BakingSuggestionItem {
  final Product product;
  final BakingProfile profile;
  final int suggestedPacks;
  final int suggestedBandejas;
  final double avgVenda;
  final double avgLossPct;
  final int sampleDays;
  final String adjustmentNote;
  final bool hasFreezerStock;
  final double availablePackagingQty;
  final String packagingLabel;

  const BakingSuggestionItem({
    required this.product,
    required this.profile,
    required this.suggestedPacks,
    required this.suggestedBandejas,
    required this.avgVenda,
    required this.avgLossPct,
    required this.sampleDays,
    required this.adjustmentNote,
    required this.hasFreezerStock,
    required this.availablePackagingQty,
    required this.packagingLabel,
  });

  bool hasPackagingFor(int packs) => availablePackagingQty >= (packs * product.packagingFraction);
}

class PlannerPlanSnapshot {
  final DateTime targetDate;
  final CalendarSpecialDay? specialDay;
  final int completedOperationalDays;
  final bool isLearningComplete; // true após >= 7 dias concluídos a partir do Dia Zero
  final double weatherMultiplierApplied;
  final String weatherNote;
  final double churchEventMultiplierApplied;
  final String? churchEventNote;
  final List<BakingSuggestionItem> suggestions;

  const PlannerPlanSnapshot({
    required this.targetDate,
    required this.specialDay,
    required this.completedOperationalDays,
    required this.isLearningComplete,
    required this.weatherMultiplierApplied,
    required this.weatherNote,
    this.churchEventMultiplierApplied = 1.0,
    this.churchEventNote,
    required this.suggestions,
  });
}

class PlannedBatchItem {
  final Product product;
  final int packs;
  final int bandejas;

  const PlannedBatchItem({
    required this.product,
    required this.packs,
    required this.bandejas,
  });
}

class OvenBatchPlan {
  final int orderNumber;
  final String groupCode;
  final String groupLabel;
  final int tempC;
  final int steamCount;
  final int thawMinutes;
  final int bakeMinutes;
  final int coolingMinutes;
  final int packMinutes;
  final int bandejasUsed;
  final int startOffsetMin;
  final int bakeEndOffsetMin;
  final int readyOffsetMin;
  final int? thawStartOffsetMin;
  final List<PlannedBatchItem> items;

  const OvenBatchPlan({
    required this.orderNumber,
    required this.groupCode,
    required this.groupLabel,
    required this.tempC,
    required this.steamCount,
    required this.thawMinutes,
    required this.bakeMinutes,
    required this.coolingMinutes,
    required this.packMinutes,
    required this.bandejasUsed,
    required this.startOffsetMin,
    required this.bakeEndOffsetMin,
    required this.readyOffsetMin,
    required this.thawStartOffsetMin,
    required this.items,
  });
}

class ShiftSchedulePlan {
  final bool needsClimatizadora;
  final List<OvenBatchPlan> ovenBatches;
  final List<PlannedBatchItem> thawOnlyItems;

  const ShiftSchedulePlan({
    required this.needsClimatizadora,
    required this.ovenBatches,
    required this.thawOnlyItems,
  });
}

final plannerServiceProvider = Provider<PlannerService>((ref) => PlannerService());

/// Provider reativo do Planejador EWMA (Dia Zero 07/12/2026 + isolamento de feriados/clima/calor/férias/igreja)
final plannerSnapshotProvider =
    Provider.family<AsyncValue<PlannerPlanSnapshot>, PlannerQuery>((ref, query) {
  final productsAsync = ref.watch(productsStreamProvider);
  final consumablesAsync = ref.watch(consumablesStreamProvider);
  final fornadasAsync = ref.watch(allFornadaStreamProvider);
  final perdasAsync = ref.watch(allPerdaStreamProvider);
  final contextsAsync = ref.watch(allDailyContextsStreamProvider);
  final dayZero = ref.watch(registryDayZeroProvider);

  if (productsAsync.isLoading ||
      consumablesAsync.isLoading ||
      fornadasAsync.isLoading ||
      perdasAsync.isLoading ||
      contextsAsync.isLoading) {
    return const AsyncValue.loading();
  }

  final products = (productsAsync.valueOrNull ?? []).where((p) => p.isActive).toList();
  final consumables = consumablesAsync.valueOrNull ?? [];
  final allFornadas = fornadasAsync.valueOrNull ?? [];
  final allPerdas = perdasAsync.valueOrNull ?? [];
  final allContexts = contextsAsync.valueOrNull ?? [];

  final service = ref.read(plannerServiceProvider);
  final targetDate = parseIsoDate(query.targetDateIso);
  final targetWeekday = targetDate.weekday;
  final specialDay = SpHolidaysCalendar.getSpecialDay(targetDate);
  final isTargetSpecial = specialDay != null;

  final now = DateTime.now();
  final todayIso = formatIsoDate(now);
  final dayZeroIso = formatIsoDate(dayZero);
  final ctxMap = {for (final c in allContexts) c.dateIso: c};

  // 1. Dias concluídos a partir do Dia Zero (07/12/2026)
  final completedDates = <String>{};
  for (final f in allFornadas) {
    if (f.entryDate.compareTo(dayZeroIso) < 0) continue;
    if (f.entryDate.compareTo(todayIso) < 0) {
      completedDates.add(f.entryDate);
    }
  }
  final isLearningComplete = completedDates.length >= 7;

  // 2. Agrupa Fornada normal e Perda por produto|data (ignorando registros anteriores ao Dia Zero)
  final normalFornadaByKey = <String, int>{};
  final normalBandejasByKey = <String, int>{};
  final morningWavesByKey = <String, int>{};
  final perdaByKey = <String, int>{};

  final totalVendaByWeather = <String, double>{
    kWeatherNormal: 0,
    kWeatherChuva: 0,
    kWeatherTempestade: 0,
    kWeatherCalorIntenso: 0,
    kWeatherFerias: 0,
  };
  final totalDaysByWeather = <String, Set<String>>{
    kWeatherNormal: <String>{},
    kWeatherChuva: <String>{},
    kWeatherTempestade: <String>{},
    kWeatherCalorIntenso: <String>{},
    kWeatherFerias: <String>{},
  };

  double totalVendaChurch = 0;
  final churchDates = <String>{};
  double totalVendaNonChurch = 0;
  final nonChurchDates = <String>{};

  final dailyFornadaAll = <String, int>{};
  final dailyPerdaAll = <String, int>{};

  for (final f in allFornadas) {
    if (f.entryDate.compareTo(dayZeroIso) < 0) continue;
    if (f.entryDate.compareTo(todayIso) >= 0) continue;
    final ctx = ctxMap[f.entryDate];
    if (ctx?.isAnomaly == true) continue;

    dailyFornadaAll[f.entryDate] = (dailyFornadaAll[f.entryDate] ?? 0) + f.retailPacksQty;

    if (f.promoType != kPromoNormal || f.isPromo) continue;

    final key = '${f.productId}|${f.entryDate}';
    normalFornadaByKey[key] = (normalFornadaByKey[key] ?? 0) + f.retailPacksQty;
    normalBandejasByKey[key] = (normalBandejasByKey[key] ?? 0) + f.bandejasQty;
    if (f.shiftTag == kShiftManha) {
      morningWavesByKey[key] = (morningWavesByKey[key] ?? 0) + 1;
    }
  }

  for (final l in allPerdas) {
    if (l.originDate.compareTo(dayZeroIso) < 0) continue;
    if (l.originDate.compareTo(todayIso) >= 0) continue;
    final ctx = ctxMap[l.originDate];
    if (ctx?.isAnomaly == true) continue;

    dailyPerdaAll[l.originDate] = (dailyPerdaAll[l.originDate] ?? 0) + l.retailPacksQty;

    if (l.cause == kCauseDefeito || l.cause == kCauseEquipamento) continue;
    final key = '${l.productId}|${l.originDate}';
    perdaByKey[key] = (perdaByKey[key] ?? 0) + l.retailPacksQty;
  }

  for (final dateIso in dailyFornadaAll.keys) {
    if (SpHolidaysCalendar.isSpecialDay(parseIsoDate(dateIso))) continue;
    final ctx = ctxMap[dateIso];
    final venda = ((dailyFornadaAll[dateIso] ?? 0) - (dailyPerdaAll[dateIso] ?? 0)).clamp(0, 999999);

    if (ctx?.isChurchEvent == true) {
      totalVendaChurch += venda;
      churchDates.add(dateIso);
    } else {
      totalVendaNonChurch += venda;
      nonChurchDates.add(dateIso);

      final w = ctx?.weather ?? kWeatherNormal;
      final key = totalVendaByWeather.containsKey(w) ? w : kWeatherNormal;
      totalVendaByWeather[key] = (totalVendaByWeather[key] ?? 0) + venda;
      totalDaysByWeather[key]!.add(dateIso);
    }
  }

  // 3. Multiplicador de Clima / Temperatura / Férias baseado no histórico real
  double weatherMult = 1.0;
  String weatherNote = 'Clima Normal (1,00×)';
  if (query.expectedWeather != kWeatherNormal) {
    final normalDays = totalDaysByWeather[kWeatherNormal]!.length;
    final targetWDays = totalDaysByWeather[query.expectedWeather]?.length ?? 0;
    final label = kWeatherLabels[query.expectedWeather] ?? query.expectedWeather;

    if (normalDays >= 3 && targetWDays >= 2) {
      final normalAvg = (totalVendaByWeather[kWeatherNormal] ?? 0) / normalDays;
      final wAvg = (totalVendaByWeather[query.expectedWeather] ?? 0) / targetWDays;
      if (normalAvg > 0) {
        weatherMult = (wAvg / normalAvg).clamp(0.55, 1.25);
        final pctDelta = ((weatherMult - 1.0) * 100).round();
        weatherNote = '$label: ${pctDelta >= 0 ? "+$pctDelta%" : "$pctDelta%"} (baseado em $targetWDays dia[s])';
      }
    } else {
      weatherMult = switch (query.expectedWeather) {
        kWeatherTempestade => 0.80,
        kWeatherFerias => 0.85,
        kWeatherCalorIntenso => 0.92,
        _ => 0.90,
      };
      weatherNote = '$label: ajuste inicial ${(weatherMult * 100).round()}% (coletando histórico)';
    }
  }

  // 3b. Multiplicador proativo de Evento na Igreja (isolado da base normal; escala para cima quando ativado)
  double churchMult = 1.0;
  String? churchNote;
  if (query.expectChurchEvent) {
    if (nonChurchDates.length >= 3 && churchDates.length >= 2) {
      final regAvg = totalVendaNonChurch / nonChurchDates.length;
      final chAvg = totalVendaChurch / churchDates.length;
      if (regAvg > 0) {
        churchMult = (chAvg / regAvg).clamp(1.0, 1.85);
        final pctDelta = ((churchMult - 1.0) * 100).round();
        churchNote = 'Evento na Igreja: +$pctDelta% (baseado em ${churchDates.length} evento[s])';
      }
    } else {
      churchMult = 1.20;
      churchNote = 'Evento na Igreja: +20% inicial (coletando histórico)';
    }
  }

  final combinedMult = weatherMult * churchMult;

  double packagingAvailable(String packagingType) {
    final key = packagingType.toLowerCase();
    for (final c in consumables) {
      final n = c.name.toLowerCase();
      if (key == 'pao_frances' && n.contains('pão francês')) return c.sealedQty;
      if (key == 'salgados' && (n.contains('salgados') || n.contains('kraft'))) return c.sealedQty;
      if (key == 'celofane' && n.contains('celofane')) return c.sealedQty;
      if (key == 'donuts' && n.contains('donuts')) return c.sealedQty;
      if (key == 'bolo' && n.contains('embalagem bolo')) return c.sealedQty;
    }
    return 0.0;
  }

  // 4. Calcula sugestão EWMA por produto
  final suggestions = <BakingSuggestionItem>[];
  for (final prod in products) {
    final profile = service.profileFor(prod);
    final hasStock = (prod.qtyPadariaFechados + prod.qtyReservaBranco + prod.qtyReservaVidro) > 0;
    final availEmb = packagingAvailable(prod.packagingType);
    final embLabel = kPackagingLabels[prod.packagingType] ?? prod.packagingType;
    final is24h = prod.shelfLifeHours <= 24;

    if (!isLearningComplete) {
      suggestions.add(
        BakingSuggestionItem(
          product: prod,
          profile: profile,
          suggestedPacks: 0,
          suggestedBandejas: 0,
          avgVenda: 0,
          avgLossPct: 0,
          sampleDays: 0,
          adjustmentNote: 'Aprendendo (${completedDates.length}/7 dias desde ${DateFormat('dd/MM').format(dayZero)})',
          hasFreezerStock: hasStock,
          availablePackagingQty: availEmb,
          packagingLabel: embLabel,
        ),
      );
      continue;
    }

    final matchedDates = <String>[];
    for (final key in normalFornadaByKey.keys) {
      if (!key.startsWith('${prod.id}|')) continue;
      final dateIso = key.split('|')[1];
      final dt = parseIsoDate(dateIso);
      final ctx = ctxMap[dateIso];
      final isSpecial = SpHolidaysCalendar.isSpecialDay(dt);

      if (isTargetSpecial) {
        if (!isSpecial && dt.weekday != targetWeekday) continue;
      } else {
        if (isSpecial) continue;
        if (dt.weekday != targetWeekday) continue;
      }

      // Isola anomalias de demanda (Tempestade, Férias e Evento na Igreja) da base regular
      if (query.expectedWeather != kWeatherTempestade && ctx?.weather == kWeatherTempestade) {
        continue;
      }
      if (query.expectedWeather != kWeatherFerias && ctx?.weather == kWeatherFerias) {
        continue;
      }
      if (ctx?.isChurchEvent == true) {
        continue;
      }

      matchedDates.add(dateIso);
    }

    List<String> finalDates = matchedDates;
    bool filteredByEveningDiscount = false;
    if (is24h && matchedDates.isNotEmpty) {
      final sameNightMode = matchedDates
          .where((d) => (ctxMap[d]?.eveningSupervisorDiscount ?? false) == query.expectEveningDiscount)
          .toList();
      if (sameNightMode.isNotEmpty) {
        finalDates = sameNightMode;
        filteredByEveningDiscount = true;
      }
    }

    finalDates.sort((a, b) => b.compareTo(a));
    final recentDates = finalDates.take(8).toList();

    double weightedVenda = 0;
    double weightedFornada = 0;
    double weightedPerda = 0;
    double weightedBandejas = 0;
    double weightSum = 0;
    bool hadMorningRestockSignal = false;

    for (int i = 0; i < recentDates.length; i++) {
      final d = recentDates[i];
      final key = '${prod.id}|$d';
      final baked = normalFornadaByKey[key] ?? 0;
      final lost = perdaByKey[key] ?? 0;
      final sold = (baked - lost).clamp(0, 99999);
      final band = normalBandejasByKey[key] ?? 0;

      final w = math.pow(0.72, i).toDouble();
      weightedVenda += sold * w;
      weightedFornada += baked * w;
      weightedPerda += lost * w;
      weightedBandejas += band * w;
      weightSum += w;

      if (i < 2 && (morningWavesByKey[key] ?? 0) >= 2 && lost == 0) {
        hadMorningRestockSignal = true;
      }
    }

    final avgVenda = weightSum > 0 ? weightedVenda / weightSum : 0.0;
    final avgFornada = weightSum > 0 ? weightedFornada / weightSum : 0.0;
    final avgLossPct = weightedFornada > 0 ? (weightedPerda / weightedFornada) * 100.0 : 0.0;

    final lowBand = is24h ? 3.0 : 0.0;
    final highBand = is24h ? 10.0 : 6.0;

    double suggestedRaw = avgVenda * combinedMult;
    String note;

    if (recentDates.isEmpty) {
      suggestedRaw = 0;
      note = 'Sem histórico neste dia';
    } else if (avgLossPct < lowBand && hadMorningRestockSignal) {
      suggestedRaw = (avgFornada * combinedMult) + 1.0;
      note = 'EWMA ${recentDates.length}s • 2ª fornada rápida (+1)';
    } else if (avgLossPct == 0 && avgFornada > 0) {
      suggestedRaw = (avgFornada * combinedMult) + (is24h ? 0.5 : 0.0);
      note = 'EWMA ${recentDates.length}s • Perda 0% (demanda firme)';
    } else if (avgLossPct > highBand) {
      suggestedRaw = avgVenda * combinedMult;
      note = 'EWMA ${recentDates.length}s • Perda alta (${avgLossPct.toStringAsFixed(0)}%), ajustado p/ venda';
    } else {
      suggestedRaw = avgFornada * combinedMult;
      note = 'EWMA ${recentDates.length}s • Faixa ideal (${is24h ? "3–7%" : "0–4%"})';
    }

    if (filteredByEveningDiscount && is24h && recentDates.isNotEmpty) {
      note = '$note • ${query.expectEveningDiscount ? "c/ Desc. Noite" : "s/ Desc. Noite"}';
    }
    if (query.expectChurchEvent && recentDates.isNotEmpty) {
      note = '$note • +Igreja';
    }

    final suggestedPacks = suggestedRaw.round().clamp(0, 999);
    int suggestedBandejas = 0;
    if (prod.category == 'Pães Franceses' && suggestedPacks > 0) {
      final avgBand = weightSum > 0 ? (weightedBandejas / weightSum) : 0.0;
      suggestedBandejas = avgBand > 0 ? (avgBand * combinedMult).round().clamp(1, 16) : 1;
    }

    suggestions.add(
      BakingSuggestionItem(
        product: prod,
        profile: profile,
        suggestedPacks: suggestedPacks,
        suggestedBandejas: suggestedBandejas,
        avgVenda: avgVenda,
        avgLossPct: avgLossPct,
        sampleDays: recentDates.length,
        adjustmentNote: note,
        hasFreezerStock: hasStock,
        availablePackagingQty: availEmb,
        packagingLabel: embLabel,
      ),
    );
  }

  return AsyncValue.data(
    PlannerPlanSnapshot(
      targetDate: targetDate,
      specialDay: specialDay,
      completedOperationalDays: completedDates.length,
      isLearningComplete: isLearningComplete,
      weatherMultiplierApplied: weatherMult,
      weatherNote: weatherNote,
      churchEventMultiplierApplied: churchMult,
      churchEventNote: churchNote,
      suggestions: suggestions,
    ),
  );
});

class PlannerService {
  /// Determina o perfil térmico e de preparo de cada produto (180°C -> 145°C -> 130°C)
  BakingProfile profileFor(Product p) {
    final g = (p.bakingGroup ?? '').trim().toLowerCase();
    final cat = p.category.toLowerCase();

    if (g == '1' || cat.contains('francês') || cat.contains('frances')) {
      return BakingProfile(
        groupCode: '1',
        groupLabel: 'Grupo 1 — Pães Franceses (180°C • 1 Vapor)',
        usesOven: true,
        tempC: p.bakeTempC > 0 ? p.bakeTempC : 180,
        steamCount: p.steamCount > 0 ? p.steamCount : 1,
        thawMinutes: 0,
        bakeMinutes: p.bakeMinutes > 0 ? p.bakeMinutes : 15,
        coolingMinutes: p.coolingMinutes > 0 ? p.coolingMinutes : 15,
        packMinutes: p.packMinutes > 0 ? p.packMinutes : 3,
        sortPriority: 10,
      );
    }
    if (g == '4' || cat.contains('italiano')) {
      return BakingProfile(
        groupCode: '4',
        groupLabel: 'Grupo 4 — Pães Italianos (180°C • 2 Vapores)',
        usesOven: true,
        tempC: 180,
        steamCount: 2,
        thawMinutes: p.thawMinutes > 0 ? p.thawMinutes : 60,
        bakeMinutes: p.bakeMinutes > 0 ? p.bakeMinutes : 8,
        coolingMinutes: p.coolingMinutes > 0 ? p.coolingMinutes : 20,
        packMinutes: 2,
        sortPriority: 20,
      );
    }
    if (g == '3') {
      return BakingProfile(
        groupCode: '3',
        groupLabel: 'Grupo 3 — Baguetes Recheadas (180°C • 1 Vapor)',
        usesOven: true,
        tempC: 180,
        steamCount: 1,
        thawMinutes: 0,
        bakeMinutes: p.bakeMinutes > 0 ? p.bakeMinutes : 10,
        coolingMinutes: 15,
        packMinutes: 2,
        sortPriority: 30,
      );
    }
    if (g == '5' || cat.contains('baguete')) {
      return BakingProfile(
        groupCode: '5',
        groupLabel: 'Grupo 5 — Baguetes Tradicionais (180°C • 1 Vapor)',
        usesOven: true,
        tempC: 180,
        steamCount: 1,
        thawMinutes: 0,
        bakeMinutes: p.bakeMinutes > 0 ? p.bakeMinutes : 8,
        coolingMinutes: 15,
        packMinutes: 2,
        sortPriority: 35,
      );
    }
    if (g == '2b') {
      return BakingProfile(
        groupCode: '2b',
        groupLabel: 'Grupo 2b — Mini Broa de Milho (150°C)',
        usesOven: true,
        tempC: 150,
        steamCount: 0,
        thawMinutes: 0,
        bakeMinutes: p.bakeMinutes > 0 ? p.bakeMinutes : 30,
        coolingMinutes: 20,
        packMinutes: 3,
        sortPriority: 45,
      );
    }
    if (g == '2' || cat.contains('queijo') || cat.contains('recheado')) {
      return BakingProfile(
        groupCode: '2',
        groupLabel: 'Grupo 2 — Pão de Queijo & Recheados (145°C)',
        usesOven: true,
        tempC: 145,
        steamCount: 0,
        thawMinutes: 0,
        bakeMinutes: p.bakeMinutes > 0 ? p.bakeMinutes : 30,
        coolingMinutes: 15,
        packMinutes: 3,
        sortPriority: 50,
      );
    }
    if (g == '6' || cat.contains('croissant')) {
      return BakingProfile(
        groupCode: '6',
        groupLabel: 'Grupo 6 — Croissants (130°C • Descongelar 40m)',
        usesOven: true,
        tempC: 130,
        steamCount: 0,
        thawMinutes: p.thawMinutes > 0 ? p.thawMinutes : 40,
        bakeMinutes: p.bakeMinutes > 0 ? p.bakeMinutes : 10,
        coolingMinutes: 15,
        packMinutes: 2,
        sortPriority: 60,
      );
    }

    return const BakingProfile(
      groupCode: 'sem_forno',
      groupLabel: 'Sem Forno (Descongelar & Embalar)',
      usesOven: false,
      tempC: 0,
      steamCount: 0,
      thawMinutes: 30,
      bakeMinutes: 0,
      coolingMinutes: 0,
      packMinutes: 2,
      sortPriority: 99,
    );
  }

  /// Monta o cronograma térmico do turno (180°C -> 145°C -> 130°C) respeitando limite de 4 bandejas
  ShiftSchedulePlan buildShiftSchedule({
    required List<BakingSuggestionItem> suggestions,
    required Map<String, int> packOverrides,
    required Map<String, int> bandejaOverrides,
  }) {
    final byGroup = <String, List<PlannedBatchItem>>{};
    final profileByGroup = <String, BakingProfile>{};
    final thawOnly = <PlannedBatchItem>[];
    bool needsClimatizadora = false;

    for (final s in suggestions) {
      final packs = packOverrides[s.product.id] ?? s.suggestedPacks;
      if (packs <= 0) continue;

      final isPF = s.product.category == 'Pães Franceses';
      final bandejas = isPF
          ? (bandejaOverrides[s.product.id] ?? (s.suggestedBandejas > 0 ? s.suggestedBandejas : 1))
          : 1;

      if (isPF) needsClimatizadora = true;

      final item = PlannedBatchItem(product: s.product, packs: packs, bandejas: bandejas);
      if (!s.profile.usesOven) {
        thawOnly.add(item);
      } else {
        byGroup.putIfAbsent(s.profile.groupCode, () => []).add(item);
        profileByGroup[s.profile.groupCode] = s.profile;
      }
    }

    final sortedGroups = byGroup.keys.toList()
      ..sort((a, b) => profileByGroup[a]!.sortPriority.compareTo(profileByGroup[b]!.sortPriority));

    final ovenBatches = <OvenBatchPlan>[];
    int cursorMin = 0;
    int order = 1;
    int? prevTemp;

    for (final gCode in sortedGroups) {
      final prof = profileByGroup[gCode]!;
      final items = byGroup[gCode]!;

      if (prevTemp != null && prof.tempC < prevTemp) {
        cursorMin += 5;
      }
      prevTemp = prof.tempC;

      final totalBandejas = items.fold<int>(0, (s, e) => s + e.bandejas).clamp(1, 40);
      final chunks = (totalBandejas / 4).ceil();

      for (int c = 0; c < chunks; c++) {
        final chunkBandejas = c == chunks - 1 ? (totalBandejas - (c * 4)).clamp(1, 4) : 4;
        final startMin = cursorMin;
        final bakeEnd = startMin + prof.bakeMinutes;
        final readyMin = bakeEnd + prof.coolingMinutes + 5 + prof.packMinutes;
        final thawStart = prof.thawMinutes > 0 ? (startMin - prof.thawMinutes) : null;

        ovenBatches.add(
          OvenBatchPlan(
            orderNumber: order++,
            groupCode: gCode,
            groupLabel: chunks > 1 ? '${prof.groupLabel} (Parte ${c + 1}/$chunks)' : prof.groupLabel,
            tempC: prof.tempC,
            steamCount: prof.steamCount,
            thawMinutes: prof.thawMinutes,
            bakeMinutes: prof.bakeMinutes,
            coolingMinutes: prof.coolingMinutes,
            packMinutes: prof.packMinutes,
            bandejasUsed: chunkBandejas,
            startOffsetMin: startMin,
            bakeEndOffsetMin: bakeEnd,
            readyOffsetMin: readyMin,
            thawStartOffsetMin: thawStart,
            items: c == 0 ? items : const [],
          ),
        );

        cursorMin = bakeEnd + 3;
      }
    }

    return ShiftSchedulePlan(
      needsClimatizadora: needsClimatizadora,
      ovenBatches: ovenBatches,
      thawOnlyItems: thawOnly,
    );
  }

  String formatClock(int startHour, int startMinute, int offsetMinutes) {
    final total = (startHour * 60) + startMinute + offsetMinutes;
    final wrapped = ((total % 1440) + 1440) % 1440;
    final h = (wrapped ~/ 60).toString().padLeft(2, '0');
    final m = (wrapped % 60).toString().padLeft(2, '0');
    return '$h:$m';
  }

  String _pdfSafe(String s) {
    return s
        .replaceAll('—', '-')
        .replaceAll('→', '->')
        .replaceAll('•', '|')
        .replaceAll('°', 'o');
  }

  /// Gera folha imprimível do Cronograma de Fornada (PDF)
  Future<String> exportShiftSheetPdf({
    required DateTime targetDate,
    required int startHour,
    required int startMinute,
    required ShiftSchedulePlan plan,
    String? weatherNote,
    String? churchEventNote,
    String? holidayName,
  }) async {
    final doc = pw.Document();
    final dateTxt = DateFormat('dd/MM/yyyy').format(targetDate);
    final weekdayName = kWeekdayFullNames[targetDate.weekday - 1];
    final startClock = formatClock(startHour, startMinute, 0);

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(24),
        header: (_) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text(
                  'PADARIA 511 - ORDEM DE FORNADA ($weekdayName $dateTxt)',
                  style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold, color: PdfColors.red800),
                ),
                pw.Text('Inicio: $startClock', style: const pw.TextStyle(fontSize: 9.5)),
              ],
            ),
            if (holidayName != null || weatherNote != null || churchEventNote != null)
              pw.Padding(
                padding: const pw.EdgeInsets.only(top: 3),
                child: pw.Text(
                  _pdfSafe([
                    if (holidayName != null) 'Feriado/Evento SP: $holidayName',
                    if (weatherNote != null) weatherNote,
                    if (churchEventNote != null) churchEventNote,
                  ].join(' | ')),
                  style: const pw.TextStyle(fontSize: 8.5, color: PdfColors.grey700),
                ),
              ),
            pw.Divider(color: PdfColors.grey400),
          ],
        ),
        build: (_) => [
          if (plan.needsClimatizadora)
            pw.Container(
              margin: const pw.EdgeInsets.only(bottom: 10),
              padding: const pw.EdgeInsets.all(8),
              decoration: pw.BoxDecoration(
                color: PdfColors.amber50,
                border: pw.Border.all(color: PdfColors.amber700),
              ),
              child: pw.Text(
                'CLIMATIZADORA (Pao Frances): preparar bandejas na noite anterior (20h) ou no minimo 3h antes das $startClock.',
                style: pw.TextStyle(fontSize: 8.5, fontWeight: pw.FontWeight.bold),
              ),
            ),
          pw.TableHelper.fromTextArray(
            headerStyle: pw.TextStyle(fontSize: 8.5, fontWeight: pw.FontWeight.bold, color: PdfColors.white),
            headerDecoration: const pw.BoxDecoration(color: PdfColors.red800),
            cellStyle: const pw.TextStyle(fontSize: 8.5),
            headers: const ['#', 'Forno', 'Descong.', 'Temp / Vapor', 'Grupo & Itens', 'Vitrine'],
            data: plan.ovenBatches.map((b) {
              final start = formatClock(startHour, startMinute, b.startOffsetMin);
              final end = formatClock(startHour, startMinute, b.bakeEndOffsetMin);
              final ready = formatClock(startHour, startMinute, b.readyOffsetMin);
              final thaw = b.thawStartOffsetMin != null
                  ? formatClock(startHour, startMinute, b.thawStartOffsetMin!)
                  : '-';
              final itemsTxt = b.items
                  .map((it) => '${it.product.scaleCode} ${it.product.name} (${it.packs} pct)')
                  .join('\n');
              return [
                '${b.orderNumber}',
                '$start-$end',
                thaw,
                '${b.tempC}C / ${b.steamCount}V',
                _pdfSafe('${b.groupLabel}${itemsTxt.isNotEmpty ? "\n$itemsTxt" : ""}'),
                ready,
              ];
            }).toList(),
          ),
          if (plan.thawOnlyItems.isNotEmpty) ...[
            pw.SizedBox(height: 12),
            pw.Text(
              'ITENS SEM FORNO (Descongelamento & Embalagem Paralelo):',
              style: pw.TextStyle(fontSize: 9.5, fontWeight: pw.FontWeight.bold),
            ),
            pw.SizedBox(height: 4),
            ...plan.thawOnlyItems.map(
              (it) => pw.Text(
                '- ${it.product.scaleCode} ${it.product.name} (${it.product.brand}): ${it.packs} pct',
                style: const pw.TextStyle(fontSize: 8.5),
              ),
            ),
          ],
        ],
      ),
    );

    final bytes = await doc.save();
    final docs = await getApplicationDocumentsDirectory();
    final dir = Directory(p.join(docs.path, 'padaria_511', 'relatorios_pdf'));
    if (!await dir.exists()) await dir.create(recursive: true);

    final fileName = 'ordem_fornada_${formatIsoDate(targetDate)}.pdf';
    final outFile = File(p.join(dir.path, fileName));
    await outFile.writeAsBytes(bytes);
    await Printing.layoutPdf(name: fileName, onLayout: (_) async => bytes);
    return outFile.path;
  }
}