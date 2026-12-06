import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../../data/database/app_database.dart';
import '../../data/database/database_provider.dart';
import '../../data/files/item_file_manager.dart';

const _uuid = Uuid();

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

final inventoryServiceProvider = Provider<InventoryService>((ref) {
  final db = ref.watch(appDatabaseProvider);
  final fileManager = ref.watch(itemFileManagerProvider);
  return InventoryService(db, fileManager, ref);
});

/// Lista reativa de produtos com "Pães Franceses" fixado no topo
final productsStreamProvider = StreamProvider<List<Product>>((ref) {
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
final activeOpenPackagesStreamProvider = StreamProvider<List<OpenPackage>>((ref) {
  final db = ref.watch(appDatabaseProvider);
  final query = db.select(db.openPackages)
    ..where((t) => t.isFinished.equals(false))
    ..orderBy([(t) => OrderingTerm.asc(t.expiresAt)]);
  return query.watch();
});

/// Todos os pacotes abertos (ativos + finalizados) para rastreio de defeito de fabricação
final allOpenPackagesStreamProvider = StreamProvider<List<OpenPackage>>((ref) {
  final db = ref.watch(appDatabaseProvider);
  final query = db.select(db.openPackages)
    ..orderBy([
      (t) => OrderingTerm.asc(t.isFinished),
      (t) => OrderingTerm.desc(t.openedAt),
    ]);
  return query.watch();
});

/// Recebimentos do CD (ordenados por FIFO: mais antigo primeiro)
final cdReceiptsStreamProvider = StreamProvider<List<CdReceipt>>((ref) {
  final db = ref.watch(appDatabaseProvider);
  final query = db.select(db.cdReceipts)
    ..orderBy([
      (t) => OrderingTerm.asc(t.receivedDate),
      (t) => OrderingTerm.asc(t.updatedAt),
    ]);
  return query.watch();
});

/// Lista reativa de consumíveis (Embalagens, Preparo, Higienização, Sanitização)
final consumablesStreamProvider = StreamProvider<List<Consumable>>((ref) {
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

  /// Ajusta quantidade de pacotes fechados em qualquer um dos 3 freezers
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
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  /// Registra recebimento de pacotes fechados do CD e soma automaticamente no freezer escolhido
  Future<void> receiveFromCd({
    required Product product,
    required String receivedDateIso,
    required String destinationFreezer, // 'padaria', 'branco', 'vidro'
    required int sealedPacksQty,
    String? batchNote,
  }) async {
    if (sealedPacksQty <= 0) return;
    final now = DateTime.now();

    await db.transaction(() async {
      await db.into(db.cdReceipts).insert(
            CdReceiptsCompanion.insert(
              id: _uuid.v4(),
              productId: product.id,
              receivedDate: receivedDateIso,
              destinationFreezer: Value(destinationFreezer),
              sealedPacksQty: sealedPacksQty,
              remainingSealedQty: sealedPacksQty,
              batchNote: Value((batchNote == null || batchNote.trim().isEmpty) ? null : batchNote.trim()),
              updatedAt: Value(now),
            ),
          );

      await adjustFreezerQty(
        product,
        deltaPadaria: destinationFreezer == 'padaria' ? sealedPacksQty : 0,
        deltaBranco: destinationFreezer == 'branco' ? sealedPacksQty : 0,
        deltaVidro: destinationFreezer == 'vidro' ? sealedPacksQty : 0,
      );
    });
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

  /// Abre 1 pacote fechado no Freezer da Padaria -> registra Pós Aberto + vínculo de rastreio CD
  Future<bool> openPackage(
    Product product, {
    String? cdReceiptId,
    String? cdReceivedDateIso,
  }) async {
    if (product.qtyPadariaFechados <= 0) return false;
    final now = DateTime.now();
    final expires = now.add(Duration(days: product.postOpenValidityDays));

    await db.transaction(() async {
      await (db.update(db.products)..where((t) => t.id.equals(product.id))).write(
        ProductsCompanion(
          qtyPadariaFechados: Value(product.qtyPadariaFechados - 1),
          updatedAt: Value(now),
        ),
      );

      String? resolvedCdDate = cdReceivedDateIso;
      if (cdReceiptId != null) {
        final receipt = await (db.select(db.cdReceipts)..where((t) => t.id.equals(cdReceiptId))).getSingleOrNull();
        if (receipt != null) {
          resolvedCdDate ??= receipt.receivedDate;
          await (db.update(db.cdReceipts)..where((t) => t.id.equals(receipt.id))).write(
            CdReceiptsCompanion(
              remainingSealedQty: Value((receipt.remainingSealedQty - 1).clamp(0, 99999)),
              updatedAt: Value(now),
            ),
          );
        }
      }

      await db.into(db.openPackages).insert(
            OpenPackagesCompanion.insert(
              id: _uuid.v4(),
              productId: product.id,
              openedAt: now,
              expiresAt: expires,
              cdReceiptId: Value(cdReceiptId),
              cdReceivedDate: Value(resolvedCdDate),
              updatedAt: Value(now),
            ),
          );
    });
    return true;
  }

  /// Atualiza ou vincula a data de recebimento do CD em um pacote já aberto
  Future<void> updateOpenPackageCdDate(
    String openPackageId, {
    String? cdReceiptId,
    String? cdReceivedDateIso,
  }) async {
    await (db.update(db.openPackages)..where((t) => t.id.equals(openPackageId))).write(
      OpenPackagesCompanion(
        cdReceiptId: Value(cdReceiptId),
        cdReceivedDate: Value(cdReceivedDateIso),
        updatedAt: Value(DateTime.now()),
      ),
    );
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

  /// Ajusta estoque fechado de um consumível (suporta 0.5 para Celofane)
  Future<void> adjustConsumableQty(Consumable item, double delta) async {
    final nextQty = (item.sealedQty + delta).clamp(0.0, 99999.0);
    await (db.update(db.consumables)..where((t) => t.id.equals(item.id))).write(
      ConsumablesCompanion(
        sealedQty: Value(nextQty),
        updatedAt: Value(DateTime.now()),
      ),
    );
    await fileManager.exportDatabaseToFile();
  }

  /// Registra abertura de consumível para cálculo de velocidade de consumo (Burn-Rate)
  Future<void> logConsumableOpen(
    Consumable item, {
    required String contentAmount,
    String? notes,
    bool decrementSealed = true,
  }) async {
    final now = DateTime.now();
    await db.transaction(() async {
      await db.into(db.consumableOpenLogs).insert(
            ConsumableOpenLogsCompanion.insert(
              id: _uuid.v4(),
              consumableId: item.id,
              openedAt: now,
              contentAmount: contentAmount.trim(),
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

  /// Cria novo consumível e sincroniza itens_produtos.txt
  Future<void> createConsumable({
    required String name,
    required String category,
    required int priorityTier,
    required double sealedQty,
    required String unitLabel,
    String? postOpenCode,
    int? postOpenValidityDays,
  }) async {
    await db.into(db.consumables).insert(
          ConsumablesCompanion.insert(
            id: _uuid.v4(),
            name: name.trim(),
            category: category,
            priorityTier: Value(priorityTier),
            sealedQty: Value(sealedQty),
            unitLabel: Value(unitLabel.trim().isEmpty ? 'unid' : unitLabel.trim()),
            postOpenCode: Value((postOpenCode == null || postOpenCode.trim().isEmpty) ? null : postOpenCode.trim()),
            postOpenValidityDays: Value(postOpenValidityDays),
            updatedAt: Value(DateTime.now()),
          ),
        );
    await fileManager.exportDatabaseToFile();
    ref.invalidate(catalogSummaryProvider);
  }
}