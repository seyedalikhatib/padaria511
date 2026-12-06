import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/database/app_database.dart';
import '../../../domain/services/alerts_service.dart';

class AndroidAlertsScreen extends ConsumerStatefulWidget {
  const AndroidAlertsScreen({super.key});

  @override
  ConsumerState<AndroidAlertsScreen> createState() => _AndroidAlertsScreenState();
}

class _AndroidAlertsScreenState extends ConsumerState<AndroidAlertsScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _showStateSheet(DetectedAlert alert) async {
    String selectedState = kAlertStatusPedido;
    final noteCtrl = TextEditingController();
    final reasonCtrl = TextEditingController();

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) {
          final isForce = selectedState == kAlertStatusResolvido;
          final isRec = selectedState == kAlertStatusRecebido;
          final canSave = !isForce || reasonCtrl.text.trim().isNotEmpty;

          return Padding(
            padding: EdgeInsets.fromLTRB(16, 16, 16, MediaQuery.of(ctx).viewInsets.bottom + 16),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(alert.title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                  const SizedBox(height: 12),
                  InputDecorator(
                    decoration: const InputDecoration(
                      labelText: 'Estado do Item',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: selectedState,
                        isExpanded: true,
                        items: const [
                          DropdownMenuItem(value: kAlertStatusAviso, child: Text('Aviso')),
                          DropdownMenuItem(value: kAlertStatusPedido, child: Text('Pedido (Comunicado)')),
                          DropdownMenuItem(value: kAlertStatusRecebido, child: Text('Recebido (Auto-resolve)')),
                          DropdownMenuItem(value: kAlertStatusResolvido, child: Text('Forçar Resolução (Justificativa)')),
                        ],
                        onChanged: (v) {
                          if (v != null) setS(() => selectedState = v);
                        },
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  if (!isForce)
                    TextField(
                      controller: noteCtrl,
                      decoration: InputDecoration(
                        labelText: isRec ? 'Nota recebimento (opcional)' : 'Observação (opcional)',
                        border: const OutlineInputBorder(),
                        isDense: true,
                      ),
                    ),
                  if (isForce)
                    TextField(
                      controller: reasonCtrl,
                      maxLines: 2,
                      onChanged: (_) => setS(() {}),
                      decoration: const InputDecoration(
                        labelText: 'Justificativa obrigatória *',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    height: 46,
                    child: FilledButton(
                      onPressed: canSave
                          ? () async {
                              await ref.read(alertsServiceProvider).upsertPipelineAlert(
                                    itemId: alert.itemId,
                                    itemType: alert.itemType,
                                    message: noteCtrl.text.trim().isEmpty
                                        ? '${alert.title} — ${alert.detail}'
                                        : '${alert.title} — ${noteCtrl.text.trim()}',
                                    daysRemainingEst: alert.daysRemainingEst,
                                    selectedState: selectedState,
                                    resolutionReason: isForce ? reasonCtrl.text : noteCtrl.text,
                                  );
                              if (ctx.mounted) Navigator.pop(ctx);
                            }
                          : null,
                      child: const Text('Confirmar'),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _showEditSheet(StockAlert entry) async {
    String selectedState = entry.status;
    final msgCtrl = TextEditingController(text: entry.message);
    final reasonCtrl = TextEditingController(text: entry.resolutionReason ?? '');

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) {
          final isForce = selectedState == kAlertStatusResolvido;
          final isRec = selectedState == kAlertStatusRecebido;
          final canSave = msgCtrl.text.trim().isNotEmpty && (!isForce || reasonCtrl.text.trim().isNotEmpty);

          return Padding(
            padding: EdgeInsets.fromLTRB(16, 16, 16, MediaQuery.of(ctx).viewInsets.bottom + 16),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  InputDecorator(
                    decoration: const InputDecoration(
                      labelText: 'Fase',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: selectedState,
                        isExpanded: true,
                        items: const [
                          DropdownMenuItem(value: kAlertStatusAviso, child: Text('Aviso')),
                          DropdownMenuItem(value: kAlertStatusPedido, child: Text('Pedido')),
                          DropdownMenuItem(value: kAlertStatusRecebido, child: Text('Recebido (Auto-resolve)')),
                          DropdownMenuItem(value: kAlertStatusResolvido, child: Text('Resolvido (Justificativa)')),
                        ],
                        onChanged: (v) {
                          if (v != null) setS(() => selectedState = v);
                        },
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: msgCtrl,
                    maxLines: 2,
                    onChanged: (_) => setS(() {}),
                    decoration: const InputDecoration(labelText: 'Descrição *', border: OutlineInputBorder()),
                  ),
                  if (isForce || isRec) ...[
                    const SizedBox(height: 10),
                    TextField(
                      controller: reasonCtrl,
                      maxLines: 2,
                      onChanged: (_) => setS(() {}),
                      decoration: InputDecoration(
                        labelText: isForce ? 'Justificativa *' : 'Nota recebimento',
                        border: const OutlineInputBorder(),
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    height: 46,
                    child: FilledButton(
                      onPressed: canSave
                          ? () async {
                              await ref.read(alertsServiceProvider).updatePipelineEntry(
                                    alertId: entry.id,
                                    selectedState: selectedState,
                                    message: msgCtrl.text,
                                    resolutionReason: (isForce || isRec) ? reasonCtrl.text : null,
                                  );
                              if (ctx.mounted) Navigator.pop(ctx);
                            }
                          : null,
                      child: const Text('Salvar Alterações'),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final liveAlerts = ref.watch(liveAlertsProvider).valueOrNull ?? [];
    final saved = ref.watch(stockAlertsStreamProvider).valueOrNull ?? [];
    final openPipe = saved.where((a) => a.status != kAlertStatusResolvido).toList();
    final resolved = saved.where((a) => a.status == kAlertStatusResolvido).toList();
    final dtFmt = DateFormat('dd/MM HH:mm');

    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.diaRed,
        foregroundColor: Colors.white,
        title: const Text('Alertas & Pedidos'),
        bottom: TabBar(
          controller: _tabController,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          indicatorColor: Colors.white,
          tabs: [
            Tab(text: 'Ativos (${liveAlerts.length})'),
            Tab(text: 'Pipeline (${openPipe.length})'),
            Tab(text: 'Resolv. (${resolved.length})'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          // Aba 1: Alertas Ativos
          liveAlerts.isEmpty
              ? const Center(child: Text('Nenhum alerta ativo.', style: TextStyle(color: AppColors.textSecondary)))
              : ListView.separated(
                  padding: const EdgeInsets.all(12),
                  itemCount: liveAlerts.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (_, i) {
                    final a = liveAlerts[i];
                    return Card(
                      child: ListTile(
                        title: Text(a.title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
                        subtitle: Text('${a.severity.stageLabel}\n${a.detail}', style: const TextStyle(fontSize: 12)),
                        trailing: a.canSendToOrderPipeline
                            ? FilledButton(
                                onPressed: () => _showStateSheet(a),
                                child: const Text('Estado'),
                              )
                            : null,
                      ),
                    );
                  },
                ),

          // Aba 2: Pipeline Aberto
          openPipe.isEmpty
              ? const Center(child: Text('Pipeline vazio.', style: TextStyle(color: AppColors.textSecondary)))
              : ListView.separated(
                  padding: const EdgeInsets.all(12),
                  itemCount: openPipe.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (_, i) {
                    final item = openPipe[i];
                    return Card(
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(item.message, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                            const SizedBox(height: 4),
                            Text('${item.status.toUpperCase()} • ${dtFmt.format(item.updatedAt)}',
                                style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary)),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                FilledButton(
                                  style: FilledButton.styleFrom(backgroundColor: AppColors.success),
                                  onPressed: () =>
                                      ref.read(alertsServiceProvider).markReceivedAndResolve(item.id),
                                  child: const Text('Recebido'),
                                ),
                                const SizedBox(width: 8),
                                OutlinedButton(
                                  onPressed: () => _showEditSheet(item),
                                  child: const Text('Editar'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),

          // Aba 3: Resolvidos
          resolved.isEmpty
              ? const Center(child: Text('Nenhum resolvido.', style: TextStyle(color: AppColors.textSecondary)))
              : ListView.separated(
                  padding: const EdgeInsets.all(12),
                  itemCount: resolved.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (_, i) {
                    final item = resolved[i];
                    return Card(
                      child: ListTile(
                        title: Text(item.message, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                        subtitle: Text(
                          'Motivo: ${item.resolutionReason ?? "Resolvido"}\n${dtFmt.format(item.resolvedAt ?? item.updatedAt)}',
                          style: const TextStyle(fontSize: 12),
                        ),
                        trailing: IconButton(
                          onPressed: () => _showEditSheet(item),
                          icon: const Icon(Icons.edit_outlined, color: AppColors.info),
                        ),
                      ),
                    );
                  },
                ),
        ],
      ),
    );
  }
}