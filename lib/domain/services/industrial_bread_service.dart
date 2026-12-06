import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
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

/// Lista reativa de Pães Industriais ordenada pela Data de Validade (DV) mais próxima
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

  /// Cria ou atualiza um lote de Pão Industrial na prateleira
  Future<void> saveBread({
    String? existingId,
    required String barcode,
    required String name,
    required String brand,
    required int quantity,
    required String expiryDateIso,
    String status = kIndustrialStatusAtivo,
  }) async {
    final now = DateTime.now();
    final cleanBarcode = barcode.trim();
    final cleanName = name.trim();
    final cleanBrand = brand.trim().toUpperCase();

    if (existingId == null) {
      await db.into(db.industrialBreads).insert(
            IndustrialBreadsCompanion.insert(
              id: _uuid.v4(),
              barcode: cleanBarcode,
              name: cleanName,
              brand: Value(cleanBrand),
              quantity: quantity.clamp(0, 9999),
              expiryDate: expiryDateIso,
              status: Value(status),
              updatedAt: Value(now),
            ),
          );
    } else {
      await (db.update(db.industrialBreads)..where((t) => t.id.equals(existingId))).write(
        IndustrialBreadsCompanion(
          barcode: Value(cleanBarcode),
          name: Value(cleanName),
          brand: Value(cleanBrand),
          quantity: Value(quantity.clamp(0, 9999)),
          expiryDate: Value(expiryDateIso),
          status: Value(status),
          updatedAt: Value(now),
        ),
      );
    }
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

  /// Atualiza status: 'ativo', 'reduzido' (Preço Reduzido) ou 'retirado'
  Future<void> updateStatus(IndustrialBread item, String newStatus) async {
    await (db.update(db.industrialBreads)..where((t) => t.id.equals(item.id))).write(
      IndustrialBreadsCompanion(
        status: Value(newStatus),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  /// Exclui um registro de Pão Industrial
  Future<void> deleteBread(String id) async {
    await (db.delete(db.industrialBreads)..where((t) => t.id.equals(id))).go();
  }
}