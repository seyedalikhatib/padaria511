import 'dart:io';
import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:uuid/uuid.dart';
import '../../data/database/app_database.dart';
import '../../data/database/database_provider.dart';
import 'notification_service.dart';

const _uuid = Uuid();

/// Fluxo completo de Pães Industriais próximos do vencimento:
/// 1) ativo        -> Na prateleira normal
/// 2) no_carrinho  -> Movido para o Carrinho de Desconto Próximo de Vencimento (aguardando etiqueta)
/// 3) reduzido     -> Preço Reduzido aplicado no carrinho
/// 4) vendido      -> Vendido (0 perda) — encerrado sem perda
///    retirado     -> Retirado / Perda — encerrado com registro em Perda Ind.
const String kIndustrialStatusAtivo = 'ativo';
const String kIndustrialStatusCarrinho = 'no_carrinho';
const String kIndustrialStatusReduzido = 'reduzido';
const String kIndustrialStatusVendido = 'vendido';
const String kIndustrialStatusRetirado = 'retirado';

bool isIndustrialBatchClosed(String status) =>
    status == kIndustrialStatusRetirado || status == kIndustrialStatusVendido;

const String kIndustrialCauseVencido = 'Vencido na prateleira';
const List<String> kIndustrialPerdaCauses = [
  kIndustrialCauseVencido,
  'Avaria / Embalagem rasgada',
  'Defeito de fabricação / Mofo',
  'Outro',
];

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

/// Lotes de Pães Industriais ordenados pela Data de Validade (DV) mais próxima
final industrialBreadsStreamProvider = StreamProvider<List<IndustrialBread>>((ref) {
  final db = ref.watch(appDatabaseProvider);
  final query = db.select(db.industrialBreads)
    ..orderBy([
      (t) => OrderingTerm.asc(t.expiryDate),
      (t) => OrderingTerm.asc(t.name),
    ]);
  return query.watch();
});

/// Registros de Perda exclusivos de Pães Industriais (mais recentes primeiro)
final industrialPerdaStreamProvider = StreamProvider<List<IndustrialPerdaEntry>>((ref) {
  final db = ref.watch(appDatabaseProvider);
  final query = db.select(db.industrialPerdaEntries)
    ..orderBy([
      (t) => OrderingTerm.desc(t.loggedDate),
      (t) => OrderingTerm.desc(t.updatedAt),
    ]);
  return query.watch();
});

class IndustrialBreadService {
  final AppDatabase db;

  IndustrialBreadService(this.db);

  String _todayIso() => DateFormat('yyyy-MM-dd').format(DateTime.now());

  DateTime _parseIso(String iso) {
    final parts = iso.split('-');
    return DateTime(int.parse(parts[0]), int.parse(parts[1]), int.parse(parts[2]));
  }

  /// Registra uma perda exclusiva da seção de Pães Industriais (separada da Padaria Fp)
  Future<void> logIndustrialPerda({
    IndustrialCatalogItem? catalogItem,
    IndustrialBread? fromBatch,
    String? name,
    String? brand,
    String? barcode,
    required int quantity,
    required String cause,
    String? expiryDateIso,
    String? loggedDateIso,
    String? notes,
  }) async {
    if (quantity <= 0) return;
    final now = DateTime.now();
    final resolvedName = (name ?? fromBatch?.name ?? catalogItem?.name ?? '').trim();
    if (resolvedName.isEmpty) return;

    final resolvedBrand = (brand ?? fromBatch?.brand ?? catalogItem?.brand ?? '').trim().toUpperCase();
    final resolvedBarcode = (barcode ?? fromBatch?.barcode ?? catalogItem?.barcode ?? '').trim();
    final cleanNotes = (notes == null || notes.trim().isEmpty) ? null : notes.trim();

    await db.into(db.industrialPerdaEntries).insert(
          IndustrialPerdaEntriesCompanion.insert(
            id: _uuid.v4(),
            catalogId: Value(catalogItem?.id ?? fromBatch?.catalogId),
            breadBatchId: Value(fromBatch?.id),
            barcode: Value(resolvedBarcode),
            name: resolvedName,
            brand: Value(resolvedBrand),
            quantity: quantity.clamp(1, 9999),
            cause: Value(cause),
            expiryDate: Value(expiryDateIso ?? fromBatch?.expiryDate),
            loggedDate: loggedDateIso ?? _todayIso(),
            notes: Value(cleanNotes),
            updatedAt: Value(now),
          ),
        );
  }

  /// Exclui um registro de Perda Industrial
  Future<void> deleteIndustrialPerda(String id) async {
    await (db.delete(db.industrialPerdaEntries)..where((t) => t.id.equals(id))).go();
  }

  /// Encerra um lote do fluxo de desconto com desfecho explícito:
  /// - 100% vendido (lossQty == 0): marca 'vendido' (0 perda — sem lançar Perda Ind.)
  /// - 100% perda (soldQty == 0): marca 'retirado' e registra em Perda Ind.
  /// - Parcial (soldQty > 0 e lossQty > 0): marca 'vendido' com quantity = soldQty
  ///   e registra exatamente lossQty unidades em Perda Ind.
  Future<void> finalizeBatchOutcome({
    required IndustrialBread batch,
    required int soldQty,
    required int lossQty,
    String lossCause = kIndustrialCauseVencido,
    String? loggedDateIso,
    String? notes,
  }) async {
    final safeSold = soldQty.clamp(0, 9999);
    final safeLoss = lossQty.clamp(0, 9999);
    final now = DateTime.now();

    await db.transaction(() async {
      if (safeLoss == 0) {
        await (db.update(db.industrialBreads)..where((t) => t.id.equals(batch.id))).write(
          IndustrialBreadsCompanion(
            status: const Value(kIndustrialStatusVendido),
            quantity: Value(safeSold > 0 ? safeSold : batch.quantity),
            updatedAt: Value(now),
          ),
        );
      } else if (safeSold == 0) {
        await (db.update(db.industrialBreads)..where((t) => t.id.equals(batch.id))).write(
          IndustrialBreadsCompanion(
            status: const Value(kIndustrialStatusRetirado),
            quantity: Value(safeLoss),
            updatedAt: Value(now),
          ),
        );
        await logIndustrialPerda(
          fromBatch: batch,
          quantity: safeLoss,
          cause: lossCause,
          loggedDateIso: loggedDateIso,
          notes: notes,
        );
      } else {
        await (db.update(db.industrialBreads)..where((t) => t.id.equals(batch.id))).write(
          IndustrialBreadsCompanion(
            status: const Value(kIndustrialStatusVendido),
            quantity: Value(safeSold),
            updatedAt: Value(now),
          ),
        );
        final cleanNote = (notes == null || notes.trim().isEmpty) ? '' : ' • ${notes.trim()}';
        await logIndustrialPerda(
          fromBatch: batch,
          quantity: safeLoss,
          cause: lossCause,
          loggedDateIso: loggedDateIso,
          notes: 'Parcial desconto: $safeSold un. vendidas, $safeLoss un. perda$cleanNote',
        );
      }
    });

    await NotificationService.instance.rescheduleAll(db);
  }

  /// Filtra lotes ativos (não vendidos e não retirados) vencidos ou vencendo em até [maxDaysAhead] dias
  List<IndustrialBread> filterNearExpiryBatches(
    List<IndustrialBread> all, {
    int maxDaysAhead = 5,
  }) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final result = all.where((b) {
      if (isIndustrialBatchClosed(b.status) || b.quantity <= 0) return false;
      final days = _parseIso(b.expiryDate).difference(today).inDays;
      return days <= maxDaysAhead;
    }).toList()
      ..sort((a, b) {
        final dvCmp = a.expiryDate.compareTo(b.expiryDate);
        if (dvCmp != 0) return dvCmp;
        final brandCmp = a.brand.compareTo(b.brand);
        if (brandCmp != 0) return brandCmp;
        return a.name.compareTo(b.name);
      });
    return result;
  }

  /// Gera Relatório PDF de Pães Industriais Vencidos e Próximos do Vencimento (Windows & Android)
  Future<String> exportNearExpiryPdfReport({int maxDaysAhead = 5}) async {
    final all = await db.select(db.industrialBreads).get();
    final batches = filterNearExpiryBatches(all, maxDaysAhead: maxDaysAhead);

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final brDate = DateFormat('dd/MM/yyyy');
    final brDateTime = DateFormat('dd/MM/yyyy HH:mm');

    int expiredCount = 0;
    int urgentCount = 0;
    int soonCount = 0;
    int totalUnits = 0;

    for (final b in batches) {
      final days = _parseIso(b.expiryDate).difference(today).inDays;
      totalUnits += b.quantity;
      if (days < 0) {
        expiredCount++;
      } else if (days <= 2) {
        urgentCount++;
      } else {
        soonCount++;
      }
    }

    String urgencyLabel(int days) {
      if (days < 0) return 'VENCIDO (${days.abs()}d atras)';
      if (days == 0) return 'VENCE HOJE';
      if (days <= 2) return 'URGENTE (${days}d)';
      return 'PROXIMO (${days}d)';
    }

    String recommendedAction(IndustrialBread b, int days) {
      if (days < 0) return 'RETIRAR / REGISTRAR PERDA';
      if (b.status == kIndustrialStatusReduzido) return 'Preco Reduzido (acompanhar venda)';
      if (b.status == kIndustrialStatusCarrinho) return 'No Carrinho (aplicar desconto)';
      if (days <= 2) return 'Mover p/ Carrinho Desconto';
      return 'Monitorar prateleira';
    }

    final doc = pw.Document();

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(26),
        header: (ctx) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text(
                  'PADARIA 511 - PAES INDUSTRIAIS PROXIMOS DO VENCIMENTO',
                  style: pw.TextStyle(
                    fontSize: 13.5,
                    fontWeight: pw.FontWeight.bold,
                    color: PdfColors.red800,
                  ),
                ),
                pw.Text(
                  'Emitido em ${brDateTime.format(now)}',
                  style: const pw.TextStyle(fontSize: 8.5, color: PdfColors.grey700),
                ),
              ],
            ),
            pw.SizedBox(height: 4),
            pw.Text(
              'Janela do relatorio: Vencidos e vencendo em ate $maxDaysAhead dias | '
              'Total: ${batches.length} lote(s) ($totalUnits un.) | '
              'Vencidos: $expiredCount | Urgentes (<=2d): $urgentCount | Proximos: $soonCount',
              style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey800),
            ),
            pw.Divider(color: PdfColors.grey400),
          ],
        ),
        build: (ctx) => [
          if (batches.isEmpty)
            pw.Padding(
              padding: const pw.EdgeInsets.symmetric(vertical: 28),
              child: pw.Text(
                'Nenhum lote de pao industrial vencido ou proximo do vencimento (ate $maxDaysAhead dias).',
                style: const pw.TextStyle(fontSize: 11),
              ),
            )
          else
            pw.TableHelper.fromTextArray(
              headerStyle: pw.TextStyle(
                fontSize: 8.8,
                fontWeight: pw.FontWeight.bold,
                color: PdfColors.white,
              ),
              headerDecoration: const pw.BoxDecoration(color: PdfColors.red800),
              cellStyle: const pw.TextStyle(fontSize: 8.5),
              cellAlignment: pw.Alignment.centerLeft,
              columnWidths: {
                0: const pw.FixedColumnWidth(78),
                1: const pw.FixedColumnWidth(62),
                2: const pw.FlexColumnWidth(2.1),
                3: const pw.FixedColumnWidth(74),
                4: const pw.FixedColumnWidth(32),
                5: const pw.FixedColumnWidth(58),
                6: const pw.FlexColumnWidth(1.5),
              },
              headers: const ['Urgencia', 'Marca', 'Produto', 'EAN', 'Qtd', 'DV', 'Acao'],
              data: batches.map((b) {
                final exp = _parseIso(b.expiryDate);
                final days = exp.difference(today).inDays;
                return [
                  urgencyLabel(days),
                  b.brand.isEmpty ? '-' : b.brand,
                  b.name,
                  b.barcode.isEmpty ? '-' : b.barcode,
                  '${b.quantity}',
                  brDate.format(exp),
                  recommendedAction(b, days),
                ];
              }).toList(),
            ),
          pw.SizedBox(height: 22),
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text(
                'Loja 511 - Controle de Validade (DV)',
                style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold),
              ),
              pw.Text(
                'Conferencia: _____________________________',
                style: const pw.TextStyle(fontSize: 9),
              ),
            ],
          ),
        ],
      ),
    );

    final bytes = await doc.save();
    final fileName = 'industriais_vencimento_${DateFormat('yyyy-MM-dd_HHmm').format(now)}.pdf';

    Directory targetDir;
    if (Platform.isAndroid) {
      final publicDownloads = Directory('/storage/emulated/0/Download');
      if (await publicDownloads.exists()) {
        targetDir = publicDownloads;
      } else {
        final docs = await getApplicationDocumentsDirectory();
        targetDir = Directory(p.join(docs.path, 'padaria_511', 'relatorios_pdf'));
      }
    } else {
      final downloads = await getDownloadsDirectory();
      targetDir = downloads ??
          Directory(p.join((await getApplicationDocumentsDirectory()).path, 'padaria_511', 'relatorios_pdf'));
    }

    if (!await targetDir.exists()) {
      await targetDir.create(recursive: true);
    }

    String savedPath = fileName;
    try {
      final outFile = File(p.join(targetDir.path, fileName));
      await outFile.writeAsBytes(bytes);
      savedPath = outFile.path;
    } catch (_) {
      final docs = await getApplicationDocumentsDirectory();
      final fallbackDir = Directory(p.join(docs.path, 'padaria_511', 'relatorios_pdf'));
      if (!await fallbackDir.exists()) await fallbackDir.create(recursive: true);
      final outFile = File(p.join(fallbackDir.path, fileName));
      await outFile.writeAsBytes(bytes);
      savedPath = outFile.path;
    }

    await Printing.layoutPdf(
      name: fileName,
      onLayout: (format) async => bytes,
    );

    return savedPath;
  }

  /// Busca produto no catálogo industrial pelo código de barras (EAN)
  Future<IndustrialCatalogItem?> findCatalogByBarcode(String barcode) async {
    final clean = barcode.trim();
    if (clean.isEmpty) return null;
    final rows = await (db.select(db.industrialCatalog)
          ..where((t) => t.barcode.equals(clean) & t.isActive.equals(true)))
        .get();
    return rows.isEmpty ? null : rows.first;
  }

  /// Cria ou edita um produto permanente no Catálogo Industrial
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

  Future<void> deleteCatalogItem(String id) async {
    await (db.update(db.industrialCatalog)..where((t) => t.id.equals(id))).write(
      IndustrialCatalogCompanion(
        isActive: const Value(false),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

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
              t.status.isNotIn(const [kIndustrialStatusRetirado, kIndustrialStatusVendido])))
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
        await NotificationService.instance.rescheduleAll(db);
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
      final current =
          await (db.select(db.industrialBreads)..where((t) => t.id.equals(existingBatchId))).getSingleOrNull();
      final enteringReduced = status == kIndustrialStatusReduzido && current?.reducedAt == null;

      await (db.update(db.industrialBreads)..where((t) => t.id.equals(existingBatchId))).write(
        IndustrialBreadsCompanion(
          catalogId: Value(cat.id),
          barcode: Value(cat.barcode),
          name: Value(cat.name),
          brand: Value(cat.brand),
          quantity: Value(safeQty),
          initialQty: enteringReduced ? Value(safeQty) : const Value.absent(),
          expiryDate: Value(expiryDateIso),
          status: Value(status),
          reducedAt: enteringReduced ? Value(_todayIso()) : const Value.absent(),
          updatedAt: Value(now),
        ),
      );
    }

    await NotificationService.instance.rescheduleAll(db);
  }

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

  Future<void> adjustQuantity(IndustrialBread item, int delta) async {
    final nextQty = (item.quantity + delta).clamp(0, 9999);
    await (db.update(db.industrialBreads)..where((t) => t.id.equals(item.id))).write(
      IndustrialBreadsCompanion(
        quantity: Value(nextQty),
        updatedAt: Value(DateTime.now()),
      ),
    );
    await NotificationService.instance.rescheduleAll(db);
  }

  Future<void> updateStatus(IndustrialBread item, String newStatus) async {
    final enteringReduced = newStatus == kIndustrialStatusReduzido && item.reducedAt == null;
    await (db.update(db.industrialBreads)..where((t) => t.id.equals(item.id))).write(
      IndustrialBreadsCompanion(
        status: Value(newStatus),
        initialQty: enteringReduced ? Value(item.quantity) : const Value.absent(),
        reducedAt: enteringReduced ? Value(_todayIso()) : const Value.absent(),
        updatedAt: Value(DateTime.now()),
      ),
    );
    await NotificationService.instance.rescheduleAll(db);
  }

  Future<void> deleteBread(String id) async {
    await (db.delete(db.industrialBreads)..where((t) => t.id.equals(id))).go();
    await NotificationService.instance.rescheduleAll(db);
  }
}