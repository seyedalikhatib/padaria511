import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';
import '../../data/database/app_database.dart';
import '../../data/database/database_provider.dart';
import '../../data/files/item_file_manager.dart';
import 'app_settings_service.dart';
import 'inventory_service.dart';

const _uuid = Uuid();

typedef OpenPackageMap = Map<String, List<OpenPackage>>;

final inventoryAuditServiceProvider = Provider<InventoryAuditService>((ref) {
  final db = ref.watch(appDatabaseProvider);
  final fileManager = ref.watch(itemFileManagerProvider);
  final settings = ref.watch(appSettingsServiceProvider);
  return InventoryAuditService(db, fileManager, settings, ref);
});

/// Histórico completo de divergências registradas na Conferência Semanal
final inventoryAuditsStreamProvider = StreamProvider<List<InventoryAudit>>((ref) {
  final db = ref.watch(appDatabaseProvider);
  final query = db.select(db.inventoryAudits)
    ..orderBy([
      (t) => OrderingTerm.desc(t.auditDate),
      (t) => OrderingTerm.desc(t.createdAt),
    ]);
  return query.watch();
});

/// Helper compartilhado (Windows & Android):
/// 1) Sempre exibe primeiro os itens EM ESTOQUE (fechados > 0 ou abertos > 0 e não Esgotado)
/// 2) Ordena dentro de cada grupo pelo critério escolhido ('closed', 'open' ou 'name')
List<Product> sortProductsInStockFirst(
  List<Product> products,
  OpenPackageMap openByProd, {
  String sortBy = 'closed', // 'closed', 'open', 'name'
  bool ascending = false,
}) {
  final list = [...products];
  list.sort((a, b) {
    final aClosed = a.qtyPadariaFechados + a.qtyReservaBranco + a.qtyReservaVidro;
    final bClosed = b.qtyPadariaFechados + b.qtyReservaBranco + b.qtyReservaVidro;
    final aOpen = (openByProd[a.id] ?? const []).length;
    final bOpen = (openByProd[b.id] ?? const []).length;

    final aHasStock = !a.isOutOfStock && (aClosed > 0 || aOpen > 0);
    final bHasStock = !b.isOutOfStock && (bClosed > 0 || bOpen > 0);

    // Regra absoluta: sempre mostrar o que temos em estoque antes do que acabou
    if (aHasStock != bHasStock) return aHasStock ? -1 : 1;

    // Dentro dos zerados, itens marcados como Esgotado ficam por último
    if (!aHasStock && a.isOutOfStock != b.isOutOfStock) {
      return a.isOutOfStock ? 1 : -1;
    }

    int cmp = 0;
    if (sortBy == 'closed') {
      cmp = ascending ? aClosed.compareTo(bClosed) : bClosed.compareTo(aClosed);
      if (cmp == 0) cmp = bOpen.compareTo(aOpen);
    } else if (sortBy == 'open') {
      cmp = ascending ? aOpen.compareTo(bOpen) : bOpen.compareTo(aOpen);
      if (cmp == 0) cmp = bClosed.compareTo(aClosed);
    } else {
      cmp = ascending
          ? a.name.toLowerCase().compareTo(b.name.toLowerCase())
          : b.name.toLowerCase().compareTo(a.name.toLowerCase());
    }

    if (cmp != 0) return cmp;
    final nameCmp = a.name.toLowerCase().compareTo(b.name.toLowerCase());
    if (nameCmp != 0) return nameCmp;
    return a.brand.compareTo(b.brand);
  });
  return list;
}

class InventoryAuditService {
  final AppDatabase db;
  final ItemFileManager fileManager;
  final AppSettingsService settings;
  final Ref ref;

  InventoryAuditService(this.db, this.fileManager, this.settings, this.ref);

  String _todayIso() => DateFormat('yyyy-MM-dd').format(DateTime.now());

  /// Marca ou desmarca um produto como Esgotado:
  /// - Ao marcar Esgotado: zera os 3 freezers, finaliza pacotes abertos ativos e oculta na Fornada
  /// - Ao desmarcar: libera novamente na Fornada
  Future<void> markProductOutOfStock(Product product, {required bool outOfStock}) async {
    final now = DateTime.now();
    await db.transaction(() async {
      if (outOfStock) {
        await (db.update(db.products)..where((t) => t.id.equals(product.id))).write(
          ProductsCompanion(
            qtyPadariaFechados: const Value(0),
            qtyReservaBranco: const Value(0),
            qtyReservaVidro: const Value(0),
            isOutOfStock: const Value(true),
            updatedAt: Value(now),
          ),
        );
        await (db.update(db.openPackages)
              ..where((t) => t.productId.equals(product.id) & t.isFinished.equals(false)))
            .write(
          OpenPackagesCompanion(
            isFinished: const Value(true),
            finishedAt: Value(now),
            updatedAt: Value(now),
          ),
        );
      } else {
        await (db.update(db.products)..where((t) => t.id.equals(product.id))).write(
          ProductsCompanion(
            isOutOfStock: const Value(false),
            updatedAt: Value(now),
          ),
        );
      }
    });
    await fileManager.exportDatabaseToFile();
  }

  /// Limpa automaticamente a marcação Esgotado sempre que o estoque ficar > 0
  Future<void> syncOutOfStockFlagAfterRestock(String productId) async {
    final prod = await (db.select(db.products)..where((t) => t.id.equals(productId))).getSingleOrNull();
    if (prod == null) return;
    final total = prod.qtyPadariaFechados + prod.qtyReservaBranco + prod.qtyReservaVidro;
    if (total > 0 && prod.isOutOfStock) {
      await (db.update(db.products)..where((t) => t.id.equals(productId))).write(
        ProductsCompanion(
          isOutOfStock: const Value(false),
          updatedAt: Value(DateTime.now()),
        ),
      );
    }
  }

  /// Aplica contagem real da Conferência Semanal para um Produto (3 freezers) e registra divergência
  Future<double> applyProductAuditCount({
    required Product product,
    required int newPadaria,
    required int newBranco,
    required int newVidro,
    String? notes,
  }) async {
    final safePad = newPadaria.clamp(0, 9999);
    final safeBra = newBranco.clamp(0, 9999);
    final safeVid = newVidro.clamp(0, 9999);
    final prevTotal = (product.qtyPadariaFechados + product.qtyReservaBranco + product.qtyReservaVidro).toDouble();
    final nextTotal = (safePad + safeBra + safeVid).toDouble();
    final diff = nextTotal - prevTotal;
    final now = DateTime.now();
    final cleanNote = (notes == null || notes.trim().isEmpty) ? null : notes.trim();

    await db.transaction(() async {
      await (db.update(db.products)..where((t) => t.id.equals(product.id))).write(
        ProductsCompanion(
          qtyPadariaFechados: Value(safePad),
          qtyReservaBranco: Value(safeBra),
          qtyReservaVidro: Value(safeVid),
          isOutOfStock: Value(nextTotal == 0 ? product.isOutOfStock : false),
          updatedAt: Value(now),
        ),
      );

      if (diff != 0 || cleanNote != null) {
        await db.into(db.inventoryAudits).insert(
              InventoryAuditsCompanion.insert(
                id: _uuid.v4(),
                auditDate: _todayIso(),
                itemType: 'product',
                itemId: product.id,
                itemName: '${product.scaleCode} | ${product.name} (${product.brand})',
                previousQty: prevTotal,
                countedQty: nextTotal,
                differenceQty: diff,
                notes: Value(cleanNote),
                createdAt: Value(now),
                updatedAt: Value(now),
              ),
            );
      }
    });

    await fileManager.exportDatabaseToFile();
    return diff;
  }

  /// Aplica contagem real da Conferência Semanal para um Consumível e registra divergência
  Future<double> applyConsumableAuditCount({
    required Consumable consumable,
    required double newSealedQty,
    String? notes,
  }) async {
    final safeQty = newSealedQty.clamp(0.0, 99999.0);
    final prevQty = consumable.sealedQty;
    final diff = safeQty - prevQty;
    final now = DateTime.now();
    final cleanNote = (notes == null || notes.trim().isEmpty) ? null : notes.trim();

    await db.transaction(() async {
      await (db.update(db.consumables)..where((t) => t.id.equals(consumable.id))).write(
        ConsumablesCompanion(
          sealedQty: Value(safeQty),
          updatedAt: Value(now),
        ),
      );

      if (diff.abs() > 0.001 || cleanNote != null) {
        await db.into(db.inventoryAudits).insert(
              InventoryAuditsCompanion.insert(
                id: _uuid.v4(),
                auditDate: _todayIso(),
                itemType: 'consumable',
                itemId: consumable.id,
                itemName: consumable.name,
                previousQty: prevQty,
                countedQty: safeQty,
                differenceQty: diff,
                notes: Value(cleanNote),
                createdAt: Value(now),
                updatedAt: Value(now),
              ),
            );
      }
    });

    await fileManager.exportDatabaseToFile();
    return diff;
  }

  /// Conclui a Conferência Semanal e limpa o lembrete até a próxima semana
  Future<void> completeWeeklyAuditSession() async {
    await settings.markWeeklyAuditCompleted(dateIso: _todayIso());
  }

  Future<void> deleteAuditLog(String id) async {
    await (db.delete(db.inventoryAudits)..where((t) => t.id.equals(id))).go();
  }

  /// Vincula permanentemente um código de barras (EAN-13) a um Produto Assado existente
  Future<void> linkBarcodeToBakedProduct(String productId, String barcode) async {
    final clean = barcode.trim();
    if (clean.isEmpty) return;
    await (db.update(db.products)..where((t) => t.id.equals(productId))).write(
      ProductsCompanion(
        barcode: Value(clean),
        updatedAt: Value(DateTime.now()),
      ),
    );
    await fileManager.exportDatabaseToFile();
  }

  /// Cria ou edita Produto Assado (usado no Android e Windows — sincroniza 2-vias via Drive e .txt)
  Future<void> saveProductUnified({
    String? existingId,
    required String scaleCode,
    required String name,
    required String brand,
    required String category,
    String subCategory = '',
    String? postOpenCode,
    int postOpenValidityDays = 15,
    int shelfLifeHours = 24,
    int unitsPerPack = 1,
    String packagingType = 'salgados',
    double packagingFraction = 1.0,
    String? barcode,
    bool isActive = true,
  }) async {
    final service = ref.read(inventoryServiceProvider);
    await service.saveProduct(
      existingId: existingId,
      scaleCode: scaleCode,
      name: name,
      brand: brand,
      category: category,
      subCategory: subCategory,
      postOpenCode: postOpenCode,
      postOpenValidityDays: postOpenValidityDays,
      shelfLifeHours: shelfLifeHours,
      unitsPerPack: unitsPerPack,
      packagingType: packagingType,
      packagingFraction: packagingFraction,
      barcode: barcode,
      isActive: isActive,
    );
  }
}