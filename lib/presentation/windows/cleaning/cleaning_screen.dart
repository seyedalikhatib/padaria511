import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/database/app_database.dart';
import '../../../data/database/database_provider.dart';
import '../../../domain/services/cleaning_service.dart';
import '../../../domain/services/production_service.dart';
import '../../shared/confirm_delete_dialog.dart';
import '../../shared/ui_kit.dart';

class CleaningScreen extends ConsumerStatefulWidget {
  const CleaningScreen({super.key});

  @override
  ConsumerState<CleaningScreen> createState() => _CleaningScreenState();
}

class _CleaningScreenState extends ConsumerState<CleaningScreen> with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  DateTime _selectedDate = DateTime.now();
  bool _exportingPdf = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 5, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: now.subtract(const Duration(days: 7)),
      lastDate: now,
      locale: const Locale('pt', 'BR'),
    );
    if (picked != null && mounted) {
      setState(() => _selectedDate = picked);
    }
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
    final isOilContainer = task.equipment.toLowerCase().contains('óleo');
    final dateIso = formatIsoDate(_selectedDate);
    final prevLog = await _findExactDayLog(task.id, dateIso);

    if (!isOilContainer) {
      await ref.read(cleaningServiceProvider).logTaskStatus(
            task: task,
            scheduledDateIso: dateIso,
            status: kCleaningStatusDone,
          );
      if (mounted) {
        showUndoSnackBar(
          context,
          message: '${task.equipment} marcada como Concluída.',
          undoConfirmedMessage: 'Registro de ${task.equipment} desfeito.',
          backgroundColor: AppColors.success,
          onUndo: () => _undoCleaningChange(task, dateIso, prevLog),
        );
      }
      return;
    }

    bool replacedPackaging = false;
    if (!mounted) return;
    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text('Concluir — ${task.equipment}'),
          content: SizedBox(
            width: 460,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Confirme a lavagem semanal do recipiente de óleo usado no preparo do Pão Francês.',
                  style: TextStyle(fontSize: 13.5),
                ),
                const SizedBox(height: 12),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: replacedPackaging,
                  onChanged: (v) => setDialogState(() => replacedPackaging = v ?? false),
                  title: const Text(
                    'Substituí por uma Embalagem de Bolo nova (dar baixa de -1 no Inventário)',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            OutlinedButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
            FilledButton.icon(
              onPressed: () async {
                await ref.read(cleaningServiceProvider).logTaskStatus(
                      task: task,
                      scheduledDateIso: dateIso,
                      status: kCleaningStatusDone,
                      delayNote: replacedPackaging ? 'Recipiente substituído (-1 Embalagem de Bolo)' : null,
                      deductBoloPackaging: replacedPackaging,
                    );
                if (ctx.mounted) Navigator.pop(ctx);
                if (mounted) {
                  showUndoSnackBar(
                    context,
                    message: replacedPackaging
                        ? 'Recipiente de Óleo concluído (-1 Embalagem de Bolo descontada).'
                        : 'Recipiente de Óleo marcado como Concluído.',
                    undoConfirmedMessage: 'Registro de ${task.equipment} desfeito.',
                    backgroundColor: AppColors.success,
                    onUndo: () => _undoCleaningChange(task, dateIso, prevLog),
                  );
                }
              },
              icon: const Icon(Icons.check, size: 18),
              label: const Text('Confirmar'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _markDayOff(CleaningTask task) async {
    final dateIso = formatIsoDate(_selectedDate);
    final prevLog = await _findExactDayLog(task.id, dateIso);
    await ref.read(cleaningServiceProvider).logTaskStatus(
          task: task,
          scheduledDateIso: dateIso,
          status: kCleaningStatusDayOff,
          delayNote: 'Folga / Sem expediente',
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

  Future<void> _showDelayDialog(CleaningTask task) async {
    final noteCtrl = TextEditingController();
    final dateIso = formatIsoDate(_selectedDate);

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text('Marcar como Atrasado / Adiado — ${task.equipment}'),
          content: SizedBox(
            width: 460,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Informe o motivo do atraso ou adiamento (registrado no histórico e no PDF POP-14):',
                  style: AppTextStyles.bodySecondary,
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: noteCtrl,
                  autofocus: true,
                  maxLines: 3,
                  onChanged: (_) => setDialogState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Motivo do atraso *',
                    hintText: 'Ex: Falta de Chef Cleaner, movimento intenso no fechamento, manutenção...',
                    border: OutlineInputBorder(),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            OutlinedButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
            FilledButton.icon(
              onPressed: noteCtrl.text.trim().isNotEmpty
                  ? () async {
                      await ref.read(cleaningServiceProvider).logTaskStatus(
                            task: task,
                            scheduledDateIso: dateIso,
                            status: kCleaningStatusDelayed,
                            delayNote: noteCtrl.text,
                          );
                      if (ctx.mounted) Navigator.pop(ctx);
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('${task.equipment} registrada como Atrasada.'),
                            backgroundColor: AppColors.warning,
                          ),
                        );
                      }
                    }
                  : null,
              icon: const Icon(Icons.schedule, size: 18),
              label: const Text('Registrar Atraso'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _exportPdf() async {
    int selectedDays = 30;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Exportar PDF de Auditoria (POP-14)'),
          content: SizedBox(
            width: 400,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Selecione o período do relatório:'),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final d in [7, 15, 30])
                      ChoiceChip(
                        label: Text('Últimos $d dias'),
                        selected: selectedDays == d,
                        onSelected: (_) => setDialogState(() => selectedDays = d),
                      ),
                  ],
                ),
              ],
            ),
          ),
          actions: [
            OutlinedButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
            FilledButton.icon(
              onPressed: () => Navigator.pop(ctx, true),
              icon: const Icon(Icons.picture_as_pdf_outlined, size: 18),
              label: const Text('Gerar PDF'),
            ),
          ],
        ),
      ),
    );

    if (confirmed != true) return;
    setState(() => _exportingPdf = true);
    try {
      final path = await ref.read(cleaningServiceProvider).exportAuditPdf(lastDays: selectedDays);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('PDF salvo em: $path'), backgroundColor: AppColors.success),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erro ao gerar PDF POP-14: $e'), backgroundColor: AppColors.danger),
        );
      }
    } finally {
      if (mounted) setState(() => _exportingPdf = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tasksAsync = ref.watch(cleaningTasksStreamProvider);
    final logsAsync = ref.watch(allCleaningLogsStreamProvider);
    final service = ref.read(cleaningServiceProvider);
    final dateFmt = DateFormat('dd/MM/yyyy (EEEE)', 'pt_BR');
    final dateIso = formatIsoDate(_selectedDate);

    return tasksAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Erro ao carregar tarefas POP-14: $e')),
      data: (tasks) {
        final logs = logsAsync.valueOrNull ?? [];
        final dailyTasks = tasks.where((t) => t.frequency == 'diaria').toList();
        final dailyDoneCount = dailyTasks.where((t) {
          final log = service.findRelevantLog(task: t, allLogs: logs, selectedDate: _selectedDate);
          return log?.status == kCleaningStatusDone;
        }).length;

        return Column(
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                child: Row(
                  children: [
                    const Icon(Icons.calendar_today_outlined, size: 18, color: AppColors.diaRed),
                    const SizedBox(width: 10),
                    Text('Data: ${dateFmt.format(_selectedDate)}', style: AppTextStyles.itemPrimary),
                    const SizedBox(width: 10),
                    OutlinedButton(onPressed: _pickDate, child: const Text('Alterar Data (até 7d)')),
                    if (dateIso != formatIsoDate(DateTime.now())) ...[
                      const SizedBox(width: 6),
                      TextButton(
                        onPressed: () => setState(() => _selectedDate = DateTime.now()),
                        child: const Text('Hoje'),
                      ),
                    ],
                    const Spacer(),
                    AppStatusBadge(
                      label: 'Diária: $dailyDoneCount/${dailyTasks.length} concluídas',
                      color: dailyDoneCount == dailyTasks.length && dailyTasks.isNotEmpty
                          ? AppColors.success
                          : AppColors.info,
                      backgroundColor: dailyDoneCount == dailyTasks.length && dailyTasks.isNotEmpty
                          ? AppColors.successSoft
                          : AppColors.infoSoft,
                    ),
                    const SizedBox(width: 12),
                    FilledButton.icon(
                      onPressed: _exportingPdf ? null : _exportPdf,
                      icon: _exportingPdf
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                            )
                          : const Icon(Icons.picture_as_pdf_outlined, size: 18),
                      label: const Text('Exportar PDF POP-14'),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.warningSoft,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.warning.withValues(alpha: 0.45)),
              ),
              child: const Row(
                children: [
                  Icon(Icons.health_and_safety_outlined, size: 18, color: AppColors.warning),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Regra Global POP-14 (Loja 511): Colocar luvas descartáveis (EPI) antes de iniciar qualquer higienização e limpar sempre que houver sujidade visível.',
                      style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: AppColors.warning),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Container(
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.border),
              ),
              child: TabBar(
                controller: _tabController,
                labelColor: AppColors.diaRed,
                unselectedLabelColor: AppColors.textSecondary,
                indicatorColor: AppColors.diaRed,
                tabs: const [
                  Tab(text: 'Diária'),
                  Tab(text: 'Semanal'),
                  Tab(text: 'Quinzenal'),
                  Tab(text: 'Mensal'),
                  Tab(text: 'Histórico'),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  _buildFrequencyList(tasks, logs, 'diaria'),
                  _buildFrequencyList(tasks, logs, 'semanal'),
                  _buildFrequencyList(tasks, logs, 'quinzenal'),
                  _buildFrequencyList(tasks, logs, 'mensal'),
                  _buildHistoryList(tasks, logs),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildFrequencyList(List<CleaningTask> allTasks, List<CleaningLog> allLogs, String frequency) {
    final service = ref.read(cleaningServiceProvider);
    final items = allTasks.where((t) => t.frequency == frequency).toList();
    final shortFmt = DateFormat('dd/MM/yyyy');

    if (items.isEmpty) {
      return const AppEmptyState(
        icon: Icons.cleaning_services_outlined,
        title: 'Nenhuma tarefa cadastrada nesta frequência',
      );
    }

    return ListView.separated(
      itemCount: items.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final task = items[index];
        final log = service.findRelevantLog(task: task, allLogs: allLogs, selectedDate: _selectedDate);

        final (String badgeText, Color badgeColor, Color badgeBg) = log == null
            ? ('Pendente', AppColors.textMuted, AppColors.surfaceSubtle)
            : switch (log.status) {
                kCleaningStatusDone => (
                    'Concluído (${shortFmt.format(parseIsoDate(log.scheduledDate))})',
                    AppColors.success,
                    AppColors.successSoft,
                  ),
                kCleaningStatusDelayed => (
                    'Atrasado (${shortFmt.format(parseIsoDate(log.scheduledDate))})',
                    AppColors.warning,
                    AppColors.warningSoft,
                  ),
                kCleaningStatusDayOff => (
                    'Folga (${shortFmt.format(parseIsoDate(log.scheduledDate))})',
                    AppColors.info,
                    AppColors.infoSoft,
                  ),
                _ => (log.status, AppColors.textMuted, AppColors.surfaceSubtle),
              };

        return Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Wrap(
                            spacing: 8,
                            runSpacing: 4,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(task.equipment, style: AppTextStyles.sectionTitle),
                              AppStatusBadge(label: badgeText, color: badgeColor, backgroundColor: badgeBg),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Momento: ${task.triggerTime}  •  Produtos/Materiais: ${task.toolsAndChemicals}',
                            style: AppTextStyles.bodySecondary,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Wrap(
                      spacing: 6,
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
                          onPressed: () => _showDelayDialog(task),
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
                                title: 'Desfazer Registro POP-14?',
                                message: 'Deseja remover o registro de limpeza de "${task.equipment}"?',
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
                const SizedBox(height: 8),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceSubtle,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Text(task.procedureText, style: const TextStyle(fontSize: 12.5)),
                ),
                if (log?.delayNote != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    'Nota registrada: ${log!.delayNote}',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: log.status == kCleaningStatusDelayed ? AppColors.warning : AppColors.info,
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildHistoryList(List<CleaningTask> allTasks, List<CleaningLog> allLogs) {
    final taskMap = {for (final t in allTasks) t.id: t};
    final dateFmt = DateFormat('dd/MM/yyyy');
    final timeFmt = DateFormat('HH:mm');

    if (allLogs.isEmpty) {
      return const AppEmptyState(
        icon: Icons.history_outlined,
        title: 'Nenhum registro no histórico de limpeza ainda',
      );
    }

    return Card(
      child: ListView.separated(
        padding: const EdgeInsets.all(12),
        itemCount: allLogs.length,
        separatorBuilder: (_, _) => const Divider(height: 1),
        itemBuilder: (context, index) {
          final log = allLogs[index];
          final task = taskMap[log.taskId];
          final freqLabel = kCleaningFrequencyLabels[task?.frequency] ?? '';
          final (color, bg) = switch (log.status) {
            kCleaningStatusDone => (AppColors.success, AppColors.successSoft),
            kCleaningStatusDelayed => (AppColors.warning, AppColors.warningSoft),
            _ => (AppColors.info, AppColors.infoSoft),
          };

          return ListTile(
            dense: true,
            leading: AppCodeChip(code: dateFmt.format(parseIsoDate(log.scheduledDate)), fontSize: 11.5),
            title: Text(
              '${task?.equipment ?? "Tarefa"} ($freqLabel)',
              style: AppTextStyles.itemPrimary.copyWith(fontSize: 13.5),
            ),
            subtitle: Text(
              'Registrado às ${timeFmt.format(log.loggedAt)}${log.delayNote != null ? " • ${log.delayNote}" : ""}',
              style: AppTextStyles.bodySecondary,
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                AppStatusBadge(
                  label: log.status.toUpperCase(),
                  color: color,
                  backgroundColor: bg,
                  fontSize: 10.5,
                ),
                IconButton(
                  tooltip: 'Excluir registro',
                  onPressed: () async {
                    final ok = await confirmDeleteDialog(
                      context,
                      title: 'Excluir Registro do Histórico?',
                      message:
                          'Deseja excluir o registro de "${task?.equipment ?? "Tarefa"}" (${dateFmt.format(parseIsoDate(log.scheduledDate))})?',
                    );
                    if (ok) {
                      await ref.read(cleaningServiceProvider).deleteLog(log.id);
                    }
                  },
                  icon: const Icon(Icons.delete_outline, size: 18, color: AppColors.danger),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}