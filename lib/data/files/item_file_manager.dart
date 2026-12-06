import 'dart:io';
import 'package:drift/drift.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';
import '../database/app_database.dart';
import '../database/initial_seed_data.dart';

const _uuid = Uuid();

class ItemFileManager {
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
  /// 1) Se o banco estiver vazio, popula com o Catálogo Mestre e gera itens_produtos.txt.
  /// 2) Se itens_produtos.txt existir, importa edições manuais feitas no Bloco de Notas.
  Future<void> initializeAndSync() async {
    final existingProducts = await db.select(db.products).get();
    if (existingProducts.isEmpty) {
      await db.batch((batch) {
        batch.insertAll(db.products, InitialSeedData.products);
        batch.insertAll(db.consumables, InitialSeedData.consumables);
        batch.insertAll(db.cleaningTasks, InitialSeedData.cleaningTasks);
      });
      await exportDatabaseToFile();
      return;
    }

    final file = await getItemFile();
    if (await file.exists()) {
      await importFileToDatabase();
    } else {
      await exportDatabaseToFile();
    }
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
    buf.writeln('# ID | COD_BALANCA | NOME | MARCA | CATEGORIA | SUBCATEGORIA | POS_ABERTO | VAL_POS_ABERTO_D | VAL_PRATELEIRA_H | UNID_PACOTE | EMBALAGEM | FRACAO_EMB | BARCODE | ATIVO');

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
    buf.writeln('# ID | NOME | CATEGORIA | PRIORIDADE | QTD_FECHADOS | UNIDADE | POS_ABERTO | VAL_POS_ABERTO_D');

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
      ].join(' | '));
    }

    await file.writeAsString(buf.toString());
  }

  /// Arquivo -> App (lê edições manuais com validação segura)
  Future<int> importFileToDatabase() async {
    final file = await getItemFile();
    if (!await file.exists()) return 0;

    final lines = await file.readAsLines();
    String currentSection = '';
    int updatedCount = 0;
    bool hadNewIds = false;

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
        final id = isNew ? _uuid.v4() : rawId;
        if (isNew) hadNewIds = true;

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
        final id = isNew ? _uuid.v4() : rawId;
        if (isNew) hadNewIds = true;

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
                updatedAt: Value(DateTime.now()),
              ),
            );
        updatedCount++;
      }
    }

    // Se o usuário adicionou linhas com "NEW", regrava o arquivo já com os UUIDs definitivos
    if (hadNewIds) {
      await exportDatabaseToFile();
    }

    return updatedCount;
  }
}