import 'dart:convert';
import 'dart:io';
import 'package:drift/drift.dart';
import 'package:excel/excel.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../../data/database/app_database.dart';
import '../../data/database/database_provider.dart';
import 'alerts_service.dart';
import 'production_service.dart';

class ArchiveSummary {
  final String filePath;
  final int fornadaArchived;
  final int perdaArchived;
  final int cleaningArchived;
  final int alertsArchived;
  final bool purgedFromActiveDb;

  const ArchiveSummary({
    required this.filePath,
    required this.fornadaArchived,
    required this.perdaArchived,
    required this.cleaningArchived,
    required this.alertsArchived,
    required this.purgedFromActiveDb,
  });

  int get totalArchived => fornadaArchived + perdaArchived + cleaningArchived + alertsArchived;
}

final exportArchiveServiceProvider = Provider<ExportArchiveService>((ref) {
  final db = ref.watch(appDatabaseProvider);
  return ExportArchiveService(db);
});

class ExportArchiveService {
  final AppDatabase db;

  ExportArchiveService(this.db);

  Future<Directory> _ensureSubdir(String folderName) async {
    final docs = await getApplicationDocumentsDirectory();
    final dir = Directory(p.join(docs.path, 'padaria_511', folderName));
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  /// 1. PDF Inventário Corporativo (formato limpo para auditoria/gerência — total consolidado)
  Future<String> exportCorporateInventoryPdf() async {
    final products = (await db.select(db.products).get()).where((p) => p.isActive).toList()
      ..sort((a, b) => a.name.compareTo(b.name));
    final consumables = await db.select(db.consumables).get()
      ..sort((a, b) => a.category.compareTo(b.category));
    final now = DateTime.now();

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
                  'PADARIA 511 - INVENTARIO CORPORATIVO',
                  style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold, color: PdfColors.red800),
                ),
                pw.Text(
                  'Emitido em ${DateFormat('dd/MM/yyyy HH:mm').format(now)}',
                  style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700),
                ),
              ],
            ),
            pw.Divider(color: PdfColors.grey400),
          ],
        ),
        build: (ctx) => [
          pw.Text('1. PRODUTOS CONGELADOS (TOTAL CONSOLIDADO)',
              style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold)),
          pw.SizedBox(height: 6),
          pw.TableHelper.fromTextArray(
            headerStyle: pw.TextStyle(fontSize: 8.5, fontWeight: pw.FontWeight.bold, color: PdfColors.white),
            headerDecoration: const pw.BoxDecoration(color: PdfColors.red800),
            cellStyle: const pw.TextStyle(fontSize: 8.5),
            headers: const ['Codigo', 'Produto', 'Marca', 'Categoria', 'Total Fechados'],
            data: products.map((prod) {
              final total = prod.qtyPadariaFechados + prod.qtyReservaBranco + prod.qtyReservaVidro;
              return [prod.scaleCode, prod.name, prod.brand, prod.category, '$total pct'];
            }).toList(),
          ),
          pw.SizedBox(height: 14),
          pw.Text('2. CONSUMIVEIS, EMBALAGENS E QUIMICOS',
              style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold)),
          pw.SizedBox(height: 6),
          pw.TableHelper.fromTextArray(
            headerStyle: pw.TextStyle(fontSize: 8.5, fontWeight: pw.FontWeight.bold, color: PdfColors.white),
            headerDecoration: const pw.BoxDecoration(color: PdfColors.blueGrey800),
            cellStyle: const pw.TextStyle(fontSize: 8.5),
            headers: const ['Consumivel', 'Categoria', 'Prioridade', 'Estoque Fechado'],
            data: consumables.map((c) {
              final qtyTxt = c.sealedQty == c.sealedQty.roundToDouble()
                  ? '${c.sealedQty.toInt()}'
                  : c.sealedQty.toStringAsFixed(1);
              return [c.name, c.category, 'P${c.priorityTier}', '$qtyTxt ${c.unitLabel}'];
            }).toList(),
          ),
        ],
      ),
    );

    final bytes = await doc.save();
    final dir = await _ensureSubdir('relatorios_pdf');
    final fileName = 'inventario_corporativo_${DateFormat('yyyy-MM-dd').format(now)}.pdf';
    final file = File(p.join(dir.path, fileName));
    await file.writeAsBytes(bytes);
    await Printing.layoutPdf(name: fileName, onLayout: (format) async => bytes);
    return file.path;
  }

  /// 2. PDF Inventário Equipe (detalhado por 3 Freezers + Pacotes Abertos + Pós Aberto)
  Future<String> exportTeamFreezerInventoryPdf() async {
    final products = (await db.select(db.products).get()).where((p) => p.isActive).toList()
      ..sort((a, b) => a.category.compareTo(b.category));
    final openPkgs = await (db.select(db.openPackages)..where((t) => t.isFinished.equals(false))).get();
    final openCountByProd = <String, int>{};
    for (final pkg in openPkgs) {
      openCountByProd[pkg.productId] = (openCountByProd[pkg.productId] ?? 0) + 1;
    }
    final now = DateTime.now();

    final doc = pw.Document();
    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4.landscape,
        margin: const pw.EdgeInsets.all(22),
        header: (ctx) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text(
                  'PADARIA 511 - INVENTARIO OPERACIONAL DA EQUIPE (3 FREEZERS)',
                  style: pw.TextStyle(fontSize: 13.5, fontWeight: pw.FontWeight.bold, color: PdfColors.red800),
                ),
                pw.Text(
                  'Data: ${DateFormat('dd/MM/yyyy HH:mm').format(now)}',
                  style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700),
                ),
              ],
            ),
            pw.Divider(color: PdfColors.grey400),
          ],
        ),
        build: (ctx) => [
          pw.TableHelper.fromTextArray(
            headerStyle: pw.TextStyle(fontSize: 8.5, fontWeight: pw.FontWeight.bold, color: PdfColors.white),
            headerDecoration: const pw.BoxDecoration(color: PdfColors.red800),
            cellStyle: const pw.TextStyle(fontSize: 8.5),
            headers: const [
              'Cod.',
              'Produto',
              'Marca',
              'Pos Aberto',
              'Padaria (Fech.)',
              'Padaria (Ab.)',
              'Reserva Branco',
              'Reserva Vidro',
              'Total',
            ],
            data: products.map((prod) {
              final ab = openCountByProd[prod.id] ?? 0;
              final total = prod.qtyPadariaFechados + prod.qtyReservaBranco + prod.qtyReservaVidro;
              return [
                prod.scaleCode,
                prod.name,
                prod.brand,
                prod.postOpenCode ?? '-',
                '${prod.qtyPadariaFechados}',
                '$ab',
                '${prod.qtyReservaBranco}',
                '${prod.qtyReservaVidro}',
                '$total',
              ];
            }).toList(),
          ),
        ],
      ),
    );

    final bytes = await doc.save();
    final dir = await _ensureSubdir('relatorios_pdf');
    final fileName = 'inventario_equipe_3freezers_${DateFormat('yyyy-MM-dd').format(now)}.pdf';
    final file = File(p.join(dir.path, fileName));
    await file.writeAsBytes(bytes);
    await Printing.layoutPdf(name: fileName, onLayout: (format) async => bytes);
    return file.path;
  }

  /// 3. Exportação Excel (.xlsx) completa com múltiplas abas
  Future<String> exportExcelWorkbook() async {
    final products = await db.select(db.products).get();
    final consumables = await db.select(db.consumables).get();
    final fornadas = await db.select(db.fornadaEntries).get();
    final perdas = await db.select(db.perdaEntries).get();
    final cleaningTasks = await db.select(db.cleaningTasks).get();
    final cleaningLogs = await db.select(db.cleaningLogs).get();

    final prodMap = {for (final p in products) p.id: p};
    final taskMap = {for (final t in cleaningTasks) t.id: t};

    final excel = Excel.createExcel();

    // Aba Produtos
    final pSheet = excel['Produtos'];
    pSheet.appendRow([
      TextCellValue('Codigo Balanca'),
      TextCellValue('Nome'),
      TextCellValue('Marca'),
      TextCellValue('Categoria'),
      TextCellValue('Padaria Fechados'),
      TextCellValue('Reserva Branco'),
      TextCellValue('Reserva Vidro'),
      TextCellValue('Ativo'),
    ]);
    for (final prod in products) {
      pSheet.appendRow([
        TextCellValue(prod.scaleCode),
        TextCellValue(prod.name),
        TextCellValue(prod.brand),
        TextCellValue(prod.category),
        IntCellValue(prod.qtyPadariaFechados),
        IntCellValue(prod.qtyReservaBranco),
        IntCellValue(prod.qtyReservaVidro),
        TextCellValue(prod.isActive ? 'Sim' : 'Nao'),
      ]);
    }

    // Aba Consumíveis
    final cSheet = excel['Consumiveis'];
    cSheet.appendRow([
      TextCellValue('Nome'),
      TextCellValue('Categoria'),
      TextCellValue('Prioridade'),
      TextCellValue('Qtd Fechada'),
      TextCellValue('Unidade'),
    ]);
    for (final c in consumables) {
      cSheet.appendRow([
        TextCellValue(c.name),
        TextCellValue(c.category),
        IntCellValue(c.priorityTier),
        DoubleCellValue(c.sealedQty),
        TextCellValue(c.unitLabel),
      ]);
    }

    // Aba Fornada
    final fSheet = excel['Fornada'];
    fSheet.appendRow([
      TextCellValue('Data'),
      TextCellValue('Codigo'),
      TextCellValue('Produto'),
      TextCellValue('Marca'),
      TextCellValue('Pacotes'),
      TextCellValue('Bandejas'),
    ]);
    for (final f in fornadas) {
      final prod = prodMap[f.productId];
      fSheet.appendRow([
        TextCellValue(f.entryDate),
        TextCellValue(prod?.scaleCode ?? ''),
        TextCellValue(prod?.name ?? ''),
        TextCellValue(prod?.brand ?? ''),
        IntCellValue(f.retailPacksQty),
        IntCellValue(f.bandejasQty),
      ]);
    }

    // Aba Perda
    final lSheet = excel['Perda'];
    lSheet.appendRow([
      TextCellValue('Data Descarte'),
      TextCellValue('Data Origem/Causa'),
      TextCellValue('Codigo'),
      TextCellValue('Produto'),
      TextCellValue('Pacotes'),
      TextCellValue('Causa'),
      TextCellValue('Observacao'),
    ]);
    for (final l in perdas) {
      final prod = prodMap[l.productId];
      lSheet.appendRow([
        TextCellValue(l.loggedDate),
        TextCellValue(l.originDate),
        TextCellValue(prod?.scaleCode ?? ''),
        TextCellValue(prod?.name ?? ''),
        IntCellValue(l.retailPacksQty),
        TextCellValue(l.cause),
        TextCellValue(l.notes ?? ''),
      ]);
    }

    // Aba Limpeza POP-14
    final clSheet = excel['Limpeza_POP14'];
    clSheet.appendRow([
      TextCellValue('Data'),
      TextCellValue('Equipamento'),
      TextCellValue('Frequencia'),
      TextCellValue('Status'),
      TextCellValue('Nota'),
    ]);
    for (final log in cleaningLogs) {
      final task = taskMap[log.taskId];
      clSheet.appendRow([
        TextCellValue(log.scheduledDate),
        TextCellValue(task?.equipment ?? ''),
        TextCellValue(task?.frequency ?? ''),
        TextCellValue(log.status),
        TextCellValue(log.delayNote ?? ''),
      ]);
    }

    if (excel.tables.containsKey('Sheet1')) {
      excel.delete('Sheet1');
    }

    final bytes = excel.save();
    if (bytes == null) throw StateError('Falha ao gerar arquivo Excel.');

    final dir = await _ensureSubdir('exportacoes');
    final fileName = 'padaria_511_dados_${DateFormat('yyyy-MM-dd_HHmm').format(DateTime.now())}.xlsx';
    final file = File(p.join(dir.path, fileName));
    await file.writeAsBytes(bytes);
    return file.path;
  }

  /// 4. Exportação CSV (padrão UTF-8 com ponto-e-vírgula compatível com Excel PT-BR)
  Future<String> exportCsvBundle() async {
    final dir = await _ensureSubdir('exportacoes');
    final stamp = DateFormat('yyyy-MM-dd_HHmm').format(DateTime.now());
    final bundleDir = Directory(p.join(dir.path, 'csv_$stamp'));
    await bundleDir.create(recursive: true);

    String esc(String? s) {
      final v = (s ?? '').replaceAll('"', '""');
      return '"$v"';
    }

    final products = await db.select(db.products).get();
    final prodMap = {for (final p in products) p.id: p};

    // produtos.csv
    final prodBuf = StringBuffer('codigo_balanca;nome;marca;categoria;padaria;branco;vidro;ativo\n');
    for (final pr in products) {
      prodBuf.writeln(
        '${esc(pr.scaleCode)};${esc(pr.name)};${esc(pr.brand)};${esc(pr.category)};'
        '${pr.qtyPadariaFechados};${pr.qtyReservaBranco};${pr.qtyReservaVidro};${pr.isActive}',
      );
    }
    await File(p.join(bundleDir.path, 'produtos.csv')).writeAsString(prodBuf.toString());

    // fornada.csv
    final fornadas = await db.select(db.fornadaEntries).get();
    final fornBuf = StringBuffer('data;codigo_balanca;produto;marca;pacotes;bandejas\n');
    for (final f in fornadas) {
      final pr = prodMap[f.productId];
      fornBuf.writeln(
        '${esc(f.entryDate)};${esc(pr?.scaleCode)};${esc(pr?.name)};${esc(pr?.brand)};'
        '${f.retailPacksQty};${f.bandejasQty}',
      );
    }
    await File(p.join(bundleDir.path, 'fornada.csv')).writeAsString(fornBuf.toString());

    // perda.csv
    final perdas = await db.select(db.perdaEntries).get();
    final perdBuf = StringBuffer('data_descarte;data_origem;codigo_balanca;produto;pacotes;causa;observacao\n');
    for (final l in perdas) {
      final pr = prodMap[l.productId];
      perdBuf.writeln(
        '${esc(l.loggedDate)};${esc(l.originDate)};${esc(pr?.scaleCode)};${esc(pr?.name)};'
        '${l.retailPacksQty};${esc(l.cause)};${esc(l.notes)}',
      );
    }
    await File(p.join(bundleDir.path, 'perda.csv')).writeAsString(perdBuf.toString());

    return bundleDir.path;
  }

  /// 5. Arquivamento 30 dias (salva registros antigos em JSON e opcionalmente limpa do banco ativo)
  Future<ArchiveSummary> archiveOlderThanDays({
    int days = 30,
    bool purgeFromActiveDb = false,
  }) async {
    final now = DateTime.now();
    final cutoff = DateTime(now.year, now.month, now.day).subtract(Duration(days: days));
    final cutoffIso = formatIsoDate(cutoff);

    final oldFornadas = (await db.select(db.fornadaEntries).get())
        .where((e) => e.entryDate.compareTo(cutoffIso) < 0)
        .toList();
    final oldPerdas = (await db.select(db.perdaEntries).get())
        .where((e) => e.loggedDate.compareTo(cutoffIso) < 0)
        .toList();
    final oldCleaning = (await db.select(db.cleaningLogs).get())
        .where((e) => e.scheduledDate.compareTo(cutoffIso) < 0)
        .toList();
    final oldAlerts = (await db.select(db.stockAlerts).get())
        .where((e) => e.status == kAlertStatusResolvido && e.updatedAt.isBefore(cutoff))
        .toList();

    final payload = {
      'archivedAt': now.toIso8601String(),
      'cutoffDate': cutoffIso,
      'fornadaEntries': oldFornadas.map((e) => e.toJson()).toList(),
      'perdaEntries': oldPerdas.map((e) => e.toJson()).toList(),
      'cleaningLogs': oldCleaning.map((e) => e.toJson()).toList(),
      'resolvedAlerts': oldAlerts.map((e) => e.toJson()).toList(),
    };

    final dir = await _ensureSubdir('arquivos');
    final fileName = 'arquivo_${days}d_${DateFormat('yyyy-MM-dd_HHmm').format(now)}.json';
    final outFile = File(p.join(dir.path, fileName));
    await outFile.writeAsString(const JsonEncoder.withIndent('  ').convert(payload));

    if (purgeFromActiveDb) {
      await db.transaction(() async {
        for (final f in oldFornadas) {
          await (db.delete(db.fornadaEntries)..where((t) => t.id.equals(f.id))).go();
        }
        for (final l in oldPerdas) {
          await (db.delete(db.perdaEntries)..where((t) => t.id.equals(l.id))).go();
        }
        for (final c in oldCleaning) {
          await (db.delete(db.cleaningLogs)..where((t) => t.id.equals(c.id))).go();
        }
        for (final a in oldAlerts) {
          await (db.delete(db.stockAlerts)..where((t) => t.id.equals(a.id))).go();
        }
      });
    }

    return ArchiveSummary(
      filePath: outFile.path,
      fornadaArchived: oldFornadas.length,
      perdaArchived: oldPerdas.length,
      cleaningArchived: oldCleaning.length,
      alertsArchived: oldAlerts.length,
      purgedFromActiveDb: purgeFromActiveDb,
    );
  }
}