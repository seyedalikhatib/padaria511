import 'dart:io';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

part 'app_database.g.dart';

/// 1. Catálogo de Produtos da Padaria (Single Source of Truth no Inventário)
class Products extends Table {
  TextColumn get id => text()(); // UUID
  TextColumn get scaleCode => text()(); // Código Balança (ex: 412360)
  TextColumn get name => text()();
  TextColumn get brand => text()();
  TextColumn get category => text()(); // Pães Franceses, Pão de Queijo, Baguetes, etc.
  TextColumn get subCategory => text().withDefault(const Constant(''))();
  TextColumn get postOpenCode => text().nullable()(); // Código Pós Aberto
  IntColumn get postOpenValidityDays => integer().withDefault(const Constant(15))();
  IntColumn get shelfLifeHours => integer().withDefault(const Constant(24))(); // 24, 48, 96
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
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};
}

/// 2. Recebimentos de Pacotes Fechados do CD (Centro de Distribuição)
class CdReceipts extends Table {
  TextColumn get id => text()(); // UUID
  TextColumn get productId => text().references(Products, #id)();
  TextColumn get receivedDate => text()(); // YYYY-MM-DD (Data de recebimento do CD)
  TextColumn get destinationFreezer => text().withDefault(const Constant('branco'))(); // padaria, branco, vidro
  IntColumn get sealedPacksQty => integer()();
  IntColumn get remainingSealedQty => integer()();
  TextColumn get batchNote => text().nullable()(); // Lote / Nota opcional do CD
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
  TextColumn get cdReceiptId => text().nullable()(); // UUID de CdReceipts
  TextColumn get cdReceivedDate => text().nullable()(); // YYYY-MM-DD (Data recebimento CD)
  BoolColumn get isFinished => boolean().withDefault(const Constant(false))();
  DateTimeColumn get finishedAt => dateTime().nullable()();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};
}

/// 4. Consumíveis (Embalagens, Preparo, Higienização, Sanitização)
class Consumables extends Table {
  TextColumn get id => text()(); // UUID
  TextColumn get name => text()();
  TextColumn get category => text()(); // Embalagens, Preparo, Higienização, Sanitização
  IntColumn get priorityTier => integer().withDefault(const Constant(2))(); // 1 ou 2
  RealColumn get sealedQty => real().withDefault(const Constant(0.0))(); // double p/ 0.5 celofane
  TextColumn get unitLabel => text().withDefault(const Constant('unid'))();
  TextColumn get postOpenCode => text().nullable()(); // ex: 33482 (Óleo de Soja)
  IntColumn get postOpenValidityDays => integer().nullable()(); // ex: 30 dias
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};
}

/// 5. Registro de Abertura de Consumíveis (Velocidade de Consumo / Burn Rate)
class ConsumableOpenLogs extends Table {
  TextColumn get id => text()(); // UUID
  TextColumn get consumableId => text().references(Consumables, #id)();
  DateTimeColumn get openedAt => dateTime()();
  TextColumn get contentAmount => text()(); // ex: "5L", "900ml", "100 unid"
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

/// 7. Registros de Fornada (v5: adiciona promoType 4-vias + shiftTag)
class FornadaEntries extends Table {
  TextColumn get id => text()(); // UUID
  TextColumn get sessionId => text().references(BakingSessions, #id)();
  TextColumn get productId => text().references(Products, #id)();
  IntColumn get retailPacksQty => integer()(); // Pacotes colocados na vitrine
  IntColumn get bandejasQty => integer().withDefault(const Constant(0))(); // Limite forno: 4 bandejas
  TextColumn get entryDate => text()(); // YYYY-MM-DD (suporta retroativo até 7 dias)
  BoolColumn get isPromo => boolean().withDefault(const Constant(false))(); // true se promoType != normal
  TextColumn get promoType => text().withDefault(const Constant('normal'))(); // normal, desconto_loja, promocao_empresa, desconto_tarde
  TextColumn get shiftTag => text().withDefault(const Constant('manha'))(); // manha, tarde_noite
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};
}

/// 8. Registros de Perda
class PerdaEntries extends Table {
  TextColumn get id => text()(); // UUID
  TextColumn get productId => text().references(Products, #id)();
  TextColumn get originDate => text()(); // Data da Fornada (Vencida) ou Data da Causa (demais causas)
  TextColumn get loggedDate => text()(); // Data do registro/descarte (YYYY-MM-DD)
  TextColumn get causeDate => text().nullable()(); // Data da ocorrência da causa (YYYY-MM-DD)
  TextColumn get openPackageId => text().nullable()(); // UUID do Pacote Aberto (Defeito de fabricação)
  IntColumn get retailPacksQty => integer()();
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

/// 10. Lotes de Pães Industriais na Prateleira (Controle de DV)
class IndustrialBreads extends Table {
  TextColumn get id => text()(); // UUID
  TextColumn get catalogId => text().nullable()(); // Referência a IndustrialCatalog.id
  TextColumn get barcode => text()();
  TextColumn get name => text()();
  TextColumn get brand => text().withDefault(const Constant(''))();
  IntColumn get quantity => integer()();
  IntColumn get initialQty => integer().nullable()(); // Qtd inicial para Taxa de Resgate DV
  TextColumn get expiryDate => text()(); // DV: YYYY-MM-DD
  TextColumn get status => text().withDefault(const Constant('ativo'))(); // ativo, reduzido, retirado
  TextColumn get reducedAt => text().nullable()(); // YYYY-MM-DD quando entrou em Preço Reduzido
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};
}

/// 11. Tarefas de Limpeza (POP-14 Adaptado Loja 511)
class CleaningTasks extends Table {
  TextColumn get id => text()(); // UUID
  TextColumn get equipment => text()(); // Vitrine, Bandejas, Climatizadora, Forno, etc.
  TextColumn get frequency => text()(); // diaria, semanal, quinzenal, mensal
  TextColumn get triggerTime => text()(); // Abertura, Após último assamento, Terça-feira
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
  TextColumn get resolutionReason => text().nullable()(); // Motivo (Recebido auto ou Forçado)
  DateTimeColumn get resolvedAt => dateTime().nullable()();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};
}

/// 14. Diário da Padaria — Contexto Diário (Clima, Desconto Noturno, Anomalia/Equipamento e Nota)
@DataClassName('DailyContext')
class DailyContexts extends Table {
  TextColumn get id => text()(); // YYYY-MM-DD (chave única por dia para merge sem conflito)
  TextColumn get dateIso => text()(); // YYYY-MM-DD
  TextColumn get weather => text().withDefault(const Constant('normal'))(); // normal, chuva, tempestade
  BoolColumn get eveningSupervisorDiscount => boolean().withDefault(const Constant(false))(); // Desconto Noturno (Sim/Não)
  BoolColumn get isAnomaly => boolean().withDefault(const Constant(false))(); // Dia atípico (equipamento/energia)
  TextColumn get anomalyReason => text().nullable()(); // ex: Equipamento essencial quebrado, Falta de energia
  TextColumn get labNote => text().nullable()(); // Nota rápida / diário de experimentos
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
])
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());

  @override
  int get schemaVersion => 5;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) async {
          await m.createAll();
        },
        onUpgrade: (m, from, to) async {
          if (from < 2) {
            await m.createTable(cdReceipts);
            await m.addColumn(openPackages, openPackages.cdReceiptId);
            await m.addColumn(openPackages, openPackages.cdReceivedDate);
            await m.addColumn(perdaEntries, perdaEntries.causeDate);
            await m.addColumn(perdaEntries, perdaEntries.openPackageId);
          }
          if (from < 3) {
            await m.addColumn(stockAlerts, stockAlerts.resolutionReason);
            await m.addColumn(stockAlerts, stockAlerts.resolvedAt);
          }
          if (from < 4) {
            await m.createTable(industrialCatalog);
            await m.createTable(dailyContexts);
            await m.addColumn(fornadaEntries, fornadaEntries.isPromo);
            await m.addColumn(fornadaEntries, fornadaEntries.shiftTag);
            await m.addColumn(industrialBreads, industrialBreads.catalogId);
            await m.addColumn(industrialBreads, industrialBreads.initialQty);
            await m.addColumn(industrialBreads, industrialBreads.reducedAt);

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
            await m.addColumn(fornadaEntries, fornadaEntries.promoType);
            await m.addColumn(dailyContexts, dailyContexts.anomalyReason);
          }
        },
      );
}

LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final dir = await getApplicationDocumentsDirectory();
    final dbFolder = Directory(p.join(dir.path, 'padaria_511', 'data'));
    if (!await dbFolder.exists()) {
      await dbFolder.create(recursive: true);
    }
    final file = File(p.join(dbFolder.path, 'padaria_511.sqlite'));
    return NativeDatabase.createInBackground(file);
  });
}