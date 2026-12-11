import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/database/app_database.dart';
import '../../../domain/services/alerts_service.dart';
import '../../../domain/services/industrial_bread_service.dart';
import '../../../domain/services/inventory_service.dart';
import '../../shared/confirm_delete_dialog.dart';
import '../../shared/ui_kit.dart';

class AndroidAlertsScreen extends ConsumerStatefulWidget {
  const AndroidAlertsScreen({super.key});

  @override
  ConsumerState<AndroidAlertsScreen> createState() => _AndroidAlertsScreenState();
}

class _AndroidAlertsScreenState extends ConsumerState<AndroidAlertsScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  bool _exportingPdf = false;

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

  Future<void> _exportIndustrialReport() async {
    if (_exportingPdf) return;
    setState(() => _exportingPdf = true);
    try {
      final path = await ref.read(industrialBreadServiceProvider).exportNearExpiryPdfReport(maxDaysAhead: 5);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Relatório PDF gerado: $path'), backgroundColor: AppColors.success),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erro ao gerar PDF: $e'), backgroundColor: AppColors.danger),
        );
      }
    } finally {
      if (mounted) setState(() => _exportingPdf = false);
    }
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
                      labelText: 'Estado do Pedido',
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

  (Color, Color) _sevColors(AlertSeverity s) => switch (s) {
        AlertSeverity.critico => (AppColors.danger, AppColors.dangerSoft),
        AlertSeverity.urgente => (AppColors.warning, AppColors.warningSoft),
        AlertSeverity.atencao => (const Color(0xFF9A3412), AppColors.warningSoft),
        AlertSeverity.aviso => (AppColors.info, AppColors.infoSoft),
      };

  @override
  Widget build(BuildContext context) {
    final invAlerts = ref.watch(inventoryAlertsProvider);
    final expAlerts = ref.watch(expirationAlertsProvider);
    final routineAlerts = ref.watch(routineAlertsProvider);
    final valAlerts = [...expAlerts, ...routineAlerts];
    final industrialMap = {
      for (final b in ref.watch(industrialBreadsStreamProvider).valueOrNull ?? <IndustrialBread>[]) b.id: b,
    };

    final saved = ref.watch(stockAlertsStreamProvider).valueOrNull ?? [];
    final openPipe = saved.where((a) => a.status != kAlertStatusResolvido).toList();
    final resolved = saved.where((a) => a.status == kAlertStatusResolvido).toList();
    final dtFmt = DateFormat('dd/MM HH:mm');

    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.diaRed,
        foregroundColor: Colors.white,
        title: const Text('Alertas & Pipeline'),
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          tabAlignment: TabAlignment.start,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          indicatorColor: Colors.white,
          tabs: [
            Tab(text: 'Estoque (${invAlerts.length})'),
            Tab(text: 'Validades (${valAlerts.length})'),
            Tab(text: 'Pipeline (${openPipe.length})'),
            Tab(text: 'Resolv. (${resolved.length})'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          // Aba 1: Alertas de Estoque & Reposição (vão para o Pipeline de Pedidos)
          invAlerts.isEmpty
              ? const AppEmptyState(
                  icon: Icons.inventory_2_outlined,
                  title: 'Estoque sob controle',
                  subtitle: 'Nenhum produto ou consumível em nível de alerta.',
                )
              : ListView.separated(
                  padding: const EdgeInsets.all(12),
                  itemCount: invAlerts.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (_, i) {
                    final a = invAlerts[i];
                    final (fg, bg) = _sevColors(a.severity);
                    return Card(
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                AppStatusBadge(label: a.severity.stageLabel, color: fg, backgroundColor: bg),
                                const SizedBox(width: 6),
                                AppStatusBadge(
                                  label: a.itemType == 'product' ? 'Produto' : 'Consumível',
                                  color: AppColors.textSecondary,
                                  backgroundColor: AppColors.background,
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(a.title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
                            const SizedBox(height: 2),
                            Text(a.detail, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                            const SizedBox(height: 10),
                            Align(
                              alignment: Alignment.centerRight,
                              child: FilledButton(
                                onPressed: () => _showStateSheet(a),
                                child: const Text('Definir Estado'),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),

          // Aba 2: Alertas de Validade (DV Industriais & Pós-Aberto — fluxo de ação direta, sem pedido)
          Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 6),
                child: SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: _exportingPdf ? null : _exportIndustrialReport,
                    icon: _exportingPdf
                        ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                        : const Icon(Icons.picture_as_pdf_outlined, size: 18, color: AppColors.diaRed),
                    label: const Text('Gerar Relatório PDF — Industriais Próximos do Vencimento'),
                  ),
                ),
              ),
              Expanded(
                child: valAlerts.isEmpty
                    ? const AppEmptyState(
                        icon: Icons.event_available_outlined,
                        title: 'Nenhuma validade crítica',
                        subtitle: 'Sem Pães Industriais vencendo, Pós-Aberto vencendo ou pendências de óleo.',
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(12, 4, 12, 14),
                        itemCount: valAlerts.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 8),
                        itemBuilder: (_, i) {
                          final a = valAlerts[i];
                          final (fg, bg) = _sevColors(a.severity);
                          final bread = a.itemType == 'industrial' ? industrialMap[a.itemId] : null;
                          final typeLabel = switch (a.itemType) {
                            'industrial' => 'Pão Industrial (DV)',
                            'post_open' => 'Pós-Aberto',
                            _ => 'Rotina POP-14',
                          };

                          return Card(
                            child: Padding(
                              padding: const EdgeInsets.all(12),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      AppStatusBadge(label: a.severity.stageLabel, color: fg, backgroundColor: bg),
                                      const SizedBox(width: 6),
                                      AppStatusBadge(
                                        label: typeLabel,
                                        color: AppColors.textSecondary,
                                        backgroundColor: AppColors.background,
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  Text(a.title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
                                  const SizedBox(height: 2),
                                  Text(a.detail, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                                  if (bread != null) ...[
                                    const SizedBox(height: 10),
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.end,
                                      children: [
                                        if (bread.status == kIndustrialStatusAtivo)
                                          OutlinedButton(
                                            onPressed: () => ref
                                                .read(industrialBreadServiceProvider)
                                                .updateStatus(bread, kIndustrialStatusReduzido),
                                            child: const Text('Preço Reduzido'),
                                          ),
                                        const SizedBox(width: 8),
                                        FilledButton(
                                          onPressed: () => ref
                                              .read(industrialBreadServiceProvider)
                                              .updateStatus(bread, kIndustrialStatusRetirado),
                                          child: const Text('Retirar'),
                                        ),
                                      ],
                                    ),
                                  ] else if (a.itemType == 'post_open') ...[
                                    const SizedBox(height: 10),
                                    Align(
                                      alignment: Alignment.centerRight,
                                      child: OutlinedButton(
                                        onPressed: () async {
                                          final ok = await confirmDeleteDialog(
                                            context,
                                            title: 'Finalizar Pacote Aberto?',
                                            message: 'Marcar "${a.title}" como finalizado/descartado?',
                                          );
                                          if (ok) {
                                            await ref.read(inventoryServiceProvider).finishOpenPackage(a.itemId);
                                          }
                                        },
                                        child: const Text('Finalizar Pacote'),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),

          // Aba 3: Pipeline de Pedidos (somente Estoque)
          openPipe.isEmpty
              ? const AppEmptyState(
                  icon: Icons.local_shipping_outlined,
                  title: 'Pipeline de pedidos vazio',
                )
              : ListView.separated(
                  padding: const EdgeInsets.all(12),
                  itemCount: openPipe.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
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
                            Text(
                              '${item.status.toUpperCase()} • ${dtFmt.format(item.updatedAt)}',
                              style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
                            ),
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

          // Aba 4: Resolvidos
          resolved.isEmpty
              ? const AppEmptyState(
                  icon: Icons.check_circle_outline,
                  title: 'Nenhum pedido resolvido',
                )
              : ListView.separated(
                  padding: const EdgeInsets.all(12),
                  itemCount: resolved.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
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