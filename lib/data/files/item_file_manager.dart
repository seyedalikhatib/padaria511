import 'dart:io';
import 'package:drift/drift.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';
import '../database/app_database.dart';
import '../database/initial_seed_data.dart';

const _uuid = Uuid();

class ItemFileManager {
  static const String _v220PatchKey = 'v220_catalog_patch_applied';

  final AppDatabase db;

  ItemFileManager(this.db);

  Future<File> getItemFile() async {
    final dir = await getApplicationDocumentsDirectory();
    final dataDir = Directory(p.join(dir.path, 'padaria_511', 'data'));
    if (!await dataDir.exists()) {
      await dataDir.create(recursive: true);
    }
    return File(p.join(dataDir.path, 'itens_produtos.txt'));
  }

  /// Chamado na inicialização do app:
  /// 1) Popula Catálogo Mestre se o banco estiver vazio.
  /// 2) Importa edições manuais de itens_produtos.txt (se existir).
  /// 3) Aplica 1 única vez os ajustes verificados em etiquetas físicas da v2.2.0:
  ///    - Bolos (exceto Mini Broa): validade 72h (+3 dias)
  ///    - Donut Nutella 70g (303080): EAN-13 7898122672372
  ///    - Lava Louças Neutro — DIA (1 L) [COD. 220846] + abertura em 10/12/2026
  /// 4) Deduplica eventuais duplicatas e sincroniza itens_produtos.txt.
  Future<void> initializeAndSync() async {
    final existingProducts = await db.select(db.products).get();
    if (existingProducts.isEmpty) {
      await db.batch((batch) {
        batch.insertAll(db.products, InitialSeedData.products);
        batch.insertAll(db.consumables, InitialSeedData.consumables);
        batch.insertAll(db.cleaningTasks, InitialSeedData.cleaningTasks);
      });
      await _applyV220CatalogPatchOnce();
      await exportDatabaseToFile();
      return;
    }

    final file = await getItemFile();
    if (await file.exists()) {
      await importFileToDatabase();
    }

    final patched = await _applyV220CatalogPatchOnce();
    final deduped = await db.deduplicateCatalog();
    if (patched || deduped > 0 || !await file.exists()) {
      await exportDatabaseToFile();
    }
  }

  /// Aplica uma única vez (protegido por AppSettings) as atualizações verificadas da v2.2.0
  Future<bool> _applyV220CatalogPatchOnce() async {
    final flag = await (db.select(db.appSettings)..where((t) => t.key.equals(_v220PatchKey))).getSingleOrNull();
    if (flag != null && flag.value == 'true') return false;

    final now = DateTime.now();

    await db.transaction(() async {
      // 1. Bolos (exceto Mini Broa de Milho): atualizar validade de 48h -> 72h (+3 dias)
      final allProds = await db.select(db.products).get();
      for (final prod in allProds) {
        final isBoloLoaf = prod.category == 'Bolos' && !prod.name.toLowerCase().contains('broa');
        if (isBoloLoaf && prod.shelfLifeHours == 48) {
          await (db.update(db.products)..where((t) => t.id.equals(prod.id))).write(
            ProductsCompanion(
              shelfLifeHours: const Value(72),
              updatedAt: Value(now),
            ),
          );
        }

        // 2. Donut Nutella 70g (303080): preencher EAN-13 7898122672372
        if (prod.scaleCode.trim() == '303080' && (prod.barcode == null || prod.barcode!.trim().isEmpty)) {
          await (db.update(db.products)..where((t) => t.id.equals(prod.id))).write(
            ProductsCompanion(
              barcode: const Value('7898122672372'),
              updatedAt: Value(now),
            ),
          );
        }
      }

      // 3. Consumível: Lava Louças Neutro — DIA (1 L) [COD. 220846] + log aberto em 10/12/2026
      const lavaId = 'cons_lava_loucas_neutro_dia_1l';
      const lavaEan = '8480017170323';
      final allCons = await db.select(db.consumables).get();
      Consumable? existingLava;
      for (final c in allCons) {
        if (c.id == lavaId ||
            c.barcode?.trim() == lavaEan ||
            c.name.toLowerCase().contains('lava louças')) {
          existingLava = c;
          break;
        }
      }

      final targetConsId = existingLava?.id ?? lavaId;
      if (existingLava == null) {
        await db.into(db.consumables).insertOnConflictUpdate(
              ConsumablesCompanion.insert(
                id: lavaId,
                name: 'Lava Louças Neutro — DIA (1 L) [COD. 220846]',
                category: 'Sanitização',
                priorityTier: const Value(2),
                sealedQty: const Value(0.0),
                unitLabel: const Value('frasco'),
                barcode: const Value(lavaEan),
                updatedAt: Value(now),
              ),
            );
      } else if (existingLava.barcode == null || existingLava.barcode!.trim().isEmpty) {
        await (db.update(db.consumables)..where((t) => t.id.equals(targetConsId))).write(
          ConsumablesCompanion(
            barcode: const Value(lavaEan),
            updatedAt: Value(now),
          ),
        );
      }
      const initialLogId = 'conslog_lava_loucas_2026_12_10';
      final existingLog =
          await (db.select(db.consumableOpenLogs)..where((t) => t.id.equals(initialLogId))).getSingleOrNull();
      if (existingLog == null) {
        await db.into(db.consumableOpenLogs).insertOnConflictUpdate(
              ConsumableOpenLogsCompanion.insert(
                id: initialLogId,
                consumableId: targetConsId,
                openedAt: DateTime(2026, 12, 10, 11, 0),
                contentAmount: '1 L',
                notes: const Value('Aberto em 10/12/2026 (COD. 220846)'),
                updatedAt: Value(now),
              ),
            );
      }

      await db.into(db.appSettings).insertOnConflictUpdate(
            AppSettingsCompanion.insert(
              key: _v220PatchKey,
              value: 'true',
              updatedAt: Value(now),
            ),
          );
    });

    return true;
  }

  /// App -> Arquivo (cria backup .bak antes de sobrescrever)
  Future<void> exportDatabaseToFile() async {
    final file = await getItemFile();
    if (await file.exists()) {
      await file.copy('${file.path}.bak');
    }

    final products = await db.select(db.products).get();
    final consumables = await db.select(db.consumables).get();

    final buf = StringBuffer();
    buf.writeln('# ======================================================================');
    buf.writeln('# PADARIA 511 — ARQUIVO EDITÁVEL DE ITENS E PRODUTOS (Sincronização 2 Vias)');
    buf.writeln('# Edite com cuidado mantendo o separador "|" entre colunas.');
    buf.writeln('# Para adicionar um item novo manualmente, escreva "NEW" na primeira coluna (ID).');
    buf.writeln('# ======================================================================');
    buf.writeln('');
    buf.writeln('[PRODUTOS_PADARIA]');
    buf.writeln(
        '# ID | COD_BALANCA | NOME | MARCA | CATEGORIA | SUBCATEGORIA | POS_ABERTO | VAL_POS_ABERTO_D | VAL_PRATELEIRA_H | UNID_PACOTE | EMBALAGEM | FRACAO_EMB | BARCODE | ATIVO');

    for (final item in products) {
      buf.writeln([
        item.id,
        item.scaleCode,
        item.name,
        item.brand,
        item.category,
        item.subCategory,
        item.postOpenCode ?? '',
        item.postOpenValidityDays,
        item.shelfLifeHours,
        item.unitsPerPack,
        item.packagingType,
        item.packagingFraction,
        item.barcode ?? '',
        item.isActive ? '1' : '0',
      ].join(' | '));
    }

    buf.writeln('');
    buf.writeln('[CONSUMIVEIS]');
    buf.writeln(
        '# ID | NOME | CATEGORIA | PRIORIDADE | QTD_FECHADOS | UNIDADE | POS_ABERTO | VAL_POS_ABERTO_D | BARCODE');

    for (final c in consumables) {
      buf.writeln([
        c.id,
        c.name,
        c.category,
        c.priorityTier,
        c.sealedQty,
        c.unitLabel,
        c.postOpenCode ?? '',
        c.postOpenValidityDays ?? '',
        c.barcode ?? '',
      ].join(' | '));
    }

    await file.writeAsString(buf.toString());
  }

  /// Arquivo -> App (lê edições manuais com proteção contra duplicatas por chave natural)
  Future<int> importFileToDatabase() async {
    final file = await getItemFile();
    if (!await file.exists()) return 0;

    final existingProducts = await db.select(db.products).get();
    final prodByKey = <String, String>{
      for (final p in existingProducts)
        '${p.scaleCode.trim()}|${p.name.trim().toLowerCase()}|${p.brand.trim().toUpperCase()}': p.id,
    };

    final existingCons = await db.select(db.consumables).get();
    final consByKey = <String, String>{
      for (final c in existingCons)
        '${c.name.trim().toLowerCase()}|${c.category.trim().toLowerCase()}': c.id,
    };
    final consBarcodeById = <String, String?>{
      for (final c in existingCons) c.id: c.barcode,
    };

    final lines = await file.readAsLines();
    String currentSection = '';
    int updatedCount = 0;
    bool needsRewrite = false;

    for (final rawLine in lines) {
      final line = rawLine.trim();
      if (line.isEmpty || line.startsWith('#')) continue;

      if (line == '[PRODUTOS_PADARIA]' || line == '[CONSUMIVEIS]') {
        currentSection = line;
        continue;
      }

      final parts = line.split('|').map((e) => e.trim()).toList();

      if (currentSection == '[PRODUTOS_PADARIA]' && parts.length >= 14) {
        final rawId = parts[0];
        final isNew = rawId.isEmpty || rawId.toUpperCase() == 'NEW';
        final key = '${parts[1]}|${parts[2].toLowerCase()}|${parts[3].toUpperCase()}';
        final matchedId = prodByKey[key];
        final id = matchedId ?? (isNew ? _uuid.v4() : rawId);
        if (isNew || (matchedId != null && matchedId != rawId)) needsRewrite = true;
        prodByKey[key] = id;

        await db.into(db.products).insertOnConflictUpdate(
              ProductsCompanion(
                id: Value(id),
                scaleCode: Value(parts[1]),
                name: Value(parts[2]),
                brand: Value(parts[3]),
                category: Value(parts[4]),
                subCategory: Value(parts[5]),
                postOpenCode: Value(parts[6].isEmpty ? null : parts[6]),
                postOpenValidityDays: Value(int.tryParse(parts[7]) ?? 15),
                shelfLifeHours: Value(int.tryParse(parts[8]) ?? 24),
                unitsPerPack: Value(int.tryParse(parts[9]) ?? 1),
                packagingType: Value(parts[10]),
                packagingFraction: Value(double.tryParse(parts[11]) ?? 1.0),
                barcode: Value(parts[12].isEmpty ? null : parts[12]),
                isActive: Value(parts[13] == '1' || parts[13].toLowerCase() == 'true'),
                updatedAt: Value(DateTime.now()),
              ),
            );
        updatedCount++;
      } else if (currentSection == '[CONSUMIVEIS]' && parts.length >= 8) {
        final rawId = parts[0];
        final isNew = rawId.isEmpty || rawId.toUpperCase() == 'NEW';
        final key = '${parts[1].toLowerCase()}|${parts[2].toLowerCase()}';
        final matchedId = consByKey[key];
        final id = matchedId ?? (isNew ? _uuid.v4() : rawId);
        if (isNew || (matchedId != null && matchedId != rawId)) needsRewrite = true;
        consByKey[key] = id;

        final parsedBarcode = parts.length >= 9
            ? (parts[8].isEmpty ? null : parts[8])
            : consBarcodeById[id];

        await db.into(db.consumables).insertOnConflictUpdate(
              ConsumablesCompanion(
                id: Value(id),
                name: Value(parts[1]),
                category: Value(parts[2]),
                priorityTier: Value(int.tryParse(parts[3]) ?? 2),
                sealedQty: Value(double.tryParse(parts[4]) ?? 0.0),
                unitLabel: Value(parts[5].isEmpty ? 'unid' : parts[5]),
                postOpenCode: Value(parts[6].isEmpty ? null : parts[6]),
                postOpenValidityDays: Value(int.tryParse(parts[7])),
                barcode: Value(parsedBarcode),
                updatedAt: Value(DateTime.now()),
              ),
            );
        updatedCount++;
      }
    }

    if (needsRewrite) {
      await exportDatabaseToFile();
    }

    return updatedCount;
  }
}