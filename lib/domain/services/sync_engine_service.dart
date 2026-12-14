import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'package:drift/drift.dart' show Value;
import 'package:file_picker/file_picker.dart';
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
    final list = tables[key];
    if (list is! List) return const [];
    return list.whereType().map((e) => Map<String, dynamic>.from(e)).toList();
  }

  void _ensureDefault(JsonMap m, String key, dynamic fallback) {
    if (!m.containsKey(key) || m[key] == null) {
      m[key] = fallback;
    }
  }

  void _ensureNullableKey(JsonMap m, String key) {
    if (!m.containsKey(key)) {
      m[key] = null;
    }
  }

  String _productNaturalKey(String scaleCode, String name, String brand) =>
      '${scaleCode.trim()}|${name.trim().toLowerCase()}|${brand.trim().toUpperCase()}';

  String _consumableNaturalKey(String name, String category) =>
      '${name.trim().toLowerCase()}|${category.trim().toLowerCase()}';

  String _cleaningNaturalKey(String equipment, String frequency) =>
      '${equipment.trim().toLowerCase()}|${frequency.trim().toLowerCase()}';

  /// Serializa todas as 18 tabelas do SQLite (v9) em JSON pronto para sincronização
  Future<String> buildSyncJson() async {
    final payload = <String, dynamic>{
      'app': 'padaria_511',
      'schemaVersion': 9,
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
        'industrialCatalog': (await db.select(db.industrialCatalog).get()).map((e) => e.toJson()).toList(),
        'industrialBreads': (await db.select(db.industrialBreads).get()).map((e) => e.toJson()).toList(),
        'cleaningTasks': (await db.select(db.cleaningTasks).get()).map((e) => e.toJson()).toList(),
        'cleaningLogs': (await db.select(db.cleaningLogs).get()).map((e) => e.toJson()).toList(),
        'stockAlerts': (await db.select(db.stockAlerts).get()).map((e) => e.toJson()).toList(),
        'dailyContexts': (await db.select(db.dailyContexts).get()).map((e) => e.toJson()).toList(),
        'industrialPerdaEntries':
            (await db.select(db.industrialPerdaEntries).get()).map((e) => e.toJson()).toList(),
        'inventoryAudits': (await db.select(db.inventoryAudits).get()).map((e) => e.toJson()).toList(),
        'appSettings': (await db.select(db.appSettings).get()).map((e) => e.toJson()).toList(),
        'freezerBagConsumptionLogs':
            (await db.select(db.freezerBagConsumptionLogs).get()).map((e) => e.toJson()).toList(),
      },
    };
    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  /// Mescla JSON recebido por UUID + chave natural + updatedAt (compatível com backups v3..v9)
  Future<SyncMergeResult> mergeSyncJson(String rawJson) async {
    final decoded = jsonDecode(rawJson);
    if (decoded is! Map<String, dynamic> || decoded['tables'] is! Map<String, dynamic>) {
      throw const FormatException('Arquivo de sincronização inválido (formato Padaria 511 esperado).');
    }

    final tables = decoded['tables'] as Map<String, dynamic>;
    int applied = 0;
    int skipped = 0;

    final productIdRemap = <String, String>{};
    final consumableIdRemap = <String, String>{};
    final cleaningTaskIdRemap = <String, String>{};

    await db.transaction(() async {
      // 1. Products
      final localProducts = await db.select(db.products).get();
      final existingProdById = {for (final r in localProducts) r.id: r};
      final existingProdByKey = {
        for (final r in localProducts) _productNaturalKey(r.scaleCode, r.name, r.brand): r,
      };

      for (final m in _readRows(tables, 'products')) {
        _ensureDefault(m, 'isOutOfStock', false);
        final incoming = Product.fromJson(m);
        final key = _productNaturalKey(incoming.scaleCode, incoming.name, incoming.brand);
        final existing = existingProdById[incoming.id] ?? existingProdByKey[key];

        if (existing == null) {
          await db.into(db.products).insertOnConflictUpdate(incoming);
          existingProdById[incoming.id] = incoming;
          existingProdByKey[key] = incoming;
          applied++;
        } else {
          final remapped = existing.id != incoming.id;
          if (remapped) productIdRemap[incoming.id] = existing.id;

          if (incoming.updatedAt.isAfter(existing.updatedAt)) {
            final toSave = incoming.copyWith(
              id: existing.id,
              qtyPadariaFechados: remapped
                  ? math.max(existing.qtyPadariaFechados, incoming.qtyPadariaFechados)
                  : incoming.qtyPadariaFechados,
              qtyReservaBranco: remapped
                  ? math.max(existing.qtyReservaBranco, incoming.qtyReservaBranco)
                  : incoming.qtyReservaBranco,
              qtyReservaVidro: remapped
                  ? math.max(existing.qtyReservaVidro, incoming.qtyReservaVidro)
                  : incoming.qtyReservaVidro,
            );
            await db.into(db.products).insertOnConflictUpdate(toSave);
            existingProdById[existing.id] = toSave;
            existingProdByKey[key] = toSave;
            applied++;
          } else {
            skipped++;
          }
        }
      }

      // 2. CdReceipts
      final existingCd = {for (final r in await db.select(db.cdReceipts).get()) r.id: r.updatedAt};
      for (final m in _readRows(tables, 'cdReceipts')) {
        final pid = m['productId']?.toString();
        if (pid != null && productIdRemap.containsKey(pid)) m['productId'] = productIdRemap[pid];
        _ensureNullableKey(m, 'expiryDate');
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
        final pid = m['productId']?.toString();
        if (pid != null && productIdRemap.containsKey(pid)) m['productId'] = productIdRemap[pid];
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
      final localCons = await db.select(db.consumables).get();
      final existingConsById = {for (final r in localCons) r.id: r};
      final existingConsByKey = {
        for (final r in localCons) _consumableNaturalKey(r.name, r.category): r,
      };

      for (final m in _readRows(tables, 'consumables')) {
        _ensureNullableKey(m, 'barcode');
        final incoming = Consumable.fromJson(m);
        final key = _consumableNaturalKey(incoming.name, incoming.category);
        final existing = existingConsById[incoming.id] ?? existingConsByKey[key];

        if (existing == null) {
          await db.into(db.consumables).insertOnConflictUpdate(incoming);
          existingConsById[incoming.id] = incoming;
          existingConsByKey[key] = incoming;
          applied++;
        } else {
          final remapped = existing.id != incoming.id;
          if (remapped) consumableIdRemap[incoming.id] = existing.id;

          if (incoming.updatedAt.isAfter(existing.updatedAt)) {
            final toSave = incoming.copyWith(
              id: existing.id,
              sealedQty: remapped ? math.max(existing.sealedQty, incoming.sealedQty) : incoming.sealedQty,
              barcode: Value(
                (incoming.barcode == null || incoming.barcode!.isEmpty)
                    ? existing.barcode
                    : incoming.barcode,
              ),
            );
            await db.into(db.consumables).insertOnConflictUpdate(toSave);
            existingConsById[existing.id] = toSave;
            existingConsByKey[key] = toSave;
            applied++;
          } else {
            skipped++;
          }
        }
      }

      // 5. ConsumableOpenLogs
      final existingConsLogs = {for (final r in await db.select(db.consumableOpenLogs).get()) r.id: r.updatedAt};
      for (final m in _readRows(tables, 'consumableOpenLogs')) {
        final cid = m['consumableId']?.toString();
        if (cid != null && consumableIdRemap.containsKey(cid)) m['consumableId'] = consumableIdRemap[cid];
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
        final pid = m['productId']?.toString();
        if (pid != null && productIdRemap.containsKey(pid)) m['productId'] = productIdRemap[pid];
        _ensureDefault(m, 'isPromo', false);
        _ensureDefault(m, 'promoType', (m['isPromo'] == true) ? 'promocao_empresa' : 'normal');
        _ensureDefault(m, 'shiftTag', 'manha');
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
        final pid = m['productId']?.toString();
        if (pid != null && productIdRemap.containsKey(pid)) m['productId'] = productIdRemap[pid];
        _ensureDefault(m, 'cause', 'Vencida');
        final item = PerdaEntry.fromJson(m);
        final prev = existingPerda[item.id];
        if (prev == null || item.updatedAt.isAfter(prev)) {
          await db.into(db.perdaEntries).insertOnConflictUpdate(item);
          applied++;
        } else {
          skipped++;
        }
      }

      // 9. IndustrialCatalog
      final existingIndCat = {for (final r in await db.select(db.industrialCatalog).get()) r.id: r.updatedAt};
      for (final m in _readRows(tables, 'industrialCatalog')) {
        _ensureDefault(m, 'barcode', '');
        _ensureDefault(m, 'brand', '');
        _ensureDefault(m, 'isActive', true);
        final item = IndustrialCatalogItem.fromJson(m);
        final prev = existingIndCat[item.id];
        if (prev == null || item.updatedAt.isAfter(prev)) {
          await db.into(db.industrialCatalog).insertOnConflictUpdate(item);
          applied++;
        } else {
          skipped++;
        }
      }

      // 10. IndustrialBreads (v9: tolera backups v3..v8 e normaliza status legados)
      final existingInd = {for (final r in await db.select(db.industrialBreads).get()) r.id: r.updatedAt};
      for (final m in _readRows(tables, 'industrialBreads')) {
        _ensureDefault(m, 'barcode', '');
        _ensureDefault(m, 'brand', '');
        _ensureDefault(m, 'status', 'ativo');
        if (m['status'] == 'no_carrinho') m['status'] = 'no_carrinho_pedido';
        if (m['status'] == 'reduzido') m['status'] = 'etiquetado';
        _ensureDefault(m, 'batchOrigin', 'prateleira_inicial');
        _ensureNullableKey(m, 'receivedDate');
        _ensureNullableKey(m, 'receivedQty');
        _ensureNullableKey(m, 'lastCountedQty');
        _ensureNullableKey(m, 'lastCountedAt');
        _ensureNullableKey(m, 'discountEntryQty');
        _ensureNullableKey(m, 'closedAt');
        _ensureDefault(m, 'autoClosed', false);
        final item = IndustrialBread.fromJson(m);
        final prev = existingInd[item.id];
        if (prev == null || item.updatedAt.isAfter(prev)) {
          await db.into(db.industrialBreads).insertOnConflictUpdate(item);
          applied++;
        } else {
          skipped++;
        }
      }

      // 11. CleaningTasks
      final localTasks = await db.select(db.cleaningTasks).get();
      final existingTaskById = {for (final r in localTasks) r.id: r};
      final existingTaskByKey = {
        for (final r in localTasks) _cleaningNaturalKey(r.equipment, r.frequency): r,
      };

      for (final m in _readRows(tables, 'cleaningTasks')) {
        final incoming = CleaningTask.fromJson(m);
        final key = _cleaningNaturalKey(incoming.equipment, incoming.frequency);
        final existing = existingTaskById[incoming.id] ?? existingTaskByKey[key];

        if (existing == null) {
          await db.into(db.cleaningTasks).insertOnConflictUpdate(incoming);
          existingTaskById[incoming.id] = incoming;
          existingTaskByKey[key] = incoming;
          applied++;
        } else {
          if (existing.id != incoming.id) cleaningTaskIdRemap[incoming.id] = existing.id;
          if (incoming.updatedAt.isAfter(existing.updatedAt)) {
            final toSave = incoming.copyWith(id: existing.id);
            await db.into(db.cleaningTasks).insertOnConflictUpdate(toSave);
            existingTaskById[existing.id] = toSave;
            existingTaskByKey[key] = toSave;
            applied++;
          } else {
            skipped++;
          }
        }
      }

      // 12. CleaningLogs
      final existingCleanLogs = {for (final r in await db.select(db.cleaningLogs).get()) r.id: r.updatedAt};
      for (final m in _readRows(tables, 'cleaningLogs')) {
        final tid = m['taskId']?.toString();
        if (tid != null && cleaningTaskIdRemap.containsKey(tid)) m['taskId'] = cleaningTaskIdRemap[tid];
        final item = CleaningLog.fromJson(m);
        final prev = existingCleanLogs[item.id];
        if (prev == null || item.updatedAt.isAfter(prev)) {
          await db.into(db.cleaningLogs).insertOnConflictUpdate(item);
          applied++;
        } else {
          skipped++;
        }
      }

      // 13. StockAlerts
      final existingAlerts = {for (final r in await db.select(db.stockAlerts).get()) r.id: r.updatedAt};
      for (final m in _readRows(tables, 'stockAlerts')) {
        final itemType = m['itemType']?.toString();
        final itemId = m['itemId']?.toString();
        if (itemId != null) {
          if (itemType == 'product' && productIdRemap.containsKey(itemId)) {
            m['itemId'] = productIdRemap[itemId];
          } else if (itemType == 'consumable' && consumableIdRemap.containsKey(itemId)) {
            m['itemId'] = consumableIdRemap[itemId];
          } else if (itemType == 'oil_wash' && cleaningTaskIdRemap.containsKey(itemId)) {
            m['itemId'] = cleaningTaskIdRemap[itemId];
          }
        }
        final item = StockAlert.fromJson(m);
        final prev = existingAlerts[item.id];
        if (prev == null || item.updatedAt.isAfter(prev)) {
          await db.into(db.stockAlerts).insertOnConflictUpdate(item);
          applied++;
        } else {
          skipped++;
        }
      }

      // 14. DailyContexts (v9: tolera backups v4..v8 sem isChurchEvent)
      final existingCtx = {for (final r in await db.select(db.dailyContexts).get()) r.id: r.updatedAt};
      for (final m in _readRows(tables, 'dailyContexts')) {
        _ensureDefault(m, 'weather', 'normal');
        _ensureDefault(m, 'eveningSupervisorDiscount', false);
        _ensureDefault(m, 'isChurchEvent', false);
        _ensureDefault(m, 'isAnomaly', false);
        final item = DailyContext.fromJson(m);
        final prev = existingCtx[item.id];
        if (prev == null || item.updatedAt.isAfter(prev)) {
          await db.into(db.dailyContexts).insertOnConflictUpdate(item);
          applied++;
        } else {
          skipped++;
        }
      }

      // 15. IndustrialPerdaEntries (v7)
      final existingIndPerda = {
        for (final r in await db.select(db.industrialPerdaEntries).get()) r.id: r.updatedAt,
      };
      for (final m in _readRows(tables, 'industrialPerdaEntries')) {
        _ensureDefault(m, 'barcode', '');
        _ensureDefault(m, 'brand', '');
        _ensureDefault(m, 'cause', 'Vencido na prateleira');
        final item = IndustrialPerdaEntry.fromJson(m);
        final prev = existingIndPerda[item.id];
        if (prev == null || item.updatedAt.isAfter(prev)) {
          await db.into(db.industrialPerdaEntries).insertOnConflictUpdate(item);
          applied++;
        } else {
          skipped++;
        }
      }

      // 16. InventoryAudits (v7)
      final existingAudits = {for (final r in await db.select(db.inventoryAudits).get()) r.id: r.updatedAt};
      for (final m in _readRows(tables, 'inventoryAudits')) {
        final itemType = m['itemType']?.toString();
        final itemId = m['itemId']?.toString();
        if (itemId != null) {
          if (itemType == 'product' && productIdRemap.containsKey(itemId)) {
            m['itemId'] = productIdRemap[itemId];
          } else if (itemType == 'consumable' && consumableIdRemap.containsKey(itemId)) {
            m['itemId'] = consumableIdRemap[itemId];
          }
        }
        final item = InventoryAudit.fromJson(m);
        final prev = existingAudits[item.id];
        if (prev == null || item.updatedAt.isAfter(prev)) {
          await db.into(db.inventoryAudits).insertOnConflictUpdate(item);
          applied++;
        } else {
          skipped++;
        }
      }

      // 17. AppSettings (v7)
      final existingSettings = {for (final r in await db.select(db.appSettings).get()) r.key: r.updatedAt};
      for (final m in _readRows(tables, 'appSettings')) {
        final item = AppSetting.fromJson(m);
        final prev = existingSettings[item.key];
        if (prev == null || item.updatedAt.isAfter(prev)) {
          await db.into(db.appSettings).insertOnConflictUpdate(item);
          applied++;
        } else {
          skipped++;
        }
      }

      // 18. FreezerBagConsumptionLogs (v9 — opcional em backups v8)
      final existingBagLogs = {
        for (final r in await db.select(db.freezerBagConsumptionLogs).get()) r.id: r.updatedAt,
      };
      for (final m in _readRows(tables, 'freezerBagConsumptionLogs')) {
        final pid = m['productId']?.toString();
        if (pid != null && productIdRemap.containsKey(pid)) m['productId'] = productIdRemap[pid];
        _ensureDefault(m, 'sourceFreezer', 'padaria');
        _ensureDefault(m, 'reason', 'abrir_pacote');
        _ensureNullableKey(m, 'openPackageId');
        _ensureNullableKey(m, 'cdReceiptId');
        final item = FreezerBagConsumptionLog.fromJson(m);
        final prev = existingBagLogs[item.id];
        if (prev == null || item.updatedAt.isAfter(prev)) {
          await db.into(db.freezerBagConsumptionLogs).insertOnConflictUpdate(item);
          applied++;
        } else {
          skipped++;
        }
      }
    });

    final deduped = await db.deduplicateCatalog();

    if (applied > 0 || deduped > 0) {
      await fileManager.exportDatabaseToFile();
      ref.invalidate(catalogSummaryProvider);
    }

    return SyncMergeResult(
      insertedOrUpdated: applied,
      skippedOlder: skipped,
      mergedAt: DateTime.now(),
    );
  }

  /// Exporta arquivo manual .json diretamente para a pasta Downloads (Android e Windows)
  Future<String> exportManualSyncFile() async {
    final stamp = DateFormat('yyyy-MM-dd_HHmm').format(DateTime.now());
    final fileName = 'padaria_511_sync_$stamp.json';
    final content = await buildSyncJson();

    if (Platform.isAndroid) {
      final publicDownloads = Directory('/storage/emulated/0/Download');
      try {
        if (await publicDownloads.exists()) {
          final directFile = File(p.join(publicDownloads.path, fileName));
          await directFile.writeAsString(content);
          return directFile.path;
        }
      } catch (_) {}

      final savedUri = await FilePicker.saveFile(
        dialogTitle: 'Salvar backup na pasta Downloads',
        fileName: fileName,
        bytes: Uint8List.fromList(utf8.encode(content)),
      );
      if (savedUri == null) {
        throw StateError('Exportação cancelada.');
      }
      return 'Downloads/$fileName';
    }

    final downloadsDir = await getDownloadsDirectory();
    final targetDir = downloadsDir ??
        Directory(p.join((await getApplicationDocumentsDirectory()).path, 'padaria_511', 'sync_manual'));
    if (!await targetDir.exists()) {
      await targetDir.create(recursive: true);
    }

    final outFile = File(p.join(targetDir.path, fileName));
    await outFile.writeAsString(content);
    return outFile.path;
  }

  Future<SyncMergeResult> importManualSyncFile(String filePath) async {
    final file = File(filePath);
    if (!await file.exists()) {
      throw FileSystemException('Arquivo não encontrado.', filePath);
    }
    final raw = await file.readAsString();
    return mergeSyncJson(raw);
  }

  Future<SyncMergeResult> importManualSyncBytes(Uint8List bytes) async {
    final raw = utf8.decode(bytes);
    return mergeSyncJson(raw);
  }
}