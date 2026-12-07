import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';
import '../../data/database/app_database.dart';
import '../../data/database/database_provider.dart';

const _uuid = Uuid();

const String kIndustrialStatusAtivo = 'ativo';
const String kIndustrialStatusReduzido = 'reduzido';
const String kIndustrialStatusRetirado = 'retirado';

final industrialBreadServiceProvider = Provider<IndustrialBreadService>((ref) {
  final db = ref.watch(appDatabaseProvider);
  return IndustrialBreadService(db);
});

/// Catálogo permanente de Pães Industriais ordenado por Marca -> Nome
final industrialCatalogStreamProvider = StreamProvider<List<IndustrialCatalogItem>>((ref) {
  final db = ref.watch(appDatabaseProvider);
  final query = db.select(db.industrialCatalog)
    ..where((t) => t.isActive.equals(true))
    ..orderBy([
      (t) => OrderingTerm.asc(t.brand),
      (t) => OrderingTerm.asc(t.name),
    ]);
  return query.watch();
});

/// Lista de marcas cadastradas (ordenada A-Z)
final industrialBrandsProvider = Provider<List<String>>((ref) {
  final catalog = ref.watch(industrialCatalogStreamProvider).valueOrNull ?? [];
  final breads = ref.watch(industrialBreadsStreamProvider).valueOrNull ?? [];
  final brands = <String>{};
  for (final c in catalog) {
    if (c.brand.trim().isNotEmpty) brands.add(c.brand.trim().toUpperCase());
  }
  for (final b in breads) {
    if (b.brand.trim().isNotEmpty) brands.add(b.brand.trim().toUpperCase());
  }
  final sorted = brands.toList()..sort();
  return sorted;
});

/// Lotes de Pães Industriais na prateleira ordenados pela Data de Validade (DV) mais próxima
final industrialBreadsStreamProvider = StreamProvider<List<IndustrialBread>>((ref) {
  final db = ref.watch(appDatabaseProvider);
  final query = db.select(db.industrialBreads)
    ..orderBy([
      (t) => OrderingTerm.asc(t.expiryDate),
      (t) => OrderingTerm.asc(t.name),
    ]);
  return query.watch();
});

class IndustrialBreadService {
  final AppDatabase db;

  IndustrialBreadService(this.db);

  String _todayIso() => DateFormat('yyyy-MM-dd').format(DateTime.now());

  /// Busca produto no catálogo industrial pelo código de barras (EAN)
  Future<IndustrialCatalogItem?> findCatalogByBarcode(String barcode) async {
    final clean = barcode.trim();
    if (clean.isEmpty) return null;
    final rows = await (db.select(db.industrialCatalog)
          ..where((t) => t.barcode.equals(clean) & t.isActive.equals(true)))
        .get();
    return rows.isEmpty ? null : rows.first;
  }

  /// Cria ou edita um produto permanente no Catálogo Industrial (e propaga nome/marca/EAN aos lotes)
  Future<IndustrialCatalogItem> saveCatalogItem({
    String? existingId,
    required String name,
    required String brand,
    String barcode = '',
  }) async {
    final now = DateTime.now();
    final cleanName = name.trim();
    final cleanBrand = brand.trim().toUpperCase();
    final cleanBarcode = barcode.trim();

    if (existingId == null) {
      // Evita duplicar se já existir mesmo EAN ou mesma Marca + Nome
      final all = await db.select(db.industrialCatalog).get();
      for (final c in all) {
        final sameEan = cleanBarcode.isNotEmpty && c.barcode.trim() == cleanBarcode;
        final sameIdentity = c.brand.trim().toUpperCase() == cleanBrand &&
            c.name.trim().toLowerCase() == cleanName.toLowerCase();
        if (sameEan || sameIdentity) {
          await (db.update(db.industrialCatalog)..where((t) => t.id.equals(c.id))).write(
            IndustrialCatalogCompanion(
              name: Value(cleanName),
              brand: Value(cleanBrand),
              barcode: Value(cleanBarcode.isNotEmpty ? cleanBarcode : c.barcode),
              isActive: const Value(true),
              updatedAt: Value(now),
            ),
          );
          return (await (db.select(db.industrialCatalog)..where((t) => t.id.equals(c.id))).getSingle());
        }
      }

      final id = _uuid.v4();
      await db.into(db.industrialCatalog).insert(
            IndustrialCatalogCompanion.insert(
              id: id,
              barcode: Value(cleanBarcode),
              name: cleanName,
              brand: Value(cleanBrand),
              isActive: const Value(true),
              updatedAt: Value(now),
            ),
          );
      return (await (db.select(db.industrialCatalog)..where((t) => t.id.equals(id))).getSingle());
    } else {
      await db.transaction(() async {
        await (db.update(db.industrialCatalog)..where((t) => t.id.equals(existingId))).write(
          IndustrialCatalogCompanion(
            barcode: Value(cleanBarcode),
            name: Value(cleanName),
            brand: Value(cleanBrand),
            isActive: const Value(true),
            updatedAt: Value(now),
          ),
        );
        // Propaga atualização de identidade para os lotes vinculados
        await (db.update(db.industrialBreads)..where((t) => t.catalogId.equals(existingId))).write(
          IndustrialBreadsCompanion(
            barcode: Value(cleanBarcode),
            name: Value(cleanName),
            brand: Value(cleanBrand),
            updatedAt: Value(now),
          ),
        );
      });
      return (await (db.select(db.industrialCatalog)..where((t) => t.id.equals(existingId))).getSingle());
    }
  }

  /// Vincula ou atualiza o código de barras (EAN) em um item existente do catálogo industrial
  Future<void> linkBarcodeToCatalogItem(String catalogId, String barcode) async {
    final clean = barcode.trim();
    if (clean.isEmpty) return;
    final now = DateTime.now();
    await db.transaction(() async {
      await (db.update(db.industrialCatalog)..where((t) => t.id.equals(catalogId))).write(
        IndustrialCatalogCompanion(
          barcode: Value(clean),
          updatedAt: Value(now),
        ),
      );
      await (db.update(db.industrialBreads)..where((t) => t.catalogId.equals(catalogId))).write(
        IndustrialBreadsCompanion(
          barcode: Value(clean),
          updatedAt: Value(now),
        ),
      );
    });
  }

  /// Desativa (arquiva) um produto do catálogo sem apagar histórico de lotes
  Future<void> deleteCatalogItem(String id) async {
    await (db.update(db.industrialCatalog)..where((t) => t.id.equals(id))).write(
      IndustrialCatalogCompanion(
        isActive: const Value(false),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  /// Verifica se já existe um lote ativo (não retirado) do mesmo produto com a mesma DV
  Future<IndustrialBread?> findDuplicateActiveBatch({
    String? catalogId,
    required String name,
    required String brand,
    required String expiryDateIso,
    String? excludeBatchId,
  }) async {
    final cleanBrand = brand.trim().toUpperCase();
    final cleanName = name.trim().toLowerCase();
    final rows = await (db.select(db.industrialBreads)
          ..where((t) =>
              t.expiryDate.equals(expiryDateIso) &
              t.status.isNotValue(kIndustrialStatusRetirado)))
        .get();

    for (final b in rows) {
      if (excludeBatchId != null && b.id == excludeBatchId) continue;
      final sameCatalog = catalogId != null && catalogId.isNotEmpty && b.catalogId == catalogId;
      final sameNameBrand =
          b.brand.trim().toUpperCase() == cleanBrand && b.name.trim().toLowerCase() == cleanName;
      if (sameCatalog || sameNameBrand) {
        return b;
      }
    }
    return null;
  }

  /// Salva um lote de Pão Industrial (com garantia de vínculo ao Catálogo e suporte a mesclagem de DV duplicada)
  Future<void> saveBatch({
    String? existingBatchId,
    IndustrialCatalogItem? catalogItem,
    required String barcode,
    required String name,
    required String brand,
    required int quantity,
    required String expiryDateIso,
    String status = kIndustrialStatusAtivo,
    bool mergeIntoExistingSameDv = false,
  }) async {
    final now = DateTime.now();
    final safeQty = quantity.clamp(0, 9999);

    // Garante que o produto exista no Catálogo permanente
    final cat = catalogItem ??
        await saveCatalogItem(
          name: name,
          brand: brand,
          barcode: barcode,
        );

    if (existingBatchId == null && mergeIntoExistingSameDv) {
      final dup = await findDuplicateActiveBatch(
        catalogId: cat.id,
        name: cat.name,
        brand: cat.brand,
        expiryDateIso: expiryDateIso,
      );
      if (dup != null) {
        await (db.update(db.industrialBreads)..where((t) => t.id.equals(dup.id))).write(
          IndustrialBreadsCompanion(
            quantity: Value((dup.quantity + safeQty).clamp(0, 9999)),
            initialQty: Value(((dup.initialQty ?? dup.quantity) + safeQty).clamp(0, 9999)),
            updatedAt: Value(now),
          ),
        );
        return;
      }
    }

    if (existingBatchId == null) {
      await db.into(db.industrialBreads).insert(
            IndustrialBreadsCompanion.insert(
              id: _uuid.v4(),
              catalogId: Value(cat.id),
              barcode: cat.barcode,
              name: cat.name,
              brand: Value(cat.brand),
              quantity: safeQty,
              initialQty: Value(safeQty),
              expiryDate: expiryDateIso,
              status: Value(status),
              reducedAt: Value(status == kIndustrialStatusReduzido ? _todayIso() : null),
              updatedAt: Value(now),
            ),
          );
    } else {
      await (db.update(db.industrialBreads)..where((t) => t.id.equals(existingBatchId))).write(
        IndustrialBreadsCompanion(
          catalogId: Value(cat.id),
          barcode: Value(cat.barcode),
          name: Value(cat.name),
          brand: Value(cat.brand),
          quantity: Value(safeQty),
          expiryDate: Value(expiryDateIso),
          status: Value(status),
          reducedAt: status == kIndustrialStatusReduzido ? Value(_todayIso()) : const Value.absent(),
          updatedAt: Value(now),
        ),
      );
    }
  }

  /// Wrapper compatível com v1.0.0 (usado pelo Leitor de Etiquetas Windows)
  Future<void> saveBread({
    String? existingId,
    required String barcode,
    required String name,
    required String brand,
    required int quantity,
    required String expiryDateIso,
    String status = kIndustrialStatusAtivo,
  }) {
    return saveBatch(
      existingBatchId: existingId,
      barcode: barcode,
      name: name,
      brand: brand,
      quantity: quantity,
      expiryDateIso: expiryDateIso,
      status: status,
      mergeIntoExistingSameDv: existingId == null,
    );
  }

  /// Ajusta quantidade na prateleira (+/-)
  Future<void> adjustQuantity(IndustrialBread item, int delta) async {
    final nextQty = (item.quantity + delta).clamp(0, 9999);
    await (db.update(db.industrialBreads)..where((t) => t.id.equals(item.id))).write(
      IndustrialBreadsCompanion(
        quantity: Value(nextQty),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  /// Atualiza status: 'ativo', 'reduzido' (salva reducedAt para Taxa de Resgate) ou 'retirado'
  Future<void> updateStatus(IndustrialBread item, String newStatus) async {
    await (db.update(db.industrialBreads)..where((t) => t.id.equals(item.id))).write(
      IndustrialBreadsCompanion(
        status: Value(newStatus),
        reducedAt: newStatus == kIndustrialStatusReduzido
            ? Value(item.reducedAt ?? _todayIso())
            : const Value.absent(),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  /// Exclui um lote de Pão Industrial
  Future<void> deleteBread(String id) async {
    await (db.delete(db.industrialBreads)..where((t) => t.id.equals(id))).go();
  }
}