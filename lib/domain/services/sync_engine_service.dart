import 'dart:convert';
import 'dart:io';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import '../../data/database/app_database.dart';
import '../../data/database/database_provider.dart';
import '../../data/files/item_file_manager.dart';

typedef JsonMap = Map<String, dynamic>;

class SyncMergeResult {
  final int insertedOrUpdated;
  final int skippedOlder;
  final DateTime mergedAt;

  const SyncMergeResult({
    required this.insertedOrUpdated,
    required this.skippedOlder,
    required this.mergedAt,
  });
}

final syncEngineServiceProvider = Provider<SyncEngineService>((ref) {
  final db = ref.watch(appDatabaseProvider);
  final fileManager = ref.watch(itemFileManagerProvider);
  return SyncEngineService(db, fileManager, ref);
});

class SyncEngineService {
  final AppDatabase db;
  final ItemFileManager fileManager;
  final Ref ref;

  SyncEngineService(this.db, this.fileManager, this.ref);

  List<JsonMap> _readRows(JsonMap tables, String key) {
    final raw = tables[key];
    if (raw is! List) return const <JsonMap>[];
    final rows = <JsonMap>[];
    for (final entry in raw) {
      if (entry is Map) {
        rows.add(JsonMap.from(entry));
      }
    }
    return rows;
  }

  /// Serializa todas as 12 tabelas do SQLite em JSON pronto para sincronização
  Future<String> buildSyncJson() async {
    final payload = <String, dynamic>{
      'app': 'padaria_511',
      'schemaVersion': 3,
      'exportedAt': DateTime.now().toUtc().toIso8601String(),
      'platform': Platform.operatingSystem,
      'tables': {
        'products': (await db.select(db.products).get()).map((e) => e.toJson()).toList(),
        'cdReceipts': (await db.select(db.cdReceipts).get()).map((e) => e.toJson()).toList(),
        'openPackages': (await db.select(db.openPackages).get()).map((e) => e.toJson()).toList(),
        'consumables': (await db.select(db.consumables).get()).map((e) => e.toJson()).toList(),
        'consumableOpenLogs': (await db.select(db.consumableOpenLogs).get()).map((e) => e.toJson()).toList(),
        'bakingSessions': (await db.select(db.bakingSessions).get()).map((e) => e.toJson()).toList(),
        'fornadaEntries': (await db.select(db.fornadaEntries).get()).map((e) => e.toJson()).toList(),
        'perdaEntries': (await db.select(db.perdaEntries).get()).map((e) => e.toJson()).toList(),
        'industrialBreads': (await db.select(db.industrialBreads).get()).map((e) => e.toJson()).toList(),
        'cleaningTasks': (await db.select(db.cleaningTasks).get()).map((e) => e.toJson()).toList(),
        'cleaningLogs': (await db.select(db.cleaningLogs).get()).map((e) => e.toJson()).toList(),
        'stockAlerts': (await db.select(db.stockAlerts).get()).map((e) => e.toJson()).toList(),
      },
    };
    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  /// Mescla JSON recebido por UUID + updatedAt (sempre preserva o registro mais recente)
  Future<SyncMergeResult> mergeSyncJson(String rawJson) async {
    final decoded = jsonDecode(rawJson);
    if (decoded is! JsonMap || decoded['tables'] is! JsonMap) {
      throw const FormatException('Arquivo de sincronização inválido (formato Padaria 511 esperado).');
    }

    final tables = decoded['tables'] as JsonMap;
    int applied = 0;
    int skipped = 0;

    await db.transaction(() async {
      // 1. Products
      final existingProds = {for (final r in await db.select(db.products).get()) r.id: r.updatedAt};
      for (final m in _readRows(tables, 'products')) {
        final item = Product.fromJson(m);
        final prev = existingProds[item.id];
        if (prev == null || item.updatedAt.isAfter(prev)) {
          await db.into(db.products).insertOnConflictUpdate(item);
          applied++;
        } else {
          skipped++;
        }
      }

      // 2. CdReceipts
      final existingCd = {for (final r in await db.select(db.cdReceipts).get()) r.id: r.updatedAt};
      for (final m in _readRows(tables, 'cdReceipts')) {
        final item = CdReceipt.fromJson(m);
        final prev = existingCd[item.id];
        if (prev == null || item.updatedAt.isAfter(prev)) {
          await db.into(db.cdReceipts).insertOnConflictUpdate(item);
          applied++;
        } else {
          skipped++;
        }
      }

      // 3. OpenPackages
      final existingOpen = {for (final r in await db.select(db.openPackages).get()) r.id: r.updatedAt};
      for (final m in _readRows(tables, 'openPackages')) {
        final item = OpenPackage.fromJson(m);
        final prev = existingOpen[item.id];
        if (prev == null || item.updatedAt.isAfter(prev)) {
          await db.into(db.openPackages).insertOnConflictUpdate(item);
          applied++;
        } else {
          skipped++;
        }
      }

      // 4. Consumables
      final existingCons = {for (final r in await db.select(db.consumables).get()) r.id: r.updatedAt};
      for (final m in _readRows(tables, 'consumables')) {
        final item = Consumable.fromJson(m);
        final prev = existingCons[item.id];
        if (prev == null || item.updatedAt.isAfter(prev)) {
          await db.into(db.consumables).insertOnConflictUpdate(item);
          applied++;
        } else {
          skipped++;
        }
      }

      // 5. ConsumableOpenLogs
      final existingConsLogs = {for (final r in await db.select(db.consumableOpenLogs).get()) r.id: r.updatedAt};
      for (final m in _readRows(tables, 'consumableOpenLogs')) {
        final item = ConsumableOpenLog.fromJson(m);
        final prev = existingConsLogs[item.id];
        if (prev == null || item.updatedAt.isAfter(prev)) {
          await db.into(db.consumableOpenLogs).insertOnConflictUpdate(item);
          applied++;
        } else {
          skipped++;
        }
      }

      // 6. BakingSessions
      final existingSess = {for (final r in await db.select(db.bakingSessions).get()) r.id: r.updatedAt};
      for (final m in _readRows(tables, 'bakingSessions')) {
        final item = BakingSession.fromJson(m);
        final prev = existingSess[item.id];
        if (prev == null || item.updatedAt.isAfter(prev)) {
          await db.into(db.bakingSessions).insertOnConflictUpdate(item);
          applied++;
        } else {
          skipped++;
        }
      }

      // 7. FornadaEntries
      final existingForn = {for (final r in await db.select(db.fornadaEntries).get()) r.id: r.updatedAt};
      for (final m in _readRows(tables, 'fornadaEntries')) {
        final item = FornadaEntry.fromJson(m);
        final prev = existingForn[item.id];
        if (prev == null || item.updatedAt.isAfter(prev)) {
          await db.into(db.fornadaEntries).insertOnConflictUpdate(item);
          applied++;
        } else {
          skipped++;
        }
      }

      // 8. PerdaEntries
      final existingPerda = {for (final r in await db.select(db.perdaEntries).get()) r.id: r.updatedAt};
      for (final m in _readRows(tables, 'perdaEntries')) {
        final item = PerdaEntry.fromJson(m);
        final prev = existingPerda[item.id];
        if (prev == null || item.updatedAt.isAfter(prev)) {
          await db.into(db.perdaEntries).insertOnConflictUpdate(item);
          applied++;
        } else {
          skipped++;
        }
      }

      // 9. IndustrialBreads
      final existingInd = {for (final r in await db.select(db.industrialBreads).get()) r.id: r.updatedAt};
      for (final m in _readRows(tables, 'industrialBreads')) {
        final item = IndustrialBread.fromJson(m);
        final prev = existingInd[item.id];
        if (prev == null || item.updatedAt.isAfter(prev)) {
          await db.into(db.industrialBreads).insertOnConflictUpdate(item);
          applied++;
        } else {
          skipped++;
        }
      }

      // 10. CleaningTasks
      final existingTasks = {for (final r in await db.select(db.cleaningTasks).get()) r.id: r.updatedAt};
      for (final m in _readRows(tables, 'cleaningTasks')) {
        final item = CleaningTask.fromJson(m);
        final prev = existingTasks[item.id];
        if (prev == null || item.updatedAt.isAfter(prev)) {
          await db.into(db.cleaningTasks).insertOnConflictUpdate(item);
          applied++;
        } else {
          skipped++;
        }
      }

      // 11. CleaningLogs
      final existingCleanLogs = {for (final r in await db.select(db.cleaningLogs).get()) r.id: r.updatedAt};
      for (final m in _readRows(tables, 'cleaningLogs')) {
        final item = CleaningLog.fromJson(m);
        final prev = existingCleanLogs[item.id];
        if (prev == null || item.updatedAt.isAfter(prev)) {
          await db.into(db.cleaningLogs).insertOnConflictUpdate(item);
          applied++;
        } else {
          skipped++;
        }
      }

      // 12. StockAlerts
      final existingAlerts = {for (final r in await db.select(db.stockAlerts).get()) r.id: r.updatedAt};
      for (final m in _readRows(tables, 'stockAlerts')) {
        final item = StockAlert.fromJson(m);
        final prev = existingAlerts[item.id];
        if (prev == null || item.updatedAt.isAfter(prev)) {
          await db.into(db.stockAlerts).insertOnConflictUpdate(item);
          applied++;
        } else {
          skipped++;
        }
      }
    });

    // Mantém itens_produtos.txt sincronizado após receber alterações
    if (applied > 0) {
      await fileManager.exportDatabaseToFile();
      ref.invalidate(catalogSummaryProvider);
    }

    return SyncMergeResult(
      insertedOrUpdated: applied,
      skippedOlder: skipped,
      mergedAt: DateTime.now(),
    );
  }

  /// Exporta arquivo manual .json para transferência offline (Windows ↔ Android)
  Future<String> exportManualSyncFile() async {
    final docs = await getApplicationDocumentsDirectory();
    final syncDir = Directory(p.join(docs.path, 'padaria_511', 'sync_manual'));
    if (!await syncDir.exists()) {
      await syncDir.create(recursive: true);
    }

    final stamp = DateFormat('yyyy-MM-dd_HHmm').format(DateTime.now());
    final outFile = File(p.join(syncDir.path, 'padaria_511_sync_$stamp.json'));
    final content = await buildSyncJson();
    await outFile.writeAsString(content);
    return outFile.path;
  }

  /// Importa e mescla um arquivo manual .json escolhido pelo usuário
  Future<SyncMergeResult> importManualSyncFile(String filePath) async {
    final file = File(filePath);
    if (!await file.exists()) {
      throw FileSystemException('Arquivo não encontrado.', filePath);
    }
    final raw = await file.readAsString();
    return mergeSyncJson(raw);
  }
}