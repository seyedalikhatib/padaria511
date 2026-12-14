import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';
import '../../data/database/app_database.dart';
import '../../data/database/database_provider.dart';
import '../../data/files/item_file_manager.dart';
import 'app_settings_service.dart';
import 'production_service.dart';

const _uuid = Uuid();

typedef ProductList = List<Product>;
typedef OpenPackageList = List<OpenPackage>;
typedef CdReceiptList = List<CdReceipt>;
typedef ConsumableList = List<Consumable>;
typedef FreezerBagConsumptionList = List<FreezerBagConsumptionLog>;
typedef ProductYieldMap = Map<String, ProductYieldInfo>;

const List<String> kProductCategories = [
  'Pães Franceses',
  'Pão de Queijo',
  'Baguetes',
  'Croissants',
  'Recheados',
  'Pães Italianos',
  'Donuts & Confeitaria',
  'Bolos',
];

const List<String> kConsumableCategories = [
  'Embalagens',
  'Preparo',
  'Higienização',
  'Sanitização',
];

const Map<String, String> kPackagingLabels = {
  'pao_frances': 'Pão Francês (Microperfurado)',
  'salgados': 'Salgados / Pão de Queijo (Kraft)',
  'celofane': 'Folha de Celofane',
  'donuts': 'Donuts / Mini Broa (Clamshell)',
  'bolo': 'Bolo (Bandeja + Tampa)',
};

/// Rendimento empírico por pacote fechado de freezer (calculado para frente conforme consumo real)
class ProductYieldInfo {
  final String productId;
  final int bagsConsumed;
  final int packsBaked;
  final double? packsPerBag; // Embalagens de vitrine por 1 pacote fechado do freezer
  final double avgDailyPacksBaked; // Média diária recente (para previsão de ruptura)
  final String? trackingStartIso;

  const ProductYieldInfo({
    required this.productId,
    required this.bagsConsumed,
    required this.packsBaked,
    required this.packsPerBag,
    required this.avgDailyPacksBaked,
    required this.trackingStartIso,
  });

  /// Considera confiável para previsão de Alertas a partir de 2 pacotes consumidos com fornadas registradas
  bool get hasReliableYield => bagsConsumed >= 2 && packsPerBag != null && packsPerBag! > 0;
}

/// Token para desfazer (Undo 30s) uma abertura de pacote fechado
class OpenPackageUndoToken {
  final String openPackageId;
  final String consumptionLogId;
  final String productId;
  final String sourceFreezer; // 'padaria', 'branco', 'vidro'
  final String? cdReceiptId;

  const OpenPackageUndoToken({
    required this.openPackageId,
    required this.consumptionLogId,
    required this.productId,
    required this.sourceFreezer,
    this.cdReceiptId,
  });
}

/// Ordena lotes fechados ativos por PVPS / FEFO (DV mais próxima primeiro; sem DV vai por último)
List<CdReceipt> sortActiveReceiptsFefo(List<CdReceipt> receipts) {
  final active = receipts.where((r) => r.remainingSealedQty > 0).toList();
  active.sort((a, b) {
    final aHasDv = a.expiryDate != null && a.expiryDate!.trim().isNotEmpty;
    final bHasDv = b.expiryDate != null && b.expiryDate!.trim().isNotEmpty;
    if (aHasDv != bHasDv) return aHasDv ? -1 : 1;
    if (aHasDv && bHasDv) {
      final dvCmp = a.expiryDate!.compareTo(b.expiryDate!);
      if (dvCmp != 0) return dvCmp;
    }
    return a.receivedDate.compareTo(b.receivedDate);
  });
  return active;
}

final inventoryServiceProvider = Provider<InventoryService>((ref) {
  final db = ref.watch(appDatabaseProvider);
  final fileManager = ref.watch(itemFileManagerProvider);
  return InventoryService(db, fileManager, ref);
});

/// Lista reativa de produtos com "Pães Franceses" fixado no topo
final productsStreamProvider = StreamProvider<ProductList>((ref) {
  final db = ref.watch(appDatabaseProvider);
  return db.select(db.products).watch().map((list) {
    final sorted = [...list];
    sorted.sort((a, b) {
      final aCatIdx = kProductCategories.indexOf(a.category);
      final bCatIdx = kProductCategories.indexOf(b.category);
      final aOrder = aCatIdx == -1 ? 99 : aCatIdx;
      final bOrder = bCatIdx == -1 ? 99 : bCatIdx;
      if (aOrder != bOrder) return aOrder.compareTo(bOrder);
      final nameCmp = a.name.compareTo(b.name);
      if (nameCmp != 0) return nameCmp;
      return a.brand.compareTo(b.brand);
    });
    return sorted;
  });
});

/// Lista reativa de pacotes abertos ativos (ordenados pelo vencimento mais próximo)
final activeOpenPackagesStreamProvider = StreamProvider<OpenPackageList>((ref) {
  final db = ref.watch(appDatabaseProvider);
  final query = db.select(db.openPackages)
    ..where((t) => t.isFinished.equals(false))
    ..orderBy([(t) => OrderingTerm.asc(t.expiresAt)]);
  return query.watch();
});

/// Lista completa de pacotes abertos (ativos e finalizados — usada em rastreio de Perda)
final allOpenPackagesStreamProvider = StreamProvider<OpenPackageList>((ref) {
  final db = ref.watch(appDatabaseProvider);
  final query = db.select(db.openPackages)..orderBy([(t) => OrderingTerm.desc(t.openedAt)]);
  return query.watch();
});

/// Lista reativa de lotes fechados recebidos/armazenados nos freezers (ordenados por DV / PVPS)
final cdReceiptsStreamProvider = StreamProvider<CdReceiptList>((ref) {
  final db = ref.watch(appDatabaseProvider);
  return db.select(db.cdReceipts).watch().map((list) {
    final sorted = [...list];
    sorted.sort((a, b) {
      final aActive = a.remainingSealedQty > 0;
      final bActive = b.remainingSealedQty > 0;
      if (aActive != bActive) return aActive ? -1 : 1;
      final aHasDv = a.expiryDate != null && a.expiryDate!.trim().isNotEmpty;
      final bHasDv = b.expiryDate != null && b.expiryDate!.trim().isNotEmpty;
      if (aHasDv != bHasDv) return aHasDv ? -1 : 1;
      if (aHasDv && bHasDv) {
        final dvCmp = a.expiryDate!.compareTo(b.expiryDate!);
        if (dvCmp != 0) return dvCmp;
      }
      return b.receivedDate.compareTo(a.receivedDate);
    });
    return sorted;
  });
});

/// Histórico de consumo de pacotes fechados de freezer (base do Rendimento empírico)
final freezerBagConsumptionLogsStreamProvider = StreamProvider<FreezerBagConsumptionList>((ref) {
  final db = ref.watch(appDatabaseProvider);
  final query = db.select(db.freezerBagConsumptionLogs)
    ..orderBy([(t) => OrderingTerm.desc(t.createdAt)]);
  return query.watch();
});

/// Calcula Rendimento por Pacote Reserva (embalagens assadas / pacotes fechados consumidos)
/// de forma contínua para frente a partir do primeiro consumo registrado de cada produto.
final productYieldMapProvider = Provider<ProductYieldMap>((ref) {
  final bagLogs = ref.watch(freezerBagConsumptionLogsStreamProvider).valueOrNull ?? [];
  final fornadas = ref.watch(allFornadaStreamProvider).valueOrNull ?? [];
  final dayZero = ref.watch(registryDayZeroProvider);

  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final cutoff14 = clampDateToDayZero(today.subtract(const Duration(days: 13)), dayZero);

  // Média diária recente de pacotes assados (últimos 14d respeitando Dia Zero 07/12/2026)
  final recentFornadas = fornadas.where((f) => !parseIsoDate(f.entryDate).isBefore(cutoff14)).toList();
  final activeBakeDays = recentFornadas.map((f) => f.entryDate).toSet().length;
  final dayDivisor = activeBakeDays > 0 ? activeBakeDays.toDouble() : 14.0;
  final recentBakedByProd = <String, int>{};
  for (final f in recentFornadas) {
    recentBakedByProd[f.productId] = (recentBakedByProd[f.productId] ?? 0) + f.retailPacksQty;
  }

  // Agrupa pacotes fechados consumidos por produto e encontra a data inicial de rastreio de cada um
  final bagsByProd = <String, int>{};
  final startDateByProd = <String, String>{};
  for (final log in bagLogs) {
    bagsByProd[log.productId] = (bagsByProd[log.productId] ?? 0) + log.bagsConsumed;
    final prev = startDateByProd[log.productId];
    if (prev == null || log.consumedDate.compareTo(prev) < 0) {
      startDateByProd[log.productId] = log.consumedDate;
    }
  }

  // Soma embalagens assadas a partir da data inicial de rastreio de pacotes daquele produto
  final bakedSinceStartByProd = <String, int>{};
  for (final f in fornadas) {
    final startIso = startDateByProd[f.productId];
    if (startIso == null) continue;
    if (f.entryDate.compareTo(startIso) >= 0) {
      bakedSinceStartByProd[f.productId] = (bakedSinceStartByProd[f.productId] ?? 0) + f.retailPacksQty;
    }
  }

  final productIds = {...bagsByProd.keys, ...recentBakedByProd.keys};
  final out = <String, ProductYieldInfo>{};
  for (final pid in productIds) {
    final bags = bagsByProd[pid] ?? 0;
    final bakedSinceStart = bakedSinceStartByProd[pid] ?? 0;
    final yieldVal = (bags > 0 && bakedSinceStart > 0) ? (bakedSinceStart / bags) : null;
    final avgDaily = (recentBakedByProd[pid] ?? 0) / dayDivisor;
    out[pid] = ProductYieldInfo(
      productId: pid,
      bagsConsumed: bags,
      packsBaked: bakedSinceStart,
      packsPerBag: yieldVal,
      avgDailyPacksBaked: avgDaily,
      trackingStartIso: startDateByProd[pid],
    );
  }
  return out;
});

/// Lista reativa de consumíveis (Embalagens, Preparo, Higienização, Sanitização)
final consumablesStreamProvider = StreamProvider<ConsumableList>((ref) {
  final db = ref.watch(appDatabaseProvider);
  final query = db.select(db.consumables)
    ..orderBy([
      (t) => OrderingTerm.asc(t.priorityTier),
      (t) => OrderingTerm.asc(t.category),
      (t) => OrderingTerm.asc(t.name),
    ]);
  return query.watch();
});

class InventoryService {
  final AppDatabase db;
  final ItemFileManager fileManager;
  final Ref ref;

  InventoryService(this.db, this.fileManager, this.ref);

  String _todayIso() => DateFormat('yyyy-MM-dd').format(DateTime.now());

  DateTime? _parseIsoDateOrNull(String? iso) {
    if (iso == null || iso.trim().isEmpty) return null;
    try {
      final parts = iso.trim().split('-');
      if (parts.length != 3) return null;
      return DateTime(int.parse(parts[0]), int.parse(parts[1]), int.parse(parts[2]), 23, 59, 59);
    } catch (_) {
      return null;
    }
  }

  /// Calcula validade Pós-Aberto padrão DIA inclusiva: openedAt + (days - 1) dias
  DateTime computePostOpenExpiry({
    required DateTime openedAt,
    required int postOpenValidityDays,
    String? sealedExpiryDateIso,
  }) {
    final inclusiveDelta = (postOpenValidityDays - 1).clamp(1, 365);
    final standardExpiry = openedAt.add(Duration(days: inclusiveDelta));
    final sealedLimit = _parseIsoDateOrNull(sealedExpiryDateIso);
    if (sealedLimit != null && sealedLimit.isBefore(standardExpiry)) {
      return sealedLimit;
    }
    return standardExpiry;
  }

  /// Edita as quantidades nos 3 freezers a partir da janela dedicada de edição.
  /// Se [countReductionAsConsumption] for true (padrão), qualquer redução é registrada como consumo
  /// para cálculo de Rendimento; desmarcar evita que correções de digitação distorçam o cálculo.
  Future<void> updateProductFreezerCounts({
    required Product product,
    required int newPadaria,
    required int newBranco,
    required int newVidro,
    bool countReductionAsConsumption = true,
  }) async {
    final safePad = newPadaria.clamp(0, 9999);
    final safeBra = newBranco.clamp(0, 9999);
    final safeVid = newVidro.clamp(0, 9999);
    final now = DateTime.now();
    final todayIso = _todayIso();

    final redPad = (product.qtyPadariaFechados - safePad).clamp(0, 9999);
    final redBra = (product.qtyReservaBranco - safeBra).clamp(0, 9999);
    final redVid = (product.qtyReservaVidro - safeVid).clamp(0, 9999);
    final nextTotal = safePad + safeBra + safeVid;

    await db.transaction(() async {
      await (db.update(db.products)..where((t) => t.id.equals(product.id))).write(
        ProductsCompanion(
          qtyPadariaFechados: Value(safePad),
          qtyReservaBranco: Value(safeBra),
          qtyReservaVidro: Value(safeVid),
          isOutOfStock: Value(nextTotal > 0 ? false : product.isOutOfStock),
          updatedAt: Value(now),
        ),
      );

      if (countReductionAsConsumption) {
        if (redPad > 0) {
          await db.into(db.freezerBagConsumptionLogs).insert(
                FreezerBagConsumptionLogsCompanion.insert(
                  id: _uuid.v4(),
                  productId: product.id,
                  sourceFreezer: const Value('padaria'),
                  bagsConsumed: redPad,
                  reason: const Value('ajuste_saida'),
                  consumedDate: todayIso,
                  createdAt: Value(now),
                  updatedAt: Value(now),
                ),
              );
        }
        if (redBra > 0) {
          await db.into(db.freezerBagConsumptionLogs).insert(
                FreezerBagConsumptionLogsCompanion.insert(
                  id: _uuid.v4(),
                  productId: product.id,
                  sourceFreezer: const Value('branco'),
                  bagsConsumed: redBra,
                  reason: const Value('ajuste_saida'),
                  consumedDate: todayIso,
                  createdAt: Value(now),
                  updatedAt: Value(now),
                ),
              );
        }
        if (redVid > 0) {
          await db.into(db.freezerBagConsumptionLogs).insert(
                FreezerBagConsumptionLogsCompanion.insert(
                  id: _uuid.v4(),
                  productId: product.id,
                  sourceFreezer: const Value('vidro'),
                  bagsConsumed: redVid,
                  reason: const Value('ajuste_saida'),
                  consumedDate: todayIso,
                  createdAt: Value(now),
                  updatedAt: Value(now),
                ),
              );
        }
      }
    });

    await fileManager.exportDatabaseToFile();
  }

  /// Ajusta quantidade de pacotes fechados (compatibilidade com fluxos de transferência)
  Future<void> adjustFreezerQty(
    Product product, {
    int deltaPadaria = 0,
    int deltaBranco = 0,
    int deltaVidro = 0,
  }) async {
    final newPadaria = (product.qtyPadariaFechados + deltaPadaria).clamp(0, 9999);
    final newBranco = (product.qtyReservaBranco + deltaBranco).clamp(0, 9999);
    final newVidro = (product.qtyReservaVidro + deltaVidro).clamp(0, 9999);

    await (db.update(db.products)..where((t) => t.id.equals(product.id))).write(
      ProductsCompanion(
        qtyPadariaFechados: Value(newPadaria),
        qtyReservaBranco: Value(newBranco),
        qtyReservaVidro: Value(newVidro),
        isOutOfStock: Value((newPadaria + newBranco + newVidro) > 0 ? false : product.isOutOfStock),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  /// Transfere pacotes fechados da Área de Reserva (Branco ou Vidro) para o Freezer da Padaria
  Future<void> transferToPadaria(
    Product product, {
    required String fromFreezer, // 'branco' ou 'vidro'
    required int qty,
  }) async {
    if (qty <= 0) return;
    if (fromFreezer == 'branco') {
      final actualQty = qty.clamp(0, product.qtyReservaBranco);
      if (actualQty == 0) return;
      await adjustFreezerQty(product, deltaPadaria: actualQty, deltaBranco: -actualQty);
    } else if (fromFreezer == 'vidro') {
      final actualQty = qty.clamp(0, product.qtyReservaVidro);
      if (actualQty == 0) return;
      await adjustFreezerQty(product, deltaPadaria: actualQty, deltaVidro: -actualQty);
    }
  }

  /// Abre 1 pacote fechado de um freezer específico ('padaria', 'branco' ou 'vidro'),
  /// registra Pós-Aberto, contabiliza consumo para Rendimento e retorna token para Undo 30s.
  Future<OpenPackageUndoToken?> openPackageWithUndo(
    Product product, {
    required String sourceFreezer, // 'padaria', 'branco', 'vidro'
    String? cdReceiptId,
    String? cdReceivedDateIso,
    String? sealedExpiryDateIso,
  }) async {
    final available = switch (sourceFreezer) {
      'padaria' => product.qtyPadariaFechados,
      'branco' => product.qtyReservaBranco,
      'vidro' => product.qtyReservaVidro,
      _ => 0,
    };
    if (available <= 0) return null;

    final now = DateTime.now();
    CdReceipt? linkedReceipt;
    if (cdReceiptId != null && cdReceiptId.isNotEmpty) {
      linkedReceipt =
          await (db.select(db.cdReceipts)..where((t) => t.id.equals(cdReceiptId))).getSingleOrNull();
    } else {
      final prodReceipts = await (db.select(db.cdReceipts)
            ..where((t) => t.productId.equals(product.id) & t.remainingSealedQty.isBiggerThanValue(0)))
          .get();
      final fefo = sortActiveReceiptsFefo(prodReceipts);
      final sameFreezer = fefo.where((r) => r.destinationFreezer == sourceFreezer).toList();
      linkedReceipt = sameFreezer.isNotEmpty ? sameFreezer.first : (fefo.isNotEmpty ? fefo.first : null);
    }

    final effectiveReceiptId = cdReceiptId ?? linkedReceipt?.id;
    final effectiveCdDate = cdReceivedDateIso ?? linkedReceipt?.receivedDate;
    final effectiveSealedDv = sealedExpiryDateIso ?? linkedReceipt?.expiryDate;

    final expires = computePostOpenExpiry(
      openedAt: now,
      postOpenValidityDays: product.postOpenValidityDays,
      sealedExpiryDateIso: effectiveSealedDv,
    );

    final openPkgId = _uuid.v4();
    final consLogId = _uuid.v4();
    String? decrementedReceiptId;

    await db.transaction(() async {
      await (db.update(db.products)..where((t) => t.id.equals(product.id))).write(
        ProductsCompanion(
          qtyPadariaFechados: Value(
            sourceFreezer == 'padaria' ? product.qtyPadariaFechados - 1 : product.qtyPadariaFechados,
          ),
          qtyReservaBranco: Value(
            sourceFreezer == 'branco' ? product.qtyReservaBranco - 1 : product.qtyReservaBranco,
          ),
          qtyReservaVidro: Value(
            sourceFreezer == 'vidro' ? product.qtyReservaVidro - 1 : product.qtyReservaVidro,
          ),
          updatedAt: Value(now),
        ),
      );

      await db.into(db.openPackages).insert(
            OpenPackagesCompanion.insert(
              id: openPkgId,
              productId: product.id,
              openedAt: now,
              expiresAt: expires,
              cdReceiptId: Value(effectiveReceiptId),
              cdReceivedDate: Value(effectiveCdDate),
              updatedAt: Value(now),
            ),
          );

      await db.into(db.freezerBagConsumptionLogs).insert(
            FreezerBagConsumptionLogsCompanion.insert(
              id: consLogId,
              productId: product.id,
              sourceFreezer: Value(sourceFreezer),
              bagsConsumed: 1,
              reason: const Value('abrir_pacote'),
              consumedDate: _todayIso(),
              openPackageId: Value(openPkgId),
              cdReceiptId: Value(effectiveReceiptId),
              createdAt: Value(now),
              updatedAt: Value(now),
            ),
          );

      if (linkedReceipt != null && linkedReceipt.remainingSealedQty > 0) {
        final target = linkedReceipt;
        decrementedReceiptId = target.id;
        await (db.update(db.cdReceipts)..where((t) => t.id.equals(target.id))).write(
          CdReceiptsCompanion(
            remainingSealedQty: Value((target.remainingSealedQty - 1).clamp(0, 9999)),
            updatedAt: Value(now),
          ),
        );
      }
    });

    return OpenPackageUndoToken(
      openPackageId: openPkgId,
      consumptionLogId: consLogId,
      productId: product.id,
      sourceFreezer: sourceFreezer,
      cdReceiptId: decrementedReceiptId,
    );
  }

  /// Desfaz uma abertura de pacote (Undo 30s), devolvendo o pacote ao freezer exato e removendo o log
  Future<void> undoOpenPackage(OpenPackageUndoToken token) async {
    final now = DateTime.now();
    await db.transaction(() async {
      final prod = await (db.select(db.products)..where((t) => t.id.equals(token.productId))).getSingleOrNull();
      if (prod != null) {
        await (db.update(db.products)..where((t) => t.id.equals(prod.id))).write(
          ProductsCompanion(
            qtyPadariaFechados: Value(
              token.sourceFreezer == 'padaria' ? prod.qtyPadariaFechados + 1 : prod.qtyPadariaFechados,
            ),
            qtyReservaBranco: Value(
              token.sourceFreezer == 'branco' ? prod.qtyReservaBranco + 1 : prod.qtyReservaBranco,
            ),
            qtyReservaVidro: Value(
              token.sourceFreezer == 'vidro' ? prod.qtyReservaVidro + 1 : prod.qtyReservaVidro,
            ),
            isOutOfStock: const Value(false),
            updatedAt: Value(now),
          ),
        );
      }

      await (db.delete(db.openPackages)..where((t) => t.id.equals(token.openPackageId))).go();
      await (db.delete(db.freezerBagConsumptionLogs)..where((t) => t.id.equals(token.consumptionLogId))).go();

      if (token.cdReceiptId != null) {
        final rec = await (db.select(db.cdReceipts)..where((t) => t.id.equals(token.cdReceiptId!)))
            .getSingleOrNull();
        if (rec != null) {
          await (db.update(db.cdReceipts)..where((t) => t.id.equals(rec.id))).write(
            CdReceiptsCompanion(
              remainingSealedQty: Value((rec.remainingSealedQty + 1).clamp(0, 9999)),
              updatedAt: Value(now),
            ),
          );
        }
      }
    });
  }

  /// Wrapper compatível para abertura direta do Freezer da Padaria
  Future<bool> openPackage(
    Product product, {
    String? cdReceiptId,
    String? cdReceivedDateIso,
    String? sealedExpiryDateIso,
  }) async {
    final token = await openPackageWithUndo(
      product,
      sourceFreezer: 'padaria',
      cdReceiptId: cdReceiptId,
      cdReceivedDateIso: cdReceivedDateIso,
      sealedExpiryDateIso: sealedExpiryDateIso,
    );
    return token != null;
  }

  /// Wrapper compatível para abertura a partir da Área de Reserva (Branco ou Vidro)
  Future<bool> transferFromReservaAndOpen(
    Product product, {
    required String fromFreezer, // 'branco' ou 'vidro'
    CdReceipt? receipt,
  }) async {
    final token = await openPackageWithUndo(
      product,
      sourceFreezer: fromFreezer,
      cdReceiptId: receipt?.id,
      cdReceivedDateIso: receipt?.receivedDate,
      sealedExpiryDateIso: receipt?.expiryDate,
    );
    return token != null;
  }

  /// Finaliza (zera) um pacote aberto no Freezer da Padaria
  Future<void> finishOpenPackage(String openPackageId) async {
    final now = DateTime.now();
    await (db.update(db.openPackages)..where((t) => t.id.equals(openPackageId))).write(
      OpenPackagesCompanion(
        isFinished: const Value(true),
        finishedAt: Value(now),
        updatedAt: Value(now),
      ),
    );
  }

  /// Reabre um pacote finalizado (usado no Undo 30s)
  Future<void> reopenFinishedPackage(String openPackageId) async {
    await (db.update(db.openPackages)..where((t) => t.id.equals(openPackageId))).write(
      OpenPackagesCompanion(
        isFinished: const Value(false),
        finishedAt: const Value(null),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  /// Registra recebimento do CD com data de validade (DV) do fabricante e soma no freezer de destino
  Future<void> receiveFromCd({
    required Product product,
    required String receivedDateIso,
    required String destinationFreezer, // 'padaria', 'branco', 'vidro'
    required int sealedPacksQty,
    String? expiryDateIso,
    String? batchNote,
  }) async {
    if (sealedPacksQty <= 0) return;
    final now = DateTime.now();
    final cleanExpiry = (expiryDateIso == null || expiryDateIso.trim().isEmpty) ? null : expiryDateIso.trim();
    final cleanNote = (batchNote == null || batchNote.trim().isEmpty) ? null : batchNote.trim();

    await db.transaction(() async {
      await db.into(db.cdReceipts).insert(
            CdReceiptsCompanion.insert(
              id: _uuid.v4(),
              productId: product.id,
              receivedDate: receivedDateIso,
              expiryDate: Value(cleanExpiry),
              destinationFreezer: Value(destinationFreezer),
              sealedPacksQty: sealedPacksQty,
              remainingSealedQty: sealedPacksQty,
              batchNote: Value(cleanNote),
              updatedAt: Value(now),
            ),
          );

      await (db.update(db.products)..where((t) => t.id.equals(product.id))).write(
        ProductsCompanion(
          qtyPadariaFechados: Value(
            destinationFreezer == 'padaria' ? product.qtyPadariaFechados + sealedPacksQty : product.qtyPadariaFechados,
          ),
          qtyReservaBranco: Value(
            destinationFreezer == 'branco' ? product.qtyReservaBranco + sealedPacksQty : product.qtyReservaBranco,
          ),
          qtyReservaVidro: Value(
            destinationFreezer == 'vidro' ? product.qtyReservaVidro + sealedPacksQty : product.qtyReservaVidro,
          ),
          isOutOfStock: const Value(false),
          updatedAt: Value(now),
        ),
      );
    });
  }

  /// Cadastra ou edita DV de um lote fechado já existente na Reserva
  Future<void> saveSealedLot({
    String? existingId,
    required Product product,
    required String destinationFreezer, // 'padaria', 'branco', 'vidro'
    required int remainingSealedQty,
    String? receivedDateIso,
    String? expiryDateIso,
    String? batchNote,
    bool addToFreezerCount = false,
  }) async {
    final now = DateTime.now();
    final safeQty = remainingSealedQty.clamp(0, 9999);
    final cleanExpiry = (expiryDateIso == null || expiryDateIso.trim().isEmpty) ? null : expiryDateIso.trim();
    final cleanNote = (batchNote == null || batchNote.trim().isEmpty) ? null : batchNote.trim();
    final effectiveReceived = (receivedDateIso == null || receivedDateIso.trim().isEmpty)
        ? DateFormat('yyyy-MM-dd').format(now)
        : receivedDateIso.trim();

    if (existingId == null) {
      if (addToFreezerCount && safeQty > 0) {
        await receiveFromCd(
          product: product,
          receivedDateIso: effectiveReceived,
          destinationFreezer: destinationFreezer,
          sealedPacksQty: safeQty,
          expiryDateIso: cleanExpiry,
          batchNote: cleanNote,
        );
        return;
      }

      await db.into(db.cdReceipts).insert(
            CdReceiptsCompanion.insert(
              id: _uuid.v4(),
              productId: product.id,
              receivedDate: effectiveReceived,
              expiryDate: Value(cleanExpiry),
              destinationFreezer: Value(destinationFreezer),
              sealedPacksQty: safeQty,
              remainingSealedQty: safeQty,
              batchNote: Value(cleanNote),
              updatedAt: Value(now),
            ),
          );
    } else {
      await (db.update(db.cdReceipts)..where((t) => t.id.equals(existingId))).write(
        CdReceiptsCompanion(
          destinationFreezer: Value(destinationFreezer),
          remainingSealedQty: Value(safeQty),
          expiryDate: Value(cleanExpiry),
          receivedDate: Value(effectiveReceived),
          batchNote: Value(cleanNote),
          updatedAt: Value(now),
        ),
      );
    }
  }

  /// Remove um lote fechado de DV da lista de rastreio
  Future<void> deleteCdReceipt(String receiptId) async {
    await (db.delete(db.cdReceipts)..where((t) => t.id.equals(receiptId))).go();
  }

  /// Cria ou edita produto (Fonte Única da Verdade) e sincroniza itens_produtos.txt
  Future<void> saveProduct({
    String? existingId,
    required String scaleCode,
    required String name,
    required String brand,
    required String category,
    required String subCategory,
    String? postOpenCode,
    required int postOpenValidityDays,
    required int shelfLifeHours,
    required int unitsPerPack,
    required String packagingType,
    required double packagingFraction,
    String? barcode,
    int? bagWeightGrams,
    required bool isActive,
  }) async {
    final now = DateTime.now();
    final cleanPostOpen = (postOpenCode == null || postOpenCode.trim().isEmpty) ? null : postOpenCode.trim();
    final cleanBarcode = (barcode == null || barcode.trim().isEmpty) ? null : barcode.trim();

    if (existingId == null) {
      await db.into(db.products).insert(
            ProductsCompanion.insert(
              id: _uuid.v4(),
              scaleCode: scaleCode.trim(),
              name: name.trim(),
              brand: brand.trim().toUpperCase(),
              category: category,
              subCategory: Value(subCategory.trim()),
              postOpenCode: Value(cleanPostOpen),
              postOpenValidityDays: Value(postOpenValidityDays),
              shelfLifeHours: Value(shelfLifeHours),
              unitsPerPack: Value(unitsPerPack),
              packagingType: packagingType,
              packagingFraction: Value(packagingFraction),
              barcode: Value(cleanBarcode),
              bagWeightGrams: Value(bagWeightGrams),
              isActive: Value(isActive),
              updatedAt: Value(now),
            ),
          );
    } else {
      await (db.update(db.products)..where((t) => t.id.equals(existingId))).write(
        ProductsCompanion(
          scaleCode: Value(scaleCode.trim()),
          name: Value(name.trim()),
          brand: Value(brand.trim().toUpperCase()),
          category: Value(category),
          subCategory: Value(subCategory.trim()),
          postOpenCode: Value(cleanPostOpen),
          postOpenValidityDays: Value(postOpenValidityDays),
          shelfLifeHours: Value(shelfLifeHours),
          unitsPerPack: Value(unitsPerPack),
          packagingType: Value(packagingType),
          packagingFraction: Value(packagingFraction),
          barcode: Value(cleanBarcode),
          bagWeightGrams: Value(bagWeightGrams),
          isActive: Value(isActive),
          updatedAt: Value(now),
        ),
      );
    }

    await fileManager.exportDatabaseToFile();
    ref.invalidate(catalogSummaryProvider);
  }

  /// Define quantidade absoluta de um consumível (usado na janela dedicada de edição)
  Future<void> setConsumableQty(Consumable item, double newSealedQty) async {
    final nextQty = newSealedQty.clamp(0.0, 99999.0);
    await (db.update(db.consumables)..where((t) => t.id.equals(item.id))).write(
      ConsumablesCompanion(
        sealedQty: Value(nextQty),
        updatedAt: Value(DateTime.now()),
      ),
    );
    await fileManager.exportDatabaseToFile();
  }

  /// Ajusta estoque fechado de um consumível (suporta 0.5 para Celofane)
  Future<void> adjustConsumableQty(Consumable item, double delta) async {
    await setConsumableQty(item, item.sealedQty + delta);
  }

  /// Registra abertura de consumível para cálculo de velocidade de consumo (Burn-Rate)
  Future<void> logConsumableOpen(
    Consumable item, {
    required String contentAmount,
    String? notes,
    bool decrementSealed = true,
    DateTime? openedAt,
  }) async {
    final now = DateTime.now();
    await db.transaction(() async {
      await db.into(db.consumableOpenLogs).insert(
            ConsumableOpenLogsCompanion.insert(
              id: _uuid.v4(),
              consumableId: item.id,
              openedAt: openedAt ?? now,
              contentAmount: contentAmount.trim().isEmpty ? '1 ${item.unitLabel}' : contentAmount.trim(),
              notes: Value((notes == null || notes.trim().isEmpty) ? null : notes.trim()),
              updatedAt: Value(now),
            ),
          );
      if (decrementSealed && item.sealedQty >= 1.0) {
        await (db.update(db.consumables)..where((t) => t.id.equals(item.id))).write(
          ConsumablesCompanion(
            sealedQty: Value((item.sealedQty - 1.0).clamp(0.0, 99999.0)),
            updatedAt: Value(now),
          ),
        );
      }
    });
    await fileManager.exportDatabaseToFile();
  }

  /// Cria novo consumível (com barcode opcional) e sincroniza itens_produtos.txt
  Future<Consumable> createConsumable({
    required String name,
    required String category,
    required int priorityTier,
    required double sealedQty,
    required String unitLabel,
    String? postOpenCode,
    int? postOpenValidityDays,
    String? barcode,
  }) async {
    final id = _uuid.v4();
    final now = DateTime.now();
    final cleanBarcode = (barcode == null || barcode.trim().isEmpty) ? null : barcode.trim();
    final cleanPostOpen = (postOpenCode == null || postOpenCode.trim().isEmpty) ? null : postOpenCode.trim();

    await db.into(db.consumables).insert(
          ConsumablesCompanion.insert(
            id: id,
            name: name.trim(),
            category: category,
            priorityTier: Value(priorityTier),
            sealedQty: Value(sealedQty),
            unitLabel: Value(unitLabel.trim().isEmpty ? 'unid' : unitLabel.trim()),
            postOpenCode: Value(cleanPostOpen),
            postOpenValidityDays: Value(postOpenValidityDays),
            barcode: Value(cleanBarcode),
            updatedAt: Value(now),
          ),
        );
    await fileManager.exportDatabaseToFile();
    ref.invalidate(catalogSummaryProvider);
    return (await (db.select(db.consumables)..where((t) => t.id.equals(id))).getSingle());
  }

  /// Atualiza dados de um consumível existente (incluindo código de barras)
  Future<void> updateConsumable({
    required String id,
    required String name,
    required String category,
    required int priorityTier,
    required double sealedQty,
    required String unitLabel,
    String? postOpenCode,
    int? postOpenValidityDays,
    String? barcode,
  }) async {
    final cleanBarcode = (barcode == null || barcode.trim().isEmpty) ? null : barcode.trim();
    final cleanPostOpen = (postOpenCode == null || postOpenCode.trim().isEmpty) ? null : postOpenCode.trim();

    await (db.update(db.consumables)..where((t) => t.id.equals(id))).write(
      ConsumablesCompanion(
        name: Value(name.trim()),
        category: Value(category),
        priorityTier: Value(priorityTier),
        sealedQty: Value(sealedQty.clamp(0.0, 99999.0)),
        unitLabel: Value(unitLabel.trim().isEmpty ? 'unid' : unitLabel.trim()),
        postOpenCode: Value(cleanPostOpen),
        postOpenValidityDays: Value(postOpenValidityDays),
        barcode: Value(cleanBarcode),
        updatedAt: Value(DateTime.now()),
      ),
    );
    await fileManager.exportDatabaseToFile();
    ref.invalidate(catalogSummaryProvider);
  }

  /// Vincula permanentemente um EAN-13 a um consumível existente
  Future<void> linkBarcodeToConsumable(String consumableId, String barcode) async {
    final clean = barcode.trim();
    if (clean.isEmpty) return;
    await (db.update(db.consumables)..where((t) => t.id.equals(consumableId))).write(
      ConsumablesCompanion(
        barcode: Value(clean),
        updatedAt: Value(DateTime.now()),
      ),
    );
    await fileManager.exportDatabaseToFile();
  }
}