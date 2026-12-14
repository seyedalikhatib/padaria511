import 'dart:io';
import 'dart:math' as math;
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

part 'app_database.g.dart';

const int _kCurrentSchemaVersion = 9;

/// 1. Catálogo de Produtos da Padaria (Single Source of Truth no Inventário)
class Products extends Table {
  TextColumn get id => text()(); // ID determinístico ou UUID
  TextColumn get scaleCode => text()(); // Código Balança (ex: 412360)
  TextColumn get name => text()();
  TextColumn get brand => text()();
  TextColumn get category => text()(); // Pães Franceses, Pão de Queijo, Baguetes, etc.
  TextColumn get subCategory => text().withDefault(const Constant(''))();
  TextColumn get postOpenCode => text().nullable()(); // Código Pós Aberto
  IntColumn get postOpenValidityDays => integer().withDefault(const Constant(15))();
  IntColumn get shelfLifeHours => integer().withDefault(const Constant(24))(); // 24, 48, 72, 96
  IntColumn get unitsPerPack => integer().withDefault(const Constant(1))();
  TextColumn get packagingType => text()(); // pao_frances, salgados, celofane, donuts, bolo
  RealColumn get packagingFraction => real().withDefault(const Constant(1.0))(); // 0.5 ou 1.0
  TextColumn get barcode => text().nullable()(); // EAN-13 para itens de unidade fixa
  IntColumn get bagWeightGrams => integer().nullable()(); // Peso do pacote fechado (previsão)

  // Instruções de Assamento & Preparo
  TextColumn get bakingGroup => text().nullable()(); // 1, 2, 2b, 3, 4, 5, 6
  IntColumn get thawMinutes => integer().withDefault(const Constant(0))();
  IntColumn get bakeMinutes => integer().withDefault(const Constant(0))();
  IntColumn get bakeTempC => integer().withDefault(const Constant(180))();
  IntColumn get steamCount => integer().withDefault(const Constant(0))();
  IntColumn get coolingMinutes => integer().withDefault(const Constant(15))();
  IntColumn get packMinutes => integer().withDefault(const Constant(1))();

  // Estoque nos 3 Freezers (Pacotes Fechados)
  IntColumn get qtyPadariaFechados => integer().withDefault(const Constant(0))();
  IntColumn get qtyReservaBranco => integer().withDefault(const Constant(0))();
  IntColumn get qtyReservaVidro => integer().withDefault(const Constant(0))();

  BoolColumn get isActive => boolean().withDefault(const Constant(true))();
  BoolColumn get isOutOfStock => boolean().withDefault(const Constant(false))(); // v7: Esgotado
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};
}

/// 2. Recebimentos & Lotes Fechados nos Freezers (CD / Reserva Branco / Reserva Vidro — com DV do fabricante)
class CdReceipts extends Table {
  TextColumn get id => text()(); // UUID
  TextColumn get productId => text().references(Products, #id)();
  TextColumn get receivedDate => text()(); // YYYY-MM-DD
  TextColumn get expiryDate => text().nullable()(); // v8: DV do fabricante (YYYY-MM-DD) para PVPS / FEFO
  TextColumn get destinationFreezer => text().withDefault(const Constant('branco'))(); // padaria, branco, vidro
  IntColumn get sealedPacksQty => integer()();
  IntColumn get remainingSealedQty => integer()();
  TextColumn get batchNote => text().nullable()();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};
}

/// 3. Pacotes Abertos no Freezer da Padaria (Controle Pós-Aberto + Rastreio CD)
class OpenPackages extends Table {
  TextColumn get id => text()(); // UUID
  TextColumn get productId => text().references(Products, #id)();
  DateTimeColumn get openedAt => dateTime()();
  DateTimeColumn get expiresAt => dateTime()();
  TextColumn get cdReceiptId => text().nullable()();
  TextColumn get cdReceivedDate => text().nullable()();
  BoolColumn get isFinished => boolean().withDefault(const Constant(false))();
  DateTimeColumn get finishedAt => dateTime().nullable()();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};
}

/// 4. Consumíveis (Embalagens, Preparo, Higienização, Sanitização)
class Consumables extends Table {
  TextColumn get id => text()(); // ID determinístico ou UUID
  TextColumn get name => text()();
  TextColumn get category => text()(); // Embalagens, Preparo, Higienização, Sanitização
  IntColumn get priorityTier => integer().withDefault(const Constant(2))(); // 1 ou 2
  RealColumn get sealedQty => real().withDefault(const Constant(0.0))(); // double p/ 0.5 celofane
  TextColumn get unitLabel => text().withDefault(const Constant('unid'))();
  TextColumn get postOpenCode => text().nullable()(); // ex: 33482 (Óleo de Soja)
  IntColumn get postOpenValidityDays => integer().nullable()(); // ex: 30 dias
  TextColumn get barcode => text().nullable()(); // v8: EAN-13
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};
}

/// 5. Registro de Abertura de Consumíveis (Velocidade de Consumo / Burn Rate)
class ConsumableOpenLogs extends Table {
  TextColumn get id => text()(); // UUID
  TextColumn get consumableId => text().references(Consumables, #id)();
  DateTimeColumn get openedAt => dateTime()();
  TextColumn get contentAmount => text()(); // ex: "5L", "1 L", "100 unid"
  TextColumn get notes => text().nullable()();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};
}

/// 6. Sessões de Assamento (Agrupamento Silencioso de 2 Horas)
class BakingSessions extends Table {
  TextColumn get id => text()(); // UUID
  TextColumn get sessionDate => text()(); // YYYY-MM-DD
  DateTimeColumn get startedAt => dateTime()();
  IntColumn get sessionNumber => integer()(); // 1, 2, 3...
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};
}

/// 7. Registros de Fornada (v6: adiciona unitsPerPack para Pão Francês 2 vs 3 un./embalagem)
class FornadaEntries extends Table {
  TextColumn get id => text()(); // UUID
  TextColumn get sessionId => text().references(BakingSessions, #id)();
  TextColumn get productId => text().references(Products, #id)();
  IntColumn get retailPacksQty => integer()(); // Pacotes colocados na vitrine
  IntColumn get bandejasQty => integer().withDefault(const Constant(0))(); // Limite forno: 4 bandejas
  IntColumn get unitsPerPack => integer().nullable()(); // null = padrão do produto (PF: 2 ou 3)
  TextColumn get entryDate => text()(); // YYYY-MM-DD
  BoolColumn get isPromo => boolean().withDefault(const Constant(false))();
  TextColumn get promoType => text().withDefault(const Constant('normal'))();
  TextColumn get shiftTag => text().withDefault(const Constant('manha'))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};
}

/// 8. Registros de Perda (Padaria Fp — Assados)
class PerdaEntries extends Table {
  TextColumn get id => text()(); // UUID
  TextColumn get productId => text().references(Products, #id)();
  TextColumn get originDate => text()(); // Data da Fornada (Vencida) ou Data da Causa
  TextColumn get loggedDate => text()(); // Data do registro/descarte (YYYY-MM-DD)
  TextColumn get causeDate => text().nullable()();
  TextColumn get openPackageId => text().nullable()();
  IntColumn get retailPacksQty => integer()();
  IntColumn get unitsPerPack => integer().nullable()();
  TextColumn get cause => text().withDefault(const Constant('Vencida'))();
  TextColumn get notes => text().nullable()();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};
}

/// 9. Catálogo Permanente de Pães Industriais
@DataClassName('IndustrialCatalogItem')
class IndustrialCatalog extends Table {
  TextColumn get id => text()(); // UUID
  TextColumn get barcode => text().withDefault(const Constant(''))(); // EAN-13
  TextColumn get name => text()();
  TextColumn get brand => text().withDefault(const Constant(''))();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};
}

/// 10. Lotes de Pães Industriais (v9: Recebimento Caminhão vs Prateleira Inicial + Pipeline 4 Etapas + Check-in)
class IndustrialBreads extends Table {
  TextColumn get id => text()(); // UUID
  TextColumn get catalogId => text().nullable()();
  TextColumn get barcode => text()();
  TextColumn get name => text()();
  TextColumn get brand => text().withDefault(const Constant(''))();
  IntColumn get quantity => integer()(); // Qtd atual restante na prateleira/carrinho
  IntColumn get initialQty => integer().nullable()(); // Compatibilidade v4..v8
  TextColumn get expiryDate => text()(); // DV: YYYY-MM-DD
  TextColumn get status => text().withDefault(const Constant('ativo'))();
  TextColumn get reducedAt => text().nullable()();

  // v9: Origem do lote, recebimento do CD, check-ins não-destrutivos e fechamento 48h
  TextColumn get batchOrigin =>
      text().withDefault(const Constant('prateleira_inicial'))(); // 'recebimento' ou 'prateleira_inicial'
  TextColumn get receivedDate => text().nullable()(); // YYYY-MM-DD (Dia Zero do produto industrial)
  IntColumn get receivedQty => integer().nullable()(); // Qtd original do caminhão (denominador imutável)
  IntColumn get lastCountedQty => integer().nullable()(); // Última contagem na prateleira (Perto de Vencimento)
  DateTimeColumn get lastCountedAt => dateTime().nullable()();
  IntColumn get discountEntryQty => integer().nullable()(); // Qtd ao entrar no carrinho/desconto
  DateTimeColumn get closedAt => dateTime().nullable()();
  BoolColumn get autoClosed => boolean().withDefault(const Constant(false))();

  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};
}

/// 11. Tarefas de Limpeza (POP-14 Adaptado Loja 511)
class CleaningTasks extends Table {
  TextColumn get id => text()(); // ID determinístico ou UUID
  TextColumn get equipment => text()();
  TextColumn get frequency => text()(); // diaria, semanal, quinzenal, mensal
  TextColumn get triggerTime => text()();
  TextColumn get toolsAndChemicals => text()();
  TextColumn get procedureText => text()();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};
}

/// 12. Histórico de Limpeza (Auditoria PDF)
class CleaningLogs extends Table {
  TextColumn get id => text()(); // UUID
  TextColumn get taskId => text().references(CleaningTasks, #id)();
  TextColumn get scheduledDate => text()(); // YYYY-MM-DD
  TextColumn get status => text()(); // concluido, atrasado, folga
  TextColumn get delayNote => text().nullable()();
  DateTimeColumn get loggedAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};
}

/// 13. Alertas e Pipeline de Pedidos (com justificativa de resolução)
class StockAlerts extends Table {
  TextColumn get id => text()(); // UUID
  TextColumn get itemId => text()();
  TextColumn get itemType => text()(); // product, consumable, industrial, oil_wash
  TextColumn get status => text().withDefault(const Constant('aviso'))(); // aviso, pedido, resolvido
  RealColumn get daysRemainingEst => real().nullable()();
  TextColumn get message => text()();
  TextColumn get resolutionReason => text().nullable()();
  DateTimeColumn get resolvedAt => dateTime().nullable()();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};
}

/// 14. Diário da Padaria — Contexto Diário (v9: adiciona Evento na Igreja e Calor Intenso)
@DataClassName('DailyContext')
class DailyContexts extends Table {
  TextColumn get id => text()(); // YYYY-MM-DD
  TextColumn get dateIso => text()(); // YYYY-MM-DD
  TextColumn get weather => text().withDefault(const Constant('normal'))();
  BoolColumn get eveningSupervisorDiscount => boolean().withDefault(const Constant(false))();
  BoolColumn get isChurchEvent => boolean().withDefault(const Constant(false))(); // v9: Evento na Igreja
  BoolColumn get isAnomaly => boolean().withDefault(const Constant(false))();
  TextColumn get anomalyReason => text().nullable()();
  TextColumn get labNote => text().nullable()();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};
}

/// 15. Registros de Perda — Pães Industriais (v7: conta separada da Padaria Fp)
@DataClassName('IndustrialPerdaEntry')
class IndustrialPerdaEntries extends Table {
  TextColumn get id => text()(); // UUID
  TextColumn get catalogId => text().nullable()();
  TextColumn get breadBatchId => text().nullable()();
  TextColumn get barcode => text().withDefault(const Constant(''))();
  TextColumn get name => text()();
  TextColumn get brand => text().withDefault(const Constant(''))();
  IntColumn get quantity => integer()();
  TextColumn get cause => text().withDefault(const Constant('Vencido na prateleira'))();
  TextColumn get expiryDate => text().nullable()(); // DV: YYYY-MM-DD
  TextColumn get loggedDate => text()(); // YYYY-MM-DD
  TextColumn get notes => text().nullable()();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};
}

/// 16. Conferência Semanal de Inventário — Log de Diferenças (v7)
@DataClassName('InventoryAudit')
class InventoryAudits extends Table {
  TextColumn get id => text()(); // UUID
  TextColumn get auditDate => text()(); // YYYY-MM-DD
  TextColumn get itemType => text()(); // 'product' ou 'consumable'
  TextColumn get itemId => text()();
  TextColumn get itemName => text()();
  RealColumn get previousQty => real()();
  RealColumn get countedQty => real()();
  RealColumn get differenceQty => real()(); // countedQty - previousQty
  TextColumn get notes => text().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};
}

/// 17. Configurações & Feature Flags do App (v7)
@DataClassName('AppSetting')
class AppSettings extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {key};
}

/// 18. Consumo de Pacotes Fechados de Freezer (v9: Rendimento empírico por Pacote Reserva)
@DataClassName('FreezerBagConsumptionLog')
class FreezerBagConsumptionLogs extends Table {
  TextColumn get id => text()(); // UUID
  TextColumn get productId => text().references(Products, #id)();
  TextColumn get sourceFreezer => text().withDefault(const Constant('padaria'))(); // padaria, branco, vidro
  IntColumn get bagsConsumed => integer()(); // Pacotes fechados consumidos (>= 1)
  TextColumn get reason => text().withDefault(const Constant('abrir_pacote'))(); // abrir_pacote, ajuste_saida
  TextColumn get consumedDate => text()(); // YYYY-MM-DD
  TextColumn get openPackageId => text().nullable()(); // Vínculo para Undo (30s)
  TextColumn get cdReceiptId => text().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};
}

@DriftDatabase(tables: [
  Products,
  CdReceipts,
  OpenPackages,
  Consumables,
  ConsumableOpenLogs,
  BakingSessions,
  FornadaEntries,
  PerdaEntries,
  IndustrialCatalog,
  IndustrialBreads,
  CleaningTasks,
  CleaningLogs,
  StockAlerts,
  DailyContexts,
  IndustrialPerdaEntries,
  InventoryAudits,
  AppSettings,
  FreezerBagConsumptionLogs,
])
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());

  @override
  int get schemaVersion => _kCurrentSchemaVersion;

  Future<void> _addColumnIfMissing(
    Migrator m,
    TableInfo<Table, dynamic> table,
    GeneratedColumn column,
  ) async {
    final rows = await customSelect('PRAGMA table_info("${table.actualTableName}")').get();
    final exists = rows.any((row) => row.read<String>('name') == column.name);
    if (!exists) {
      await m.addColumn(table, column);
    }
  }

  /// Remove duplicatas idênticas de Products, Consumables, CleaningTasks e StockAlerts abertos,
  /// remapeando todas as chaves estrangeiras com zero perda de histórico ou estoque.
  Future<int> deduplicateCatalog() async {
    int removed = 0;

    await transaction(() async {
      // 1. Deduplicar Products por (scaleCode + name + brand)
      final allProducts = await select(products).get();
      if (allProducts.length > 1) {
        final fornadas = await select(fornadaEntries).get();
        final perdas = await select(perdaEntries).get();
        final receipts = await select(cdReceipts).get();
        final opens = await select(openPackages).get();
        final bagLogs = await select(freezerBagConsumptionLogs).get();

        final refCounts = <String, int>{};
        for (final f in fornadas) {
          refCounts[f.productId] = (refCounts[f.productId] ?? 0) + 1;
        }
        for (final r in perdas) {
          refCounts[r.productId] = (refCounts[r.productId] ?? 0) + 1;
        }
        for (final c in receipts) {
          refCounts[c.productId] = (refCounts[c.productId] ?? 0) + 1;
        }
        for (final o in opens) {
          refCounts[o.productId] = (refCounts[o.productId] ?? 0) + 1;
        }
        for (final b in bagLogs) {
          refCounts[b.productId] = (refCounts[b.productId] ?? 0) + 1;
        }

        final grouped = <String, List<Product>>{};
        for (final prod in allProducts) {
          final key =
              '${prod.scaleCode.trim()}|${prod.name.trim().toLowerCase()}|${prod.brand.trim().toUpperCase()}';
          grouped.putIfAbsent(key, () => []).add(prod);
        }

        for (final group in grouped.values) {
          if (group.length <= 1) continue;

          group.sort((a, b) {
            final aStock = a.qtyPadariaFechados + a.qtyReservaBranco + a.qtyReservaVidro;
            final bStock = b.qtyPadariaFechados + b.qtyReservaBranco + b.qtyReservaVidro;
            final aRefs = refCounts[a.id] ?? 0;
            final bRefs = refCounts[b.id] ?? 0;
            final aUsed = (aStock > 0 || aRefs > 0) ? 1 : 0;
            final bUsed = (bStock > 0 || bRefs > 0) ? 1 : 0;
            if (aUsed != bUsed) return bUsed.compareTo(aUsed);
            if (aRefs != bRefs) return bRefs.compareTo(aRefs);
            if (aStock != bStock) return bStock.compareTo(aStock);
            return b.updatedAt.compareTo(a.updatedAt);
          });

          final keep = group.first;
          int pad = keep.qtyPadariaFechados;
          int bra = keep.qtyReservaBranco;
          int vid = keep.qtyReservaVidro;
          String? barcode = keep.barcode;
          bool anyStockOrBarcodeMerged = false;

          for (final dup in group.skip(1)) {
            if (dup.qtyPadariaFechados > pad) {
              pad = dup.qtyPadariaFechados;
              anyStockOrBarcodeMerged = true;
            }
            if (dup.qtyReservaBranco > bra) {
              bra = dup.qtyReservaBranco;
              anyStockOrBarcodeMerged = true;
            }
            if (dup.qtyReservaVidro > vid) {
              vid = dup.qtyReservaVidro;
              anyStockOrBarcodeMerged = true;
            }
            if ((barcode == null || barcode.isEmpty) && (dup.barcode != null && dup.barcode!.isNotEmpty)) {
              barcode = dup.barcode;
              anyStockOrBarcodeMerged = true;
            }

            await (update(cdReceipts)..where((t) => t.productId.equals(dup.id))).write(
              CdReceiptsCompanion(productId: Value(keep.id)),
            );
            await (update(openPackages)..where((t) => t.productId.equals(dup.id))).write(
              OpenPackagesCompanion(productId: Value(keep.id)),
            );
            await (update(fornadaEntries)..where((t) => t.productId.equals(dup.id))).write(
              FornadaEntriesCompanion(productId: Value(keep.id)),
            );
            await (update(perdaEntries)..where((t) => t.productId.equals(dup.id))).write(
              PerdaEntriesCompanion(productId: Value(keep.id)),
            );
            await (update(freezerBagConsumptionLogs)..where((t) => t.productId.equals(dup.id))).write(
              FreezerBagConsumptionLogsCompanion(productId: Value(keep.id)),
            );
            await (update(stockAlerts)
                  ..where((t) => t.itemType.equals('product') & t.itemId.equals(dup.id)))
                .write(StockAlertsCompanion(itemId: Value(keep.id)));
            await (update(inventoryAudits)
                  ..where((t) => t.itemType.equals('product') & t.itemId.equals(dup.id)))
                .write(InventoryAuditsCompanion(itemId: Value(keep.id)));

            await (delete(products)..where((t) => t.id.equals(dup.id))).go();
            removed++;
          }

          if (anyStockOrBarcodeMerged) {
            await (update(products)..where((t) => t.id.equals(keep.id))).write(
              ProductsCompanion(
                qtyPadariaFechados: Value(pad),
                qtyReservaBranco: Value(bra),
                qtyReservaVidro: Value(vid),
                barcode: Value(barcode),
                isOutOfStock: Value(pad + bra + vid == 0 ? keep.isOutOfStock : false),
                updatedAt: Value(DateTime.now()),
              ),
            );
          }
        }
      }

      // 2. Deduplicar Consumables por (name + category) preservando barcode
      final allCons = await select(consumables).get();
      if (allCons.length > 1) {
        final openLogs = await select(consumableOpenLogs).get();
        final logCounts = <String, int>{};
        for (final l in openLogs) {
          logCounts[l.consumableId] = (logCounts[l.consumableId] ?? 0) + 1;
        }

        final grouped = <String, List<Consumable>>{};
        for (final c in allCons) {
          final key = '${c.name.trim().toLowerCase()}|${c.category.trim().toLowerCase()}';
          grouped.putIfAbsent(key, () => []).add(c);
        }

        for (final group in grouped.values) {
          if (group.length <= 1) continue;

          group.sort((a, b) {
            final aUsed = (a.sealedQty > 0 || (logCounts[a.id] ?? 0) > 0) ? 1 : 0;
            final bUsed = (b.sealedQty > 0 || (logCounts[b.id] ?? 0) > 0) ? 1 : 0;
            if (aUsed != bUsed) return bUsed.compareTo(aUsed);
            final qtyCmp = b.sealedQty.compareTo(a.sealedQty);
            if (qtyCmp != 0) return qtyCmp;
            return b.updatedAt.compareTo(a.updatedAt);
          });

          final keep = group.first;
          double maxQty = keep.sealedQty;
          String? mergedBarcode = keep.barcode;

          for (final dup in group.skip(1)) {
            maxQty = math.max(maxQty, dup.sealedQty);
            if ((mergedBarcode == null || mergedBarcode.isEmpty) &&
                dup.barcode != null &&
                dup.barcode!.isNotEmpty) {
              mergedBarcode = dup.barcode;
            }
            await (update(consumableOpenLogs)..where((t) => t.consumableId.equals(dup.id))).write(
              ConsumableOpenLogsCompanion(consumableId: Value(keep.id)),
            );
            await (update(stockAlerts)
                  ..where((t) => t.itemType.equals('consumable') & t.itemId.equals(dup.id)))
                .write(StockAlertsCompanion(itemId: Value(keep.id)));
            await (update(inventoryAudits)
                  ..where((t) => t.itemType.equals('consumable') & t.itemId.equals(dup.id)))
                .write(InventoryAuditsCompanion(itemId: Value(keep.id)));

            await (delete(consumables)..where((t) => t.id.equals(dup.id))).go();
            removed++;
          }

          if (maxQty != keep.sealedQty || mergedBarcode != keep.barcode) {
            await (update(consumables)..where((t) => t.id.equals(keep.id))).write(
              ConsumablesCompanion(
                sealedQty: Value(maxQty),
                barcode: Value(mergedBarcode),
                updatedAt: Value(DateTime.now()),
              ),
            );
          }
        }
      }

      // 3. Deduplicar CleaningTasks por (equipment + frequency)
      final allTasks = await select(cleaningTasks).get();
      if (allTasks.length > 1) {
        final logs = await select(cleaningLogs).get();
        final logCounts = <String, int>{};
        for (final l in logs) {
          logCounts[l.taskId] = (logCounts[l.taskId] ?? 0) + 1;
        }

        final grouped = <String, List<CleaningTask>>{};
        for (final t in allTasks) {
          final key = '${t.equipment.trim().toLowerCase()}|${t.frequency.trim().toLowerCase()}';
          grouped.putIfAbsent(key, () => []).add(t);
        }

        for (final group in grouped.values) {
          if (group.length <= 1) continue;

          group.sort((a, b) {
            final aLogs = logCounts[a.id] ?? 0;
            final bLogs = logCounts[b.id] ?? 0;
            if (aLogs != bLogs) return bLogs.compareTo(aLogs);
            return b.updatedAt.compareTo(a.updatedAt);
          });

          final keep = group.first;
          for (final dup in group.skip(1)) {
            await (update(cleaningLogs)..where((t) => t.taskId.equals(dup.id))).write(
              CleaningLogsCompanion(taskId: Value(keep.id)),
            );
            await (update(stockAlerts)
                  ..where((t) => t.itemType.equals('oil_wash') & t.itemId.equals(dup.id)))
                .write(StockAlertsCompanion(itemId: Value(keep.id)));

            await (delete(cleaningTasks)..where((t) => t.id.equals(dup.id))).go();
            removed++;
          }
        }
      }

      // 4. Deduplicar StockAlerts abertos para o mesmo itemType + itemId
      final openAlerts =
          await (select(stockAlerts)..where((t) => t.status.isNotValue('resolvido'))).get();
      final groupedAlerts = <String, List<StockAlert>>{};
      for (final a in openAlerts) {
        final key = '${a.itemType}|${a.itemId}';
        groupedAlerts.putIfAbsent(key, () => []).add(a);
      }
      for (final group in groupedAlerts.values) {
        if (group.length <= 1) continue;
        group.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
        for (final dup in group.skip(1)) {
          await (delete(stockAlerts)..where((t) => t.id.equals(dup.id))).go();
          removed++;
        }
      }
    });

    return removed;
  }

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) async {
          await m.createAll();
        },
        onUpgrade: (m, from, to) async {
          if (from < 2) {
            await m.createTable(cdReceipts);
            await _addColumnIfMissing(m, openPackages, openPackages.cdReceiptId);
            await _addColumnIfMissing(m, openPackages, openPackages.cdReceivedDate);
            await _addColumnIfMissing(m, perdaEntries, perdaEntries.causeDate);
            await _addColumnIfMissing(m, perdaEntries, perdaEntries.openPackageId);
          }
          if (from < 3) {
            await _addColumnIfMissing(m, stockAlerts, stockAlerts.resolutionReason);
            await _addColumnIfMissing(m, stockAlerts, stockAlerts.resolvedAt);
          }
          if (from < 4) {
            await m.createTable(industrialCatalog);
            await m.createTable(dailyContexts);
            await _addColumnIfMissing(m, fornadaEntries, fornadaEntries.isPromo);
            await _addColumnIfMissing(m, fornadaEntries, fornadaEntries.shiftTag);
            await _addColumnIfMissing(m, industrialBreads, industrialBreads.catalogId);
            await _addColumnIfMissing(m, industrialBreads, industrialBreads.initialQty);
            await _addColumnIfMissing(m, industrialBreads, industrialBreads.reducedAt);

            final existingBreads = await select(industrialBreads).get();
            final catalogKeyToId = <String, String>{};
            final now = DateTime.now();

            for (final b in existingBreads) {
              final cleanBarcode = b.barcode.trim();
              final cleanBrand = b.brand.trim().toUpperCase();
              final cleanName = b.name.trim();
              final key = cleanBarcode.isNotEmpty
                  ? 'ean:$cleanBarcode'
                  : 'nb:$cleanBrand|${cleanName.toLowerCase()}';

              var catId = catalogKeyToId[key];
              if (catId == null) {
                catId = 'cat_${b.id}';
                catalogKeyToId[key] = catId;
                await into(industrialCatalog).insertOnConflictUpdate(
                  IndustrialCatalogCompanion.insert(
                    id: catId,
                    barcode: Value(cleanBarcode),
                    name: cleanName,
                    brand: Value(cleanBrand),
                    updatedAt: Value(now),
                  ),
                );
              }

              await (update(industrialBreads)..where((t) => t.id.equals(b.id))).write(
                IndustrialBreadsCompanion(
                  catalogId: Value(catId),
                  initialQty: Value(b.quantity),
                ),
              );
            }
          }
          if (from < 5) {
            await _addColumnIfMissing(m, fornadaEntries, fornadaEntries.promoType);
            await _addColumnIfMissing(m, dailyContexts, dailyContexts.anomalyReason);
          }
          if (from < 6) {
            await _addColumnIfMissing(m, fornadaEntries, fornadaEntries.unitsPerPack);
            await _addColumnIfMissing(m, perdaEntries, perdaEntries.unitsPerPack);
          }
          if (from < 7) {
            await _addColumnIfMissing(m, products, products.isOutOfStock);
            await m.createTable(industrialPerdaEntries);
            await m.createTable(inventoryAudits);
            await m.createTable(appSettings);
          }
          if (from < 8) {
            await _addColumnIfMissing(m, cdReceipts, cdReceipts.expiryDate);
            await _addColumnIfMissing(m, consumables, consumables.barcode);
          }
          if (from < 9) {
            await _addColumnIfMissing(m, industrialBreads, industrialBreads.batchOrigin);
            await _addColumnIfMissing(m, industrialBreads, industrialBreads.receivedDate);
            await _addColumnIfMissing(m, industrialBreads, industrialBreads.receivedQty);
            await _addColumnIfMissing(m, industrialBreads, industrialBreads.lastCountedQty);
            await _addColumnIfMissing(m, industrialBreads, industrialBreads.lastCountedAt);
            await _addColumnIfMissing(m, industrialBreads, industrialBreads.discountEntryQty);
            await _addColumnIfMissing(m, industrialBreads, industrialBreads.closedAt);
            await _addColumnIfMissing(m, industrialBreads, industrialBreads.autoClosed);

            await _addColumnIfMissing(m, dailyContexts, dailyContexts.isChurchEvent);
            await m.createTable(freezerBagConsumptionLogs);

            // Atualiza status legados de Pães Industriais para o fluxo de 4 etapas v3.0
            await customStatement(
              "UPDATE industrial_breads SET status = 'no_carrinho_pedido' WHERE status = 'no_carrinho'",
            );
            await customStatement(
              "UPDATE industrial_breads SET status = 'etiquetado' WHERE status = 'reduzido'",
            );
          }
        },
      );
}

/// Cria backup automático do arquivo SQLite local sempre que detectar versão anterior à atual (ex: v8 -> v9)
Future<void> _backupDatabaseIfMigrationNeeded(File dbFile, Directory dbFolder) async {
  try {
    if (!await dbFile.exists()) return;
    final length = await dbFile.length();
    if (length < 100) return;

    final raf = await dbFile.open();
    final header = await raf.read(64);
    await raf.close();
    if (header.length < 64) return;

    // Cabeçalho SQLite: bytes 60..63 armazenam PRAGMA user_version (big-endian)
    final fileSchemaVersion =
        (header[60] << 24) | (header[61] << 16) | (header[62] << 8) | header[63];

    if (fileSchemaVersion > 0 && fileSchemaVersion < _kCurrentSchemaVersion) {
      final backupDir = Directory(p.join(dbFolder.path, 'backups'));
      if (!await backupDir.exists()) {
        await backupDir.create(recursive: true);
      }
      final now = DateTime.now();
      final stamp =
          '${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}_'
          '${now.hour.toString().padLeft(2, '0')}${now.minute.toString().padLeft(2, '0')}';
      final backupPath = p.join(
        backupDir.path,
        'padaria_511_pre_v${_kCurrentSchemaVersion}_from_v${fileSchemaVersion}_$stamp.sqlite',
      );
      await dbFile.copy(backupPath);
    }
  } catch (_) {
    // Nunca impede a abertura do banco caso o backup falhe
  }
}

LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final dir = await getApplicationDocumentsDirectory();
    final dbFolder = Directory(p.join(dir.path, 'padaria_511', 'data'));
    if (!await dbFolder.exists()) {
      await dbFolder.create(recursive: true);
    }
    final file = File(p.join(dbFolder.path, 'padaria_511.sqlite'));
    await _backupDatabaseIfMigrationNeeded(file, dbFolder);
    return NativeDatabase.createInBackground(file);
  });
}