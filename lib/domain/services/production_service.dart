import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';
import '../../data/database/app_database.dart';
import '../../data/database/database_provider.dart';
import '../../data/files/item_file_manager.dart';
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

// 4-way Promoção / Desconto na Fornada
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

// Turno da Fornada (Manhã vs Tarde/Noite 12h+)
const String kShiftManha = 'manha';
const String kShiftTardeNoite = 'tarde_noite';

const Map<String, String> kShiftLabels = {
  kShiftManha: 'Manhã',
  kShiftTardeNoite: 'Tarde/Noite (12h+)',
};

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
  final double lossPercent;
  final bool awaitingPerda;

  const VendaItemSummary({
    required this.product,
    required this.fornadaPacks,
    required this.fornadaBandejas,
    required this.perdaPacks,
    required this.vendaPacks,
    required this.lossPercent,
    required this.awaitingPerda,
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

final productionServiceProvider = Provider<ProductionService>((ref) {
  final db = ref.watch(appDatabaseProvider);
  final fileManager = ref.watch(itemFileManagerProvider);
  return ProductionService(db, fileManager);
});

/// Sessões de assamento de uma data (YYYY-MM-DD)
final sessionsByDateProvider = StreamProvider.family<List<BakingSession>, String>((ref, dateIso) {
  final db = ref.watch(appDatabaseProvider);
  final query = db.select(db.bakingSessions)
    ..where((t) => t.sessionDate.equals(dateIso))
    ..orderBy([(t) => OrderingTerm.asc(t.sessionNumber)]);
  return query.watch();
});

/// Entradas de Fornada de uma data (YYYY-MM-DD)
final fornadaByDateProvider = StreamProvider.family<List<FornadaEntry>, String>((ref, dateIso) {
  final db = ref.watch(appDatabaseProvider);
  final query = db.select(db.fornadaEntries)
    ..where((t) => t.entryDate.equals(dateIso))
    ..orderBy([(t) => OrderingTerm.desc(t.createdAt)]);
  return query.watch();
});

/// Todas as entradas de Fornada (usado para Perda recente, Venda e Análises)
final allFornadaStreamProvider = StreamProvider<List<FornadaEntry>>((ref) {
  final db = ref.watch(appDatabaseProvider);
  return db.select(db.fornadaEntries).watch();
});

/// Todas as entradas de Perda
final allPerdaStreamProvider = StreamProvider<List<PerdaEntry>>((ref) {
  final db = ref.watch(appDatabaseProvider);
  return db.select(db.perdaEntries).watch();
});

/// Perdas registradas em uma data específica (loggedDate)
final perdaByLoggedDateProvider = StreamProvider.family<List<PerdaEntry>, String>((ref, dateIso) {
  final db = ref.watch(appDatabaseProvider);
  final query = db.select(db.perdaEntries)
    ..where((t) => t.loggedDate.equals(dateIso))
    ..orderBy([(t) => OrderingTerm.desc(t.updatedAt)]);
  return query.watch();
});

/// Cálculo reativo de Venda (= Fornada - Perda) para uma data de origem
final vendaSummaryByDateProvider = Provider.family<AsyncValue<List<VendaItemSummary>>, String>((ref, dateIso) {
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
  final fornadaBandejasByProd = <String, int>{};

  for (final f in fornadas) {
    fornadaPacksByProd[f.productId] = (fornadaPacksByProd[f.productId] ?? 0) + f.retailPacksQty;
    fornadaBandejasByProd[f.productId] = (fornadaBandejasByProd[f.productId] ?? 0) + f.bandejasQty;
  }

  final perdaPacksByProd = <String, int>{};
  for (final p in allPerdas.where((e) => e.originDate == dateIso)) {
    perdaPacksByProd[p.productId] = (perdaPacksByProd[p.productId] ?? 0) + p.retailPacksQty;
  }

  final todayIso = formatIsoDate(DateTime.now());
  final originDt = parseIsoDate(dateIso);
  final now = DateTime.now();

  final results = <VendaItemSummary>[];
  for (final entry in fornadaPacksByProd.entries) {
    final prod = productMap[entry.key];
    if (prod == null) continue;

    final baked = entry.value;
    final bandejas = fornadaBandejasByProd[entry.key] ?? 0;
    final lost = perdaPacksByProd[entry.key] ?? 0;
    final sold = (baked - lost).clamp(0, 99999);
    final lossPct = baked > 0 ? (lost / baked) * 100.0 : 0.0;

    final expiryCutoff = originDt.add(Duration(hours: prod.shelfLifeHours));
    final awaiting = lost == 0 && (dateIso == todayIso || now.isBefore(expiryCutoff));

    results.add(
      VendaItemSummary(
        product: prod,
        fornadaPacks: baked,
        fornadaBandejas: bandejas,
        perdaPacks: lost,
        vendaPacks: sold,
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

  /// Encontra o consumível de embalagem correspondente ao tipo do produto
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

  /// Registra Fornada com agrupamento silencioso 2h, baixa de Embalagem, Promoção 4-vias e Turno
  Future<void> logFornada({
    required Product product,
    required int retailPacksQty,
    required int bandejasQty,
    required String entryDateIso,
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

      // Insere registro da Fornada
      await db.into(db.fornadaEntries).insert(
            FornadaEntriesCompanion.insert(
              id: _uuid.v4(),
              sessionId: sessionId,
              productId: product.id,
              retailPacksQty: retailPacksQty,
              bandejasQty: Value(bandejasQty),
              entryDate: entryDateIso,
              isPromo: Value(isPromoFlag),
              promoType: Value(promoType),
              shiftTag: Value(effectiveShift),
              createdAt: Value(now),
              updatedAt: Value(now),
            ),
          );

      // Baixa automática de Embalagem (ex: 0.5 celofane para Baguetes, 1.0 para Pão Italiano)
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

  /// Remove uma entrada de Fornada e estorna a embalagem descontada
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

  /// Atualiza quantidade, promoção e turno de uma Fornada já lançada e ajusta a diferença de Embalagens
  Future<void> updateFornadaEntry({
    required FornadaEntry entry,
    required Product? product,
    required int newRetailPacksQty,
    required int newBandejasQty,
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

  /// Registra Perda vinculada à data da Fornada original (Vencida) ou Data da Causa (demais causas)
  Future<void> logPerda({
    required Product product,
    required String originDateIso,
    required String loggedDateIso,
    String? causeDateIso,
    String? openPackageId,
    required int retailPacksQty,
    required String cause,
    String? notes,
  }) async {
    if (retailPacksQty <= 0) return;
    final now = DateTime.now();

    await db.into(db.perdaEntries).insert(
          PerdaEntriesCompanion.insert(
            id: _uuid.v4(),
            productId: product.id,
            originDate: originDateIso,
            loggedDate: loggedDateIso,
            causeDate: Value(causeDateIso ?? loggedDateIso),
            openPackageId: Value(openPackageId),
            retailPacksQty: retailPacksQty,
            cause: Value(cause),
            notes: Value((notes == null || notes.trim().isEmpty) ? null : notes.trim()),
            updatedAt: Value(now),
          ),
        );
  }

  /// Remove um registro de Perda
  Future<void> deletePerdaEntry(String id) async {
    await (db.delete(db.perdaEntries)..where((t) => t.id.equals(id))).go();
  }
}