import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';
import '../../data/database/app_database.dart';
import '../../data/database/database_provider.dart';
import '../../data/files/item_file_manager.dart';
import 'app_settings_service.dart';
import 'industrial_bread_service.dart';
import 'inventory_service.dart';

const _uuid = Uuid();

const String kCauseVencida = 'Vencida';
const String kCauseDefeito = 'Defeito de fabricação / Qualidade';
const String kCauseEquipamento = 'Equipamento essencial quebrado';

const List<String> kPerdaCauses = [
  kCauseVencida,
  'Queimada / Passou do ponto',
  'Mal assada / Crua',
  'Danificada / Queda',
  kCauseDefeito,
  kCauseEquipamento,
  'Outro',
];

const List<int> kPaoFrancesPackOptions = [3, 2];

bool isPaoFrancesProduct(Product? product) => product?.category == 'Pães Franceses';

const String kPromoNormal = 'normal';
const String kPromoDescontoLoja = 'desconto_loja';
const String kPromoEmpresa = 'promocao_empresa';
const String kPromoDescontoTarde = 'desconto_tarde';

const Map<String, String> kPromoLabels = {
  kPromoNormal: 'Normal',
  kPromoDescontoLoja: 'Desconto Loja',
  kPromoEmpresa: 'Promoção Empresa',
  kPromoDescontoTarde: 'Desconto Tarde',
};

const String kShiftManha = 'manha';
const String kShiftTardeNoite = 'tarde_noite';

const Map<String, String> kShiftLabels = {
  kShiftManha: 'Manhã',
  kShiftTardeNoite: 'Tarde/Noite (12h+)',
};

const List<String> kWeekdayPluralLabels = [
  'segundas',
  'terças',
  'quartas',
  'quintas',
  'sextas',
  'sábados',
  'domingos',
];

String defaultShiftTagForDate(String entryDateIso) {
  final now = DateTime.now();
  if (entryDateIso == formatIsoDate(now) && now.hour >= 12) {
    return kShiftTardeNoite;
  }
  return kShiftManha;
}

String formatIsoDate(DateTime date) => DateFormat('yyyy-MM-dd').format(date);

DateTime parseIsoDate(String iso) {
  final parts = iso.split('-');
  return DateTime(int.parse(parts[0]), int.parse(parts[1]), int.parse(parts[2]));
}

/// Relatório calculado de Venda por produto para uma data de Fornada
class VendaItemSummary {
  final Product product;
  final int fornadaPacks;
  final int fornadaBandejas;
  final int perdaPacks;
  final int vendaPacks;
  final int fornadaUnits;
  final int perdaUnits;
  final int vendaUnits;
  final bool hasCustomPackSize;
  final double lossPercent;
  final bool awaitingPerda;

  const VendaItemSummary({
    required this.product,
    required this.fornadaPacks,
    required this.fornadaBandejas,
    required this.perdaPacks,
    required this.vendaPacks,
    required this.fornadaUnits,
    required this.perdaUnits,
    required this.vendaUnits,
    required this.hasCustomPackSize,
    required this.lossPercent,
    required this.awaitingPerda,
  });
}

/// Resumo de um dia para o card "Últimas 2 Vendas & Perdas" do Painel
class RecentDayRecap {
  final String dateIso;
  final int fornadaPacks;
  final int perdaPacks;
  final int vendaPacks;
  final double lossPercent;

  const RecentDayRecap({
    required this.dateIso,
    required this.fornadaPacks,
    required this.perdaPacks,
    required this.vendaPacks,
    required this.lossPercent,
  });
}

/// Registro individual recente de Perda para o card do Painel
class RecentPerdaRecord {
  final PerdaEntry entry;
  final Product? product;

  const RecentPerdaRecord({
    required this.entry,
    required this.product,
  });
}

/// Snapshot consolidado para o card "Últimas 2 Vendas & Perdas" do Painel
class PainelLatestProduction {
  final List<RecentDayRecap> latestTwoVendas;
  final List<RecentPerdaRecord> latestTwoPerdas;

  const PainelLatestProduction({
    required this.latestTwoVendas,
    required this.latestTwoPerdas,
  });
}

/// Linha elegível para registro de Perda (vinculada à Fornada original)
class EligiblePerdaBatch {
  final Product product;
  final String originDate;
  final int fornadaPacks;
  final int alreadyLostPacks;

  const EligiblePerdaBatch({
    required this.product,
    required this.originDate,
    required this.fornadaPacks,
    required this.alreadyLostPacks,
  });

  int get remainingPacks => (fornadaPacks - alreadyLostPacks).clamp(0, 99999);
}

/// Histórico de venda/perda para o Aviso Silencioso de Dia da Semana na Fornada
typedef WeekdayGuardrailKey = ({String productId, int weekday});

class WeekdayGuardrailStat {
  final int weekday;
  final String weekdayPlural;
  final int sampleDays;
  final double avgFornada;
  final double avgVenda;
  final double avgPerda;

  const WeekdayGuardrailStat({
    required this.weekday,
    required this.weekdayPlural,
    required this.sampleDays,
    required this.avgFornada,
    required this.avgVenda,
    required this.avgPerda,
  });
}

/// Acompanhamento da Meta Mensal (≤ 15% Perda Padaria Fp + Perda Ind. do mês)
class MonthGoalSnapshot {
  final String monthLabel;
  final int fornadaPacks;
  final int perdaPacks;
  final int vendaPacks;
  final double lossPercent;
  final double targetPercent;
  final int industrialPerdaUnits;
  final int industrialPerdaCount;

  const MonthGoalSnapshot({
    required this.monthLabel,
    required this.fornadaPacks,
    required this.perdaPacks,
    required this.vendaPacks,
    required this.lossPercent,
    required this.targetPercent,
    required this.industrialPerdaUnits,
    required this.industrialPerdaCount,
  });
}

/// Ponto diário para o gráfico de 2 variáveis (Venda × Perda) no Painel Windows
class DailyTrendPoint {
  final String dateIso;
  final int fornadaPacks;
  final int perdaPacks;
  final int vendaPacks;
  final double lossPercent;

  const DailyTrendPoint({
    required this.dateIso,
    required this.fornadaPacks,
    required this.perdaPacks,
    required this.vendaPacks,
    required this.lossPercent,
  });
}

/// Curva ABC — Flag automática para SKUs com > 25% de perda nos últimos 14 dias
class HighLossSkuFlag {
  final Product product;
  final int fornadaPacks;
  final int perdaPacks;
  final double lossPercent;
  final String recommendation;

  const HighLossSkuFlag({
    required this.product,
    required this.fornadaPacks,
    required this.perdaPacks,
    required this.lossPercent,
    required this.recommendation,
  });
}

typedef HighLossSkuMap = Map<String, HighLossSkuFlag>;
typedef VendaSummaryList = List<VendaItemSummary>;

final productionServiceProvider = Provider<ProductionService>((ref) {
  final db = ref.watch(appDatabaseProvider);
  final fileManager = ref.watch(itemFileManagerProvider);
  return ProductionService(db, fileManager);
});

final sessionsByDateProvider = StreamProvider.family<List<BakingSession>, String>((ref, dateIso) {
  final db = ref.watch(appDatabaseProvider);
  final query = db.select(db.bakingSessions)
    ..where((t) => t.sessionDate.equals(dateIso))
    ..orderBy([(t) => OrderingTerm.asc(t.sessionNumber)]);
  return query.watch();
});

final fornadaByDateProvider = StreamProvider.family<List<FornadaEntry>, String>((ref, dateIso) {
  final db = ref.watch(appDatabaseProvider);
  final query = db.select(db.fornadaEntries)
    ..where((t) => t.entryDate.equals(dateIso))
    ..orderBy([(t) => OrderingTerm.desc(t.createdAt)]);
  return query.watch();
});

final allFornadaStreamProvider = StreamProvider<List<FornadaEntry>>((ref) {
  final db = ref.watch(appDatabaseProvider);
  return db.select(db.fornadaEntries).watch();
});

final allPerdaStreamProvider = StreamProvider<List<PerdaEntry>>((ref) {
  final db = ref.watch(appDatabaseProvider);
  return db.select(db.perdaEntries).watch();
});

final perdaByLoggedDateProvider = StreamProvider.family<List<PerdaEntry>, String>((ref, dateIso) {
  final db = ref.watch(appDatabaseProvider);
  final query = db.select(db.perdaEntries)
    ..where((t) => t.loggedDate.equals(dateIso))
    ..orderBy([(t) => OrderingTerm.desc(t.updatedAt)]);
  return query.watch();
});

/// Média das últimas 4 ocorrências do mesmo dia da semana (respeita Dia Zero 07/12/2026)
final productWeekdayGuardrailProvider =
    Provider.family<WeekdayGuardrailStat, WeekdayGuardrailKey>((ref, key) {
  final allFornadas = ref.watch(allFornadaStreamProvider).valueOrNull ?? [];
  final allPerdas = ref.watch(allPerdaStreamProvider).valueOrNull ?? [];
  final dayZero = ref.watch(registryDayZeroProvider);

  final now = DateTime.now();
  final todayIso = formatIsoDate(now);

  final bakedByDate = <String, int>{};
  for (final f in allFornadas) {
    if (f.productId != key.productId) continue;
    if (f.entryDate == todayIso) continue;
    final dt = parseIsoDate(f.entryDate);
    if (dt.isBefore(dayZero)) continue;
    if (dt.weekday != key.weekday) continue;
    bakedByDate[f.entryDate] = (bakedByDate[f.entryDate] ?? 0) + f.retailPacksQty;
  }

  final lostByDate = <String, int>{};
  for (final p in allPerdas) {
    if (p.productId != key.productId) continue;
    final dt = parseIsoDate(p.originDate);
    if (dt.isBefore(dayZero)) continue;
    if (dt.weekday != key.weekday) continue;
    lostByDate[p.originDate] = (lostByDate[p.originDate] ?? 0) + p.retailPacksQty;
  }

  final dates = bakedByDate.keys.toList()..sort((a, b) => b.compareTo(a));
  final recent = dates.take(4).toList();
  final label = kWeekdayPluralLabels[(key.weekday - 1).clamp(0, 6)];

  if (recent.isEmpty) {
    return WeekdayGuardrailStat(
      weekday: key.weekday,
      weekdayPlural: label,
      sampleDays: 0,
      avgFornada: 0,
      avgVenda: 0,
      avgPerda: 0,
    );
  }

  int sumBaked = 0;
  int sumLost = 0;
  int sumSold = 0;
  for (final d in recent) {
    final b = bakedByDate[d] ?? 0;
    final l = lostByDate[d] ?? 0;
    sumBaked += b;
    sumLost += l;
    sumSold += (b - l).clamp(0, 999999);
  }

  return WeekdayGuardrailStat(
    weekday: key.weekday,
    weekdayPlural: label,
    sampleDays: recent.length,
    avgFornada: sumBaked / recent.length,
    avgVenda: sumSold / recent.length,
    avgPerda: sumLost / recent.length,
  );
});

/// Acumulado do mês corrente para a barra de Meta ≤ 15% (ignora registros anteriores ao Dia Zero)
final monthToDateLossGoalProvider = Provider<MonthGoalSnapshot>((ref) {
  final allFornadas = ref.watch(allFornadaStreamProvider).valueOrNull ?? [];
  final allPerdas = ref.watch(allPerdaStreamProvider).valueOrNull ?? [];
  final allIndPerdas = ref.watch(industrialPerdaStreamProvider).valueOrNull ?? [];
  final dayZero = ref.watch(registryDayZeroProvider);

  final now = DateTime.now();
  final monthPrefix = DateFormat('yyyy-MM').format(now);
  final monthLabel = DateFormat('MMM/yyyy', 'pt_BR').format(now);

  final mFornada = allFornadas
      .where((f) => f.entryDate.startsWith(monthPrefix) && !parseIsoDate(f.entryDate).isBefore(dayZero))
      .fold<int>(0, (s, e) => s + e.retailPacksQty);
  final mPerda = allPerdas
      .where((p) => p.originDate.startsWith(monthPrefix) && !parseIsoDate(p.originDate).isBefore(dayZero))
      .fold<int>(0, (s, e) => s + e.retailPacksQty);
  final mVenda = (mFornada - mPerda).clamp(0, 999999);
  final lossPct = mFornada > 0 ? (mPerda / mFornada) * 100.0 : 0.0;

  final mInd = allIndPerdas
      .where((e) => e.loggedDate.startsWith(monthPrefix) && !parseIsoDate(e.loggedDate).isBefore(dayZero))
      .toList();
  final indUnits = mInd.fold<int>(0, (s, e) => s + e.quantity);

  return MonthGoalSnapshot(
    monthLabel: monthLabel,
    fornadaPacks: mFornada,
    perdaPacks: mPerda,
    vendaPacks: mVenda,
    lossPercent: lossPct,
    targetPercent: 15.0,
    industrialPerdaUnits: indUnits,
    industrialPerdaCount: mInd.length,
  );
});

/// Série diária cronológica de Venda × Perda para o Painel (nunca retrocede antes do Dia Zero 07/12/2026)
final dailyVendaPerdaTrendProvider = Provider.family<List<DailyTrendPoint>, int>((ref, days) {
  final allFornadas = ref.watch(allFornadaStreamProvider).valueOrNull ?? [];
  final allPerdas = ref.watch(allPerdaStreamProvider).valueOrNull ?? [];
  final dayZero = ref.watch(registryDayZeroProvider);

  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final start = clampDateToDayZero(today.subtract(Duration(days: days - 1)), dayZero);
  final spanDays = (today.difference(start).inDays + 1).clamp(1, days);

  final bakedByDay = <String, int>{};
  for (final f in allFornadas) {
    final dt = parseIsoDate(f.entryDate);
    if (!dt.isBefore(start) && !dt.isAfter(today)) {
      bakedByDay[f.entryDate] = (bakedByDay[f.entryDate] ?? 0) + f.retailPacksQty;
    }
  }

  final lostByDay = <String, int>{};
  for (final p in allPerdas) {
    final dt = parseIsoDate(p.originDate);
    if (!dt.isBefore(start) && !dt.isAfter(today)) {
      lostByDay[p.originDate] = (lostByDay[p.originDate] ?? 0) + p.retailPacksQty;
    }
  }

  final points = <DailyTrendPoint>[];
  for (int i = 0; i < spanDays; i++) {
    final dt = start.add(Duration(days: i));
    final iso = formatIsoDate(dt);
    final b = bakedByDay[iso] ?? 0;
    final l = lostByDay[iso] ?? 0;
    final v = (b - l).clamp(0, 999999);
    final pct = b > 0 ? (l / b) * 100.0 : 0.0;
    points.add(
      DailyTrendPoint(
        dateIso: iso,
        fornadaPacks: b,
        perdaPacks: l,
        vendaPacks: v,
        lossPercent: pct,
      ),
    );
  }
  return points;
});

/// Curva ABC: identifica automaticamente SKUs com > 25% de perda nos últimos 14 dias (a partir do Dia Zero)
final highLossSkuFlagsProvider = Provider<HighLossSkuMap>((ref) {
  final products = ref.watch(productsStreamProvider).valueOrNull ?? [];
  final allFornadas = ref.watch(allFornadaStreamProvider).valueOrNull ?? [];
  final allPerdas = ref.watch(allPerdaStreamProvider).valueOrNull ?? [];
  final dayZero = ref.watch(registryDayZeroProvider);

  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final cutoff = clampDateToDayZero(today.subtract(const Duration(days: 13)), dayZero);
  final prodMap = {for (final p in products) p.id: p};

  final bakedByProd = <String, int>{};
  final lostByProd = <String, int>{};

  for (final f in allFornadas) {
    if (!parseIsoDate(f.entryDate).isBefore(cutoff)) {
      bakedByProd[f.productId] = (bakedByProd[f.productId] ?? 0) + f.retailPacksQty;
    }
  }
  for (final p in allPerdas) {
    if (!parseIsoDate(p.originDate).isBefore(cutoff)) {
      lostByProd[p.productId] = (lostByProd[p.productId] ?? 0) + p.retailPacksQty;
    }
  }

  final flags = <String, HighLossSkuFlag>{};
  for (final entry in bakedByProd.entries) {
    final prod = prodMap[entry.key];
    if (prod == null || !prod.isActive) continue;
    final baked = entry.value;
    if (baked < 2) continue;
    final lost = lostByProd[entry.key] ?? 0;
    final pct = (lost / baked) * 100.0;
    if (pct > 25.0) {
      final rec = isPaoFrancesProduct(prod)
          ? 'Usar 2 un./emb. em dias fracos ou reduzir bandejas'
          : 'Reduzir p/ 1 pct ou alternar dias (Qui–Dom)';
      flags[prod.id] = HighLossSkuFlag(
        product: prod,
        fornadaPacks: baked,
        perdaPacks: lost,
        lossPercent: pct,
        recommendation: rec,
      );
    }
  }

  return flags;
});

/// Provider das últimas 2 Vendas e últimas 2 Perdas registradas para o Painel (mantém histórico completo)
final painelLatestProductionProvider = Provider<PainelLatestProduction>((ref) {
  final products = ref.watch(productsStreamProvider).valueOrNull ?? [];
  final allFornadas = ref.watch(allFornadaStreamProvider).valueOrNull ?? [];
  final allPerdas = ref.watch(allPerdaStreamProvider).valueOrNull ?? [];

  final prodMap = {for (final p in products) p.id: p};

  final fornadaByDate = <String, int>{};
  for (final f in allFornadas) {
    fornadaByDate[f.entryDate] = (fornadaByDate[f.entryDate] ?? 0) + f.retailPacksQty;
  }

  final perdaByOriginDate = <String, int>{};
  for (final p in allPerdas) {
    perdaByOriginDate[p.originDate] = (perdaByOriginDate[p.originDate] ?? 0) + p.retailPacksQty;
  }

  final sortedDates = fornadaByDate.keys.toList()..sort((a, b) => b.compareTo(a));
  final latestTwoVendas = sortedDates.take(2).map((dateIso) {
    final baked = fornadaByDate[dateIso] ?? 0;
    final lost = perdaByOriginDate[dateIso] ?? 0;
    final sold = (baked - lost).clamp(0, 999999);
    final lossPct = baked > 0 ? (lost / baked) * 100.0 : 0.0;
    return RecentDayRecap(
      dateIso: dateIso,
      fornadaPacks: baked,
      perdaPacks: lost,
      vendaPacks: sold,
      lossPercent: lossPct,
    );
  }).toList();

  final sortedPerdas = [...allPerdas]..sort((a, b) {
      final dateCmp = b.loggedDate.compareTo(a.loggedDate);
      if (dateCmp != 0) return dateCmp;
      return b.updatedAt.compareTo(a.updatedAt);
    });

  final latestTwoPerdas = sortedPerdas
      .take(2)
      .map((entry) => RecentPerdaRecord(entry: entry, product: prodMap[entry.productId]))
      .toList();

  return PainelLatestProduction(
    latestTwoVendas: latestTwoVendas,
    latestTwoPerdas: latestTwoPerdas,
  );
});

/// Cálculo reativo de Venda (= Fornada - Perda) para uma data de origem (mantém histórico completo)
final vendaSummaryByDateProvider = Provider.family<AsyncValue<VendaSummaryList>, String>((ref, dateIso) {
  final productsAsync = ref.watch(productsStreamProvider);
  final fornadasAsync = ref.watch(fornadaByDateProvider(dateIso));
  final perdasAsync = ref.watch(allPerdaStreamProvider);

  if (productsAsync.isLoading || fornadasAsync.isLoading || perdasAsync.isLoading) {
    return const AsyncValue.loading();
  }
  if (productsAsync.hasError) {
    return AsyncValue.error(productsAsync.error!, productsAsync.stackTrace!);
  }

  final products = productsAsync.valueOrNull ?? [];
  final fornadas = fornadasAsync.valueOrNull ?? [];
  final allPerdas = perdasAsync.valueOrNull ?? [];

  final productMap = {for (final p in products) p.id: p};
  final fornadaPacksByProd = <String, int>{};
  final fornadaUnitsByProd = <String, int>{};
  final fornadaBandejasByProd = <String, int>{};
  final packSizesUsedByProd = <String, Set<int>>{};

  for (final f in fornadas) {
    final prod = productMap[f.productId];
    final upp = f.unitsPerPack ?? prod?.unitsPerPack ?? 1;
    fornadaPacksByProd[f.productId] = (fornadaPacksByProd[f.productId] ?? 0) + f.retailPacksQty;
    fornadaUnitsByProd[f.productId] = (fornadaUnitsByProd[f.productId] ?? 0) + (f.retailPacksQty * upp);
    fornadaBandejasByProd[f.productId] = (fornadaBandejasByProd[f.productId] ?? 0) + f.bandejasQty;
    packSizesUsedByProd.putIfAbsent(f.productId, () => <int>{}).add(upp);
  }

  final perdaPacksByProd = <String, int>{};
  final perdaUnitsByProd = <String, int>{};
  for (final p in allPerdas.where((e) => e.originDate == dateIso)) {
    final prod = productMap[p.productId];
    final upp = p.unitsPerPack ?? prod?.unitsPerPack ?? 1;
    perdaPacksByProd[p.productId] = (perdaPacksByProd[p.productId] ?? 0) + p.retailPacksQty;
    perdaUnitsByProd[p.productId] = (perdaUnitsByProd[p.productId] ?? 0) + (p.retailPacksQty * upp);
    packSizesUsedByProd.putIfAbsent(p.productId, () => <int>{}).add(upp);
  }

  final todayIso = formatIsoDate(DateTime.now());
  final originDt = parseIsoDate(dateIso);
  final now = DateTime.now();

  final results = <VendaItemSummary>[];
  for (final entry in fornadaPacksByProd.entries) {
    final prod = productMap[entry.key];
    if (prod == null) continue;

    final baked = entry.value;
    final bakedUnits = fornadaUnitsByProd[entry.key] ?? (baked * prod.unitsPerPack);
    final bandejas = fornadaBandejasByProd[entry.key] ?? 0;
    final lost = perdaPacksByProd[entry.key] ?? 0;
    final lostUnits = perdaUnitsByProd[entry.key] ?? (lost * prod.unitsPerPack);
    final sold = (baked - lost).clamp(0, 99999);
    final soldUnits = (bakedUnits - lostUnits).clamp(0, 999999);
    final lossPct = baked > 0 ? (lost / baked) * 100.0 : 0.0;
    final sizes = packSizesUsedByProd[entry.key] ?? {prod.unitsPerPack};
    final hasCustom = sizes.length > 1 || sizes.any((s) => s != prod.unitsPerPack);

    final expiryCutoff = originDt.add(Duration(hours: prod.shelfLifeHours));
    final awaiting = lost == 0 && (dateIso == todayIso || now.isBefore(expiryCutoff));

    results.add(
      VendaItemSummary(
        product: prod,
        fornadaPacks: baked,
        fornadaBandejas: bandejas,
        perdaPacks: lost,
        vendaPacks: sold,
        fornadaUnits: bakedUnits,
        perdaUnits: lostUnits,
        vendaUnits: soldUnits,
        hasCustomPackSize: hasCustom,
        lossPercent: lossPct,
        awaitingPerda: awaiting,
      ),
    );
  }

  results.sort((a, b) {
    final aIdx = kProductCategories.indexOf(a.product.category);
    final bIdx = kProductCategories.indexOf(b.product.category);
    if (aIdx != bIdx) return (aIdx == -1 ? 99 : aIdx).compareTo(bIdx == -1 ? 99 : bIdx);
    return a.product.name.compareTo(b.product.name);
  });

  return AsyncValue.data(results);
});

class ProductionService {
  final AppDatabase db;
  final ItemFileManager fileManager;

  ProductionService(this.db, this.fileManager);

  Future<Consumable?> _findPackagingConsumable(String packagingType) async {
    final all = await db.select(db.consumables).get();
    final key = packagingType.toLowerCase();

    for (final c in all) {
      final name = c.name.toLowerCase();
      if (key == 'pao_frances' && name.contains('pão francês')) return c;
      if (key == 'salgados' && (name.contains('salgados') || name.contains('kraft'))) return c;
      if (key == 'celofane' && name.contains('celofane')) return c;
      if (key == 'donuts' && name.contains('donuts')) return c;
      if (key == 'bolo' && name.contains('embalagem bolo')) return c;
    }
    return null;
  }

  Future<void> logFornada({
    required Product product,
    required int retailPacksQty,
    required int bandejasQty,
    required String entryDateIso,
    int? unitsPerPack,
    String? explicitSessionId,
    bool forceNewSession = false,
    String promoType = kPromoNormal,
    String? shiftTag,
  }) async {
    if (retailPacksQty <= 0) return;

    final now = DateTime.now();
    final todayIso = formatIsoDate(now);
    final effectiveShift = shiftTag ?? defaultShiftTagForDate(entryDateIso);
    final isPromoFlag = promoType != kPromoNormal;
    final effectiveUnitsPerPack = unitsPerPack ?? product.unitsPerPack;

    await db.transaction(() async {
      String sessionId;

      if (explicitSessionId != null) {
        sessionId = explicitSessionId;
      } else {
        final existingSessions = await (db.select(db.bakingSessions)
              ..where((t) => t.sessionDate.equals(entryDateIso))
              ..orderBy([(t) => OrderingTerm.desc(t.sessionNumber)]))
            .get();

        BakingSession? reusable;
        if (!forceNewSession && existingSessions.isNotEmpty) {
          final latest = existingSessions.first;
          if (entryDateIso == todayIso) {
            final elapsed = now.difference(latest.startedAt);
            if (elapsed.inMinutes < 120) {
              reusable = latest;
            }
          } else {
            reusable = latest;
          }
        }

        if (reusable != null) {
          sessionId = reusable.id;
        } else {
          sessionId = _uuid.v4();
          final nextNum = existingSessions.isEmpty ? 1 : existingSessions.first.sessionNumber + 1;
          await db.into(db.bakingSessions).insert(
                BakingSessionsCompanion.insert(
                  id: sessionId,
                  sessionDate: entryDateIso,
                  startedAt: entryDateIso == todayIso ? now : parseIsoDate(entryDateIso),
                  sessionNumber: nextNum,
                  updatedAt: Value(now),
                ),
              );
        }
      }

      await db.into(db.fornadaEntries).insert(
            FornadaEntriesCompanion.insert(
              id: _uuid.v4(),
              sessionId: sessionId,
              productId: product.id,
              retailPacksQty: retailPacksQty,
              bandejasQty: Value(bandejasQty),
              unitsPerPack: Value(effectiveUnitsPerPack),
              entryDate: entryDateIso,
              isPromo: Value(isPromoFlag),
              promoType: Value(promoType),
              shiftTag: Value(effectiveShift),
              createdAt: Value(now),
              updatedAt: Value(now),
            ),
          );

      final packConsumable = await _findPackagingConsumable(product.packagingType);
      if (packConsumable != null) {
        final used = retailPacksQty * product.packagingFraction;
        final nextQty = (packConsumable.sealedQty - used).clamp(0.0, 99999.0);
        await (db.update(db.consumables)..where((t) => t.id.equals(packConsumable.id))).write(
          ConsumablesCompanion(
            sealedQty: Value(nextQty),
            updatedAt: Value(now),
          ),
        );
      }
    });

    await fileManager.exportDatabaseToFile();
  }

  Future<void> deleteFornadaEntry(FornadaEntry entry, Product? product) async {
    final now = DateTime.now();
    await db.transaction(() async {
      await (db.delete(db.fornadaEntries)..where((t) => t.id.equals(entry.id))).go();

      if (product != null) {
        final packConsumable = await _findPackagingConsumable(product.packagingType);
        if (packConsumable != null) {
          final refund = entry.retailPacksQty * product.packagingFraction;
          await (db.update(db.consumables)..where((t) => t.id.equals(packConsumable.id))).write(
            ConsumablesCompanion(
              sealedQty: Value((packConsumable.sealedQty + refund).clamp(0.0, 99999.0)),
              updatedAt: Value(now),
            ),
          );
        }
      }
    });

    await fileManager.exportDatabaseToFile();
  }

  Future<void> updateFornadaEntry({
    required FornadaEntry entry,
    required Product? product,
    required int newRetailPacksQty,
    required int newBandejasQty,
    int? newUnitsPerPack,
    String? newPromoType,
    String? newShiftTag,
  }) async {
    if (newRetailPacksQty <= 0) return;
    final now = DateTime.now();
    final deltaPacks = newRetailPacksQty - entry.retailPacksQty;
    final nextPromo = newPromoType ?? entry.promoType;
    final nextShift = newShiftTag ?? entry.shiftTag;

    await db.transaction(() async {
      await (db.update(db.fornadaEntries)..where((t) => t.id.equals(entry.id))).write(
        FornadaEntriesCompanion(
          retailPacksQty: Value(newRetailPacksQty),
          bandejasQty: Value(newBandejasQty),
          unitsPerPack: newUnitsPerPack != null ? Value(newUnitsPerPack) : const Value.absent(),
          promoType: Value(nextPromo),
          isPromo: Value(nextPromo != kPromoNormal),
          shiftTag: Value(nextShift),
          updatedAt: Value(now),
        ),
      );

      if (product != null && deltaPacks != 0) {
        final packConsumable = await _findPackagingConsumable(product.packagingType);
        if (packConsumable != null) {
          final deltaEmb = deltaPacks * product.packagingFraction;
          final nextQty = (packConsumable.sealedQty - deltaEmb).clamp(0.0, 99999.0);
          await (db.update(db.consumables)..where((t) => t.id.equals(packConsumable.id))).write(
            ConsumablesCompanion(
              sealedQty: Value(nextQty),
              updatedAt: Value(now),
            ),
          );
        }
      }
    });

    await fileManager.exportDatabaseToFile();
  }

  Future<void> logPerda({
    required Product product,
    required String originDateIso,
    required String loggedDateIso,
    String? causeDateIso,
    String? openPackageId,
    required int retailPacksQty,
    int? unitsPerPack,
    required String cause,
    String? notes,
  }) async {
    if (retailPacksQty <= 0) return;
    final now = DateTime.now();
    final effectiveUnitsPerPack = unitsPerPack ?? product.unitsPerPack;

    await db.into(db.perdaEntries).insert(
          PerdaEntriesCompanion.insert(
            id: _uuid.v4(),
            productId: product.id,
            originDate: originDateIso,
            loggedDate: loggedDateIso,
            causeDate: Value(causeDateIso ?? loggedDateIso),
            openPackageId: Value(openPackageId),
            retailPacksQty: retailPacksQty,
            unitsPerPack: Value(effectiveUnitsPerPack),
            cause: Value(cause),
            notes: Value((notes == null || notes.trim().isEmpty) ? null : notes.trim()),
            updatedAt: Value(now),
          ),
        );
  }

  Future<void> deletePerdaEntry(String id) async {
    await (db.delete(db.perdaEntries)..where((t) => t.id.equals(id))).go();
  }
}