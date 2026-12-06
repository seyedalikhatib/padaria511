import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../files/item_file_manager.dart';
import 'app_database.dart';

typedef CatalogSummary = Map<String, int>;

final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});

final itemFileManagerProvider = Provider<ItemFileManager>((ref) {
  final db = ref.watch(appDatabaseProvider);
  return ItemFileManager(db);
});

/// Inicializa o banco + arquivo itens_produtos.txt na abertura do app
final appBootstrapProvider = FutureProvider<String>((ref) async {
  final manager = ref.read(itemFileManagerProvider);
  await manager.initializeAndSync();
  final file = await manager.getItemFile();
  return file.path;
});

/// Contadores reativos para verificação rápida no Painel
final catalogSummaryProvider = FutureProvider<CatalogSummary>((ref) async {
  final db = ref.watch(appDatabaseProvider);
  final products = await db.select(db.products).get();
  final consumables = await db.select(db.consumables).get();
  final cleaning = await db.select(db.cleaningTasks).get();
  return {
    'productsTotal': products.length,
    'productsActive': products.where((p) => p.isActive).length,
    'consumables': consumables.length,
    'cleaningTasks': cleaning.length,
  };
});