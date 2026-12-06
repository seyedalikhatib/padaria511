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
import '../../data/files/item_file_manager.dart';
import 'production_service.dart';

const _uuid = Uuid();

const String kCleaningStatusDone = 'concluido';
const String kCleaningStatusDelayed = 'atrasado';
const String kCleaningStatusDayOff = 'folga';

const Map<String, String> kCleaningFrequencyLabels = {
  'diaria': 'Diária',
  'semanal': 'Semanal',
  'quinzenal': 'Quinzenal',
  'mensal': 'Mensal',
};

final cleaningServiceProvider = Provider<CleaningService>((ref) {
  final db = ref.watch(appDatabaseProvider);
  final fileManager = ref.watch(itemFileManagerProvider);
  return CleaningService(db, fileManager);
});

/// Lista reativa das tarefas POP-14 cadastradas
final cleaningTasksStreamProvider = StreamProvider<List<CleaningTask>>((ref) {
  final db = ref.watch(appDatabaseProvider);
  final query = db.select(db.cleaningTasks)
    ..where((t) => t.isActive.equals(true))
    ..orderBy([(t) => OrderingTerm.asc(t.equipment)]);
  return query.watch();
});

/// Histórico completo de logs de limpeza (mais recentes primeiro)
final allCleaningLogsStreamProvider = StreamProvider<List<CleaningLog>>((ref) {
  final db = ref.watch(appDatabaseProvider);
  final query = db.select(db.cleaningLogs)
    ..orderBy([
      (t) => OrderingTerm.desc(t.scheduledDate),
      (t) => OrderingTerm.desc(t.loggedAt),
    ]);
  return query.watch();
});

class CleaningService {
  final AppDatabase db;
  final ItemFileManager fileManager;

  CleaningService(this.db, this.fileManager);

  /// Retorna o log relevante para uma tarefa considerando sua frequência e a data selecionada
  CleaningLog? findRelevantLog({
    required CleaningTask task,
    required List<CleaningLog> allLogs,
    required DateTime selectedDate,
  }) {
    final targetIso = formatIsoDate(selectedDate);
    final taskLogs = allLogs.where((l) => l.taskId == task.id).toList();
    if (taskLogs.isEmpty) return null;

    if (task.frequency == 'diaria') {
      for (final log in taskLogs) {
        if (log.scheduledDate == targetIso) return log;
      }
      return null;
    }

    if (task.frequency == 'semanal') {
      // Semana corrente (segunda a domingo) contendo selectedDate
      final startOfWeek = DateTime(selectedDate.year, selectedDate.month, selectedDate.day)
          .subtract(Duration(days: selectedDate.weekday - 1));
      final endOfWeek = startOfWeek.add(const Duration(days: 6));
      for (final log in taskLogs) {
        final dt = parseIsoDate(log.scheduledDate);
        if (!dt.isBefore(startOfWeek) && !dt.isAfter(endOfWeek)) return log;
      }
      return null;
    }

    if (task.frequency == 'quinzenal') {
      // Últimos 15 dias até selectedDate
      final windowStart = DateTime(selectedDate.year, selectedDate.month, selectedDate.day)
          .subtract(const Duration(days: 14));
      final windowEnd = DateTime(selectedDate.year, selectedDate.month, selectedDate.day);
      for (final log in taskLogs) {
        final dt = parseIsoDate(log.scheduledDate);
        if (!dt.isBefore(windowStart) && !dt.isAfter(windowEnd)) return log;
      }
      return null;
    }

    // mensal: mesmo mês/ano de selectedDate
    final monthPrefix = DateFormat('yyyy-MM').format(selectedDate);
    for (final log in taskLogs) {
      if (log.scheduledDate.startsWith(monthPrefix)) return log;
    }
    return null;
  }

  /// Registra (ou substitui na mesma data) o status de uma tarefa POP-14
  /// Para o Recipiente de Óleo, permite dar baixa opcional de 1 Embalagem de Bolo se substituída
  Future<void> logTaskStatus({
    required CleaningTask task,
    required String scheduledDateIso,
    required String status, // concluido, atrasado, folga
    String? delayNote,
    bool deductBoloPackaging = false,
  }) async {
    final now = DateTime.now();
    final cleanNote = (delayNote == null || delayNote.trim().isEmpty) ? null : delayNote.trim();

    await db.transaction(() async {
      // Remove eventual log duplicado da mesma tarefa na mesma data
      await (db.delete(db.cleaningLogs)
            ..where((t) => t.taskId.equals(task.id) & t.scheduledDate.equals(scheduledDateIso)))
          .go();

      await db.into(db.cleaningLogs).insert(
            CleaningLogsCompanion.insert(
              id: _uuid.v4(),
              taskId: task.id,
              scheduledDate: scheduledDateIso,
              status: status,
              delayNote: Value(cleanNote),
              loggedAt: Value(now),
              updatedAt: Value(now),
            ),
          );

      if (deductBoloPackaging && status == kCleaningStatusDone) {
        final consumables = await db.select(db.consumables).get();
        for (final c in consumables) {
          if (c.name.toLowerCase().contains('embalagem bolo')) {
            await (db.update(db.consumables)..where((t) => t.id.equals(c.id))).write(
              ConsumablesCompanion(
                sealedQty: Value((c.sealedQty - 1.0).clamp(0.0, 99999.0)),
                updatedAt: Value(now),
              ),
            );
            break;
          }
        }
      }
    });

    if (deductBoloPackaging && status == kCleaningStatusDone) {
      await fileManager.exportDatabaseToFile();
    }
  }

  /// Desfaz / remove um registro de limpeza
  Future<void> deleteLog(String logId) async {
    await (db.delete(db.cleaningLogs)..where((t) => t.id.equals(logId))).go();
  }

  /// Gera PDF de Auditoria POP-14 (pt-BR), salva em Documents/padaria_511/relatorios_pdf e abre prévia
  Future<String> exportAuditPdf({required int lastDays}) async {
    final tasks = await db.select(db.cleaningTasks).get();
    final taskMap = {for (final t in tasks) t.id: t};

    final now = DateTime.now();
    final cutoff = DateTime(now.year, now.month, now.day).subtract(Duration(days: lastDays - 1));
    final allLogs = await (db.select(db.cleaningLogs)
          ..orderBy([
            (t) => OrderingTerm.desc(t.scheduledDate),
            (t) => OrderingTerm.desc(t.loggedAt),
          ]))
        .get();

    final periodLogs = allLogs.where((l) => !parseIsoDate(l.scheduledDate).isBefore(cutoff)).toList();

    final brDate = DateFormat('dd/MM/yyyy');
    final brDateTime = DateFormat('dd/MM/yyyy HH:mm');

    String statusLabel(String s) {
      return switch (s) {
        kCleaningStatusDone => 'Concluido',
        kCleaningStatusDelayed => 'Atrasado / Adiado',
        kCleaningStatusDayOff => 'Folga',
        _ => s,
      };
    }

    final doc = pw.Document();

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(28),
        header: (ctx) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text(
                  'PADARIA 511 - AUDITORIA DE LIMPEZA (POP-14)',
                  style: pw.TextStyle(
                    fontSize: 15,
                    fontWeight: pw.FontWeight.bold,
                    color: PdfColors.red800,
                  ),
                ),
                pw.Text(
                  'Emitido em ${brDateTime.format(now)}',
                  style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700),
                ),
              ],
            ),
            pw.SizedBox(height: 4),
            pw.Text(
              'Periodo: ${brDate.format(cutoff)} a ${brDate.format(now)} (ultimos $lastDays dias) | EPI obrigatorio: Luvas descartaveis',
              style: const pw.TextStyle(fontSize: 9.5, color: PdfColors.grey800),
            ),
            pw.Divider(color: PdfColors.grey400),
          ],
        ),
        build: (ctx) => [
          if (periodLogs.isEmpty)
            pw.Padding(
              padding: const pw.EdgeInsets.symmetric(vertical: 24),
              child: pw.Text(
                'Nenhum registro de limpeza encontrado neste periodo.',
                style: const pw.TextStyle(fontSize: 11),
              ),
            )
          else
            pw.TableHelper.fromTextArray(
              headerStyle: pw.TextStyle(
                fontSize: 9.5,
                fontWeight: pw.FontWeight.bold,
                color: PdfColors.white,
              ),
              headerDecoration: const pw.BoxDecoration(color: PdfColors.red800),
              cellStyle: const pw.TextStyle(fontSize: 9),
              cellAlignment: pw.Alignment.centerLeft,
              columnWidths: {
                0: const pw.FixedColumnWidth(64),
                1: const pw.FlexColumnWidth(2.2),
                2: const pw.FixedColumnWidth(66),
                3: const pw.FixedColumnWidth(84),
                4: const pw.FlexColumnWidth(2.6),
              },
              headers: const ['Data', 'Equipamento', 'Frequencia', 'Status', 'Observacao / Motivo Atraso'],
              data: periodLogs.map((log) {
                final task = taskMap[log.taskId];
                final freq = kCleaningFrequencyLabels[task?.frequency] ?? (task?.frequency ?? '-');
                return [
                  brDate.format(parseIsoDate(log.scheduledDate)),
                  task?.equipment ?? 'Tarefa',
                  freq,
                  statusLabel(log.status),
                  log.delayNote ?? '-',
                ];
              }).toList(),
            ),
          pw.SizedBox(height: 24),
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text(
                'Total de registros no periodo: ${periodLogs.length}',
                style: pw.TextStyle(fontSize: 9.5, fontWeight: pw.FontWeight.bold),
              ),
              pw.Text(
                'Assinatura Responsavel Padaria: ___________________________',
                style: const pw.TextStyle(fontSize: 9.5),
              ),
            ],
          ),
        ],
      ),
    );

    final bytes = await doc.save();

    final dir = await getApplicationDocumentsDirectory();
    final pdfDir = Directory(p.join(dir.path, 'padaria_511', 'relatorios_pdf'));
    if (!await pdfDir.exists()) {
      await pdfDir.create(recursive: true);
    }

    final fileName = 'auditoria_limpeza_pop14_${DateFormat('yyyy-MM-dd').format(now)}.pdf';
    final outFile = File(p.join(pdfDir.path, fileName));
    await outFile.writeAsBytes(bytes);

    await Printing.layoutPdf(
      name: fileName,
      onLayout: (format) async => bytes,
    );

    return outFile.path;
  }
}