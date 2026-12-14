import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/database/app_database.dart';
import '../../../data/database/database_provider.dart';
import '../../../domain/services/cleaning_service.dart';
import '../../../domain/services/production_service.dart';
import '../../shared/confirm_delete_dialog.dart';
import '../../shared/ui_kit.dart';

class AndroidCleaningScreen extends ConsumerStatefulWidget {
  const AndroidCleaningScreen({super.key});

  @override
  ConsumerState<AndroidCleaningScreen> createState() => _AndroidCleaningScreenState();
}

class _AndroidCleaningScreenState extends ConsumerState<AndroidCleaningScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  DateTime _selectedDate = DateTime.now();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<CleaningLog?> _findExactDayLog(String taskId, String dateIso) async {
    final db = ref.read(appDatabaseProvider);
    final rows = await db.select(db.cleaningLogs).get();
    for (final l in rows) {
      if (l.taskId == taskId && l.scheduledDate == dateIso) return l;
    }
    return null;
  }

  Future<void> _undoCleaningChange(CleaningTask task, String dateIso, CleaningLog? previousLog) async {
    final service = ref.read(cleaningServiceProvider);
    if (previousLog != null) {
      await service.logTaskStatus(
        task: task,
        scheduledDateIso: dateIso,
        status: previousLog.status,
        delayNote: previousLog.delayNote,
      );
    } else {
      final created = await _findExactDayLog(task.id, dateIso);
      if (created != null) {
        await service.deleteLog(created.id);
      }
    }
  }

  Future<void> _markDone(CleaningTask task) async {
    HapticFeedback.lightImpact();
    final dateIso = formatIsoDate(_selectedDate);
    final prevLog = await _findExactDayLog(task.id, dateIso);
    final isOil = task.equipment.toLowerCase().contains('óleo');

    if (!isOil) {
      await ref.read(cleaningServiceProvider).logTaskStatus(
            task: task,
            scheduledDateIso: dateIso,
            status: kCleaningStatusDone,
          );
      if (mounted) {
        showUndoSnackBar(
          context,
          message: '${task.equipment} concluída!',
          undoConfirmedMessage: 'Registro de ${task.equipment} desfeito.',
          backgroundColor: AppColors.success,
          onUndo: () => _undoCleaningChange(task, dateIso, prevLog),
        );
      }
      return;
    }

    bool replaced = false;
    if (!mounted) return;
    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          title: Text(task.equipment),
          content: CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            value: replaced,
            onChanged: (v) => setD(() => replaced = v ?? false),
            title: const Text('Substituí a Embalagem de Bolo (-1 no Inventário)', style: TextStyle(fontSize: 13)),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
            FilledButton(
              onPressed: () async {
                await ref.read(cleaningServiceProvider).logTaskStatus(
                      task: task,
                      scheduledDateIso: dateIso,
                      status: kCleaningStatusDone,
                      delayNote: replaced ? 'Recipiente substituído (-1 Embalagem de Bolo)' : null,
                      deductBoloPackaging: replaced,
                    );
                if (ctx.mounted) Navigator.pop(ctx);
                if (mounted) {
                  showUndoSnackBar(
                    context,
                    message: replaced
                        ? '${task.equipment} concluída (-1 Emb. Bolo).'
                        : '${task.equipment} concluída!',
                    undoConfirmedMessage: 'Registro de ${task.equipment} desfeito.',
                    backgroundColor: AppColors.success,
                    onUndo: () => _undoCleaningChange(task, dateIso, prevLog),
                  );
                }
              },
              child: const Text('Concluir'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _markDayOff(CleaningTask task) async {
    HapticFeedback.selectionClick();
    final dateIso = formatIsoDate(_selectedDate);
    final prevLog = await _findExactDayLog(task.id, dateIso);
    await ref.read(cleaningServiceProvider).logTaskStatus(
          task: task,
          scheduledDateIso: dateIso,
          status: kCleaningStatusDayOff,
          delayNote: 'Folga',
        );
    if (mounted) {
      showUndoSnackBar(
        context,
        message: '${task.equipment} marcada como Folga.',
        undoConfirmedMessage: 'Registro de ${task.equipment} desfeito.',
        onUndo: () => _undoCleaningChange(task, dateIso, prevLog),
      );
    }
  }

  Future<void> _markDelayed(CleaningTask task) async {
    final noteCtrl = TextEditingController();
    final dateIso = formatIsoDate(_selectedDate);
    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          title: Text('Atraso — ${task.equipment}'),
          content: TextField(
            controller: noteCtrl,
            maxLines: 3,
            onChanged: (_) => setD(() {}),
            decoration: const InputDecoration(
              labelText: 'Motivo do atraso *',
              border: OutlineInputBorder(),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
            FilledButton(
              onPressed: noteCtrl.text.trim().isNotEmpty
                  ? () async {
                      await ref.read(cleaningServiceProvider).logTaskStatus(
                            task: task,
                            scheduledDateIso: dateIso,
                            status: kCleaningStatusDelayed,
                            delayNote: noteCtrl.text,
                          );
                      if (ctx.mounted) Navigator.pop(ctx);
                    }
                  : null,
              child: const Text('Salvar'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tasksAsync = ref.watch(cleaningTasksStreamProvider);
    final logs = ref.watch(allCleaningLogsStreamProvider).valueOrNull ?? [];
    final service = ref.read(cleaningServiceProvider);

    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.diaRed,
        foregroundColor: Colors.white,
        title: const Text('Limpeza POP-14'),
        actions: [
          IconButton(
            tooltip: 'Exportar PDF POP-14 (30d)',
            onPressed: () => ref.read(cleaningServiceProvider).exportAuditPdf(lastDays: 30),
            icon: const Icon(Icons.picture_as_pdf_outlined),
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          indicatorColor: Colors.white,
          tabs: const [
            Tab(text: 'Diária'),
            Tab(text: 'Semanal'),
            Tab(text: 'Quinz.'),
            Tab(text: 'Mensal'),
          ],
        ),
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            Container(
              color: AppColors.surface,
              padding: const EdgeInsets.symmetric(
                horizontal: AppLayout.mobileHorizontalPadding,
                vertical: 6,
              ),
              child: Row(
                children: [
                  Text(
                    'Data: ${DateFormat('dd/MM/yyyy', 'pt_BR').format(_selectedDate)}',
                    style: AppTextStyles.itemPrimary.copyWith(fontSize: 13),
                  ),
                  const Spacer(),
                  OutlinedButton(
                    style: OutlinedButton.styleFrom(visualDensity: VisualDensity.compact),
                    onPressed: () async {
                      final now = DateTime.now();
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: _selectedDate,
                        firstDate: now.subtract(const Duration(days: 7)),
                        lastDate: now,
                        locale: const Locale('pt', 'BR'),
                      );
                      if (picked != null && mounted) setState(() => _selectedDate = picked);
                    },
                    child: const Text('Alterar Data'),
                  ),
                ],
              ),
            ),
            Expanded(
              child: tasksAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, _) => Center(child: Text('Erro: $e')),
                data: (tasks) => TabBarView(
                  controller: _tabController,
                  children: [
                    for (final freq in ['diaria', 'semanal', 'quinzenal', 'mensal'])
                      _buildList(tasks.where((t) => t.frequency == freq).toList(), logs, service),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildList(
    List<CleaningTask> tasks,
    List<CleaningLog> logs,
    CleaningService service,
  ) {
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(
        AppLayout.mobileHorizontalPadding,
        12,
        AppLayout.mobileHorizontalPadding,
        28,
      ),
      itemCount: tasks.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (context, i) {
        final task = tasks[i];
        final log = service.findRelevantLog(task: task, allLogs: logs, selectedDate: _selectedDate);
        final (statusColor, statusBg) = log == null
            ? (AppColors.textMuted, AppColors.surfaceSubtle)
            : log.status == kCleaningStatusDone
                ? (AppColors.success, AppColors.successSoft)
                : log.status == kCleaningStatusDelayed
                    ? (AppColors.warning, AppColors.warningSoft)
                    : (AppColors.info, AppColors.infoSoft);

        return Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(task.equipment, style: AppTextStyles.itemPrimary),
                    ),
                    AppStatusBadge(
                      label: log == null ? 'PENDENTE' : log.status.toUpperCase(),
                      color: statusColor,
                      backgroundColor: statusBg,
                      fontSize: 10.5,
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  '${task.triggerTime} • ${task.toolsAndChemicals}',
                  style: AppTextStyles.bodySecondary.copyWith(fontSize: 11.5),
                ),
                if (log?.delayNote != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    'Nota: ${log!.delayNote}',
                    style: const TextStyle(fontSize: 12, color: AppColors.warning, fontWeight: FontWeight.w600),
                  ),
                ],
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    AppTonalButton(
                      label: 'Concluído',
                      icon: Icons.check,
                      color: AppColors.success,
                      backgroundColor: AppColors.successSoft,
                      compact: true,
                      onPressed: () => _markDone(task),
                    ),
                    AppTonalButton(
                      label: 'Atrasado',
                      icon: Icons.schedule,
                      color: AppColors.warning,
                      backgroundColor: AppColors.warningSoft,
                      compact: true,
                      onPressed: () => _markDelayed(task),
                    ),
                    AppTonalButton(
                      label: 'Folga',
                      color: AppColors.info,
                      backgroundColor: AppColors.infoSoft,
                      compact: true,
                      onPressed: () => _markDayOff(task),
                    ),
                    if (log != null)
                      IconButton(
                        tooltip: 'Desfazer registro',
                        visualDensity: VisualDensity.compact,
                        onPressed: () async {
                          final ok = await confirmDeleteDialog(
                            context,
                            title: 'Remover Registro POP-14?',
                            message: 'Deseja desfazer o registro de limpeza de "${task.equipment}"?',
                            confirmLabel: 'Desfazer',
                          );
                          if (ok) {
                            await ref.read(cleaningServiceProvider).deleteLog(log.id);
                          }
                        },
                        icon: const Icon(Icons.undo, size: 18, color: AppColors.danger),
                      ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}