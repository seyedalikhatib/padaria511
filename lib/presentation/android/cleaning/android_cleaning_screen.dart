import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/database/app_database.dart';
import '../../../domain/services/cleaning_service.dart';
import '../../../domain/services/production_service.dart';
import '../../shared/confirm_delete_dialog.dart';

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

  Future<void> _markDone(CleaningTask task) async {
    final dateIso = formatIsoDate(_selectedDate);
    final isOil = task.equipment.toLowerCase().contains('óleo');
    if (!isOil) {
      await ref.read(cleaningServiceProvider).logTaskStatus(
            task: task,
            scheduledDateIso: dateIso,
            status: kCleaningStatusDone,
          );
      return;
    }

    bool replaced = false;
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
              },
              child: const Text('Concluir'),
            ),
          ],
        ),
      ),
    );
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
    final dateIso = formatIsoDate(_selectedDate);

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
      body: Column(
        children: [
          Container(
            color: AppColors.surface,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: Row(
              children: [
                Text(
                  'Data: ${DateFormat('dd/MM/yyyy', 'pt_BR').format(_selectedDate)}',
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                ),
                const Spacer(),
                OutlinedButton(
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
                    _buildList(tasks.where((t) => t.frequency == freq).toList(), logs, service, dateIso),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildList(
    List<CleaningTask> tasks,
    List<CleaningLog> logs,
    CleaningService service,
    String dateIso,
  ) {
    return ListView.separated(
      padding: const EdgeInsets.all(12),
      itemCount: tasks.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (context, i) {
        final task = tasks[i];
        final log = service.findRelevantLog(task: task, allLogs: logs, selectedDate: _selectedDate);
        final statusColor = log == null
            ? AppColors.textSecondary
            : log.status == kCleaningStatusDone
                ? AppColors.success
                : log.status == kCleaningStatusDelayed
                    ? AppColors.warning
                    : AppColors.info;

        return Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(task.equipment, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                    ),
                    Text(
                      log == null ? 'PENDENTE' : log.status.toUpperCase(),
                      style: TextStyle(fontWeight: FontWeight.w800, fontSize: 11.5, color: statusColor),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text('${task.triggerTime} • ${task.toolsAndChemicals}',
                    style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary)),
                if (log?.delayNote != null) ...[
                  const SizedBox(height: 4),
                  Text('Nota: ${log!.delayNote}',
                      style: const TextStyle(fontSize: 12, color: AppColors.warning, fontWeight: FontWeight.w600)),
                ],
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  children: [
                    FilledButton(
                      style: FilledButton.styleFrom(backgroundColor: AppColors.success),
                      onPressed: () => _markDone(task),
                      child: const Text('Concluído'),
                    ),
                    OutlinedButton(
                      onPressed: () => _markDelayed(task),
                      child: const Text('Atrasado'),
                    ),
                    OutlinedButton(
                      onPressed: () => ref.read(cleaningServiceProvider).logTaskStatus(
                            task: task,
                            scheduledDateIso: dateIso,
                            status: kCleaningStatusDayOff,
                            delayNote: 'Folga',
                          ),
                      child: const Text('Folga'),
                    ),
                    if (log != null)
                      IconButton(
                        tooltip: 'Desfazer registro',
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