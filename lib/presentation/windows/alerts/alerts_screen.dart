import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/database/app_database.dart';
import '../../../domain/services/alerts_service.dart';
import '../../../domain/services/cleaning_service.dart';
import '../../../domain/services/industrial_bread_service.dart';
import '../../../domain/services/inventory_service.dart';
import '../../../domain/services/production_service.dart';
import '../../shared/confirm_delete_dialog.dart';
import '../../shared/ui_kit.dart';

class AlertsScreen extends ConsumerStatefulWidget {
  final ValueChanged<int>? onNavigate;
  final int initialTab;

  const AlertsScreen({
    super.key,
    this.onNavigate,
    this.initialTab = 0,
  });

  @override
  ConsumerState<AlertsScreen> createState() => _AlertsScreenState();
}

class _AlertsScreenState extends ConsumerState<AlertsScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  final _searchCtrl = TextEditingController();
  String _stockTypeFilter = 'todos'; // 'todos', 'product', 'consumable'
  String _categoryFilter = 'Todas';
  String _pipelineFilter = 'abertos'; // 'abertos', 'aviso', 'pedido'
  bool _exportingPdf = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: 4,
      vsync: this,
      initialIndex: widget.initialTab.clamp(0, 3),
    );
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  (Color fg, Color bg) _severityColors(AlertSeverity sev, {String? pipelineStatus}) {
    if (pipelineStatus == kAlertStatusPedido) {
      return (AppColors.info, AppColors.infoSoft);
    }
    if (pipelineStatus == kAlertStatusAviso && sev == AlertSeverity.atencao) {
      return (AppColors.warning, AppColors.warningSoft);
    }
    return switch (sev) {
      AlertSeverity.critico => (AppColors.danger, AppColors.dangerSoft),
      AlertSeverity.urgente => (AppColors.urgentOrange, AppColors.urgentOrangeSoft),
      AlertSeverity.atencao => (AppColors.warning, AppColors.warningSoft),
      AlertSeverity.aviso => (AppColors.info, AppColors.infoSoft),
    };
  }

  String _stageBadgeLabel(DetectedAlert alert) {
    if (alert.pipelineStatus == kAlertStatusPedido) {
      return 'PEDIDO ENVIADO';
    }
    if (alert.pipelineStatus == kAlertStatusAviso) {
      return 'EM AVISO • ${alert.severity.stageLabel}';
    }
    return alert.severity.stageLabel;
  }

  Future<void> _showDefineStateDialog(DetectedAlert alert) async {
    String selectedState = alert.pipelineStatus ?? kAlertStatusPedido;
    final noteCtrl = TextEditingController();
    final reasonCtrl = TextEditingController();

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) {
          final isForce = selectedState == kAlertStatusResolvido;
          final isRec = selectedState == kAlertStatusRecebido;
          final canConfirm = !isForce || reasonCtrl.text.trim().isNotEmpty;

          Widget stateTile({
            required String value,
            required String title,
            required String subtitle,
            Color activeColor = AppColors.diaRed,
            Color activeBg = AppColors.diaRedSoft,
          }) {
            final selected = selectedState == value;
            return InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: () => setD(() => selectedState = value),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: selected ? activeBg : AppColors.surface,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: selected ? activeColor : AppColors.border,
                    width: selected ? 1.5 : 1,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      selected ? Icons.radio_button_checked : Icons.radio_button_unchecked,
                      size: 20,
                      color: selected ? activeColor : AppColors.textMuted,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13.5,
                              color: selected ? activeColor : AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(subtitle, style: AppTextStyles.bodySecondary.copyWith(fontSize: 11.5)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          }

          final confirmLabel = switch (selectedState) {
            kAlertStatusAviso => 'Salvar Aviso',
            kAlertStatusPedido => 'Registrar Pedido',
            kAlertStatusRecebido => 'Marcar Recebido',
            _ => 'Forçar Resolução',
          };

          return AlertDialog(
            title: const Text('Definir Estado do Item no Pipeline'),
            content: SizedBox(
              width: 500,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(alert.title, style: AppTextStyles.itemPrimary),
                    const SizedBox(height: 2),
                    Text(alert.detail, style: AppTextStyles.bodySecondary),
                    const SizedBox(height: 14),
                    const Text(
                      'Em qual fase este item está agora?',
                      style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                    ),
                    const SizedBox(height: 8),
                    stateTile(
                      value: kAlertStatusAviso,
                      title: 'Aviso (Em acompanhamento)',
                      subtitle: 'Reduz alerta para Atenção e registra no pipeline antes de pedir.',
                      activeColor: AppColors.warning,
                      activeBg: AppColors.warningSoft,
                    ),
                    const SizedBox(height: 8),
                    stateTile(
                      value: kAlertStatusPedido,
                      title: 'Pedido (Já comunicado ao gerente / solicitado ao CD)',
                      subtitle: 'Muda a cor para azul (Pedido Enviado) enquanto aguarda entrega.',
                      activeColor: AppColors.info,
                      activeBg: AppColors.infoSoft,
                    ),
                    const SizedBox(height: 8),
                    stateTile(
                      value: kAlertStatusRecebido,
                      title: 'Recebido (Entrega automática / mercadoria já chegou)',
                      subtitle: 'Resolve automaticamente e move para a aba Resolvidos.',
                      activeColor: AppColors.success,
                      activeBg: AppColors.successSoft,
                    ),
                    const SizedBox(height: 8),
                    stateTile(
                      value: kAlertStatusResolvido,
                      title: 'Forçar Resolução (Encerrar manualmente)',
                      subtitle: 'Exige justificativa obrigatória, limpa o alerta ativo e move aos Resolvidos.',
                      activeColor: AppColors.diaRed,
                      activeBg: AppColors.diaRedSoft,
                    ),
                    const SizedBox(height: 12),
                    if (!isForce)
                      TextField(
                        controller: noteCtrl,
                        decoration: InputDecoration(
                          labelText: isRec ? 'Observação do recebimento (opcional)' : 'Observação (opcional)',
                          border: const OutlineInputBorder(),
                        ),
                      ),
                    if (isForce)
                      TextField(
                        controller: reasonCtrl,
                        autofocus: true,
                        maxLines: 2,
                        onChanged: (_) => setD(() {}),
                        decoration: const InputDecoration(
                          labelText: 'Justificativa obrigatória para forçar resolução *',
                          hintText: 'Ex.: mudar de fornecedor, item descontinuado...',
                          border: OutlineInputBorder(),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            actions: [
              OutlinedButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
              FilledButton.icon(
                onPressed: canConfirm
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
                        if (mounted) {
                          final msg = switch (selectedState) {
                            kAlertStatusResolvido => 'Resolvido manualmente e movido para Resolvidos.',
                            kAlertStatusRecebido => 'Marcado como Recebido e resolvido.',
                            kAlertStatusPedido => 'Pedido registrado — alerta atualizado para Pedido Enviado.',
                            _ => 'Item colocado em Aviso no Pipeline.',
                          };
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text(msg), backgroundColor: AppColors.success),
                          );
                        }
                      }
                    : null,
                icon: const Icon(Icons.check, size: 17),
                label: Text(confirmLabel),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _showManualOrderDialog() async {
    final msgCtrl = TextEditingController();
    String itemType = 'product';
    String selectedState = kAlertStatusPedido;

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          title: const Text('Novo Pedido Manual no Pipeline'),
          content: SizedBox(
            width: 440,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: msgCtrl,
                  autofocus: true,
                  onChanged: (_) => setD(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Descrição do item / pedido *',
                    hintText: 'Ex.: Solicitar 5 cx Pão de Queijo Tradicional',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: InputDecorator(
                        decoration: const InputDecoration(
                          labelText: 'Tipo',
                          border: OutlineInputBorder(),
                          contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            value: itemType,
                            isExpanded: true,
                            items: const [
                              DropdownMenuItem(value: 'product', child: Text('Produto Padaria')),
                              DropdownMenuItem(value: 'consumable', child: Text('Consumível / Emb.')),
                            ],
                            onChanged: (v) {
                              if (v != null) setD(() => itemType = v);
                            },
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: InputDecorator(
                        decoration: const InputDecoration(
                          labelText: 'Estado Inicial',
                          border: OutlineInputBorder(),
                          contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            value: selectedState,
                            isExpanded: true,
                            items: const [
                              DropdownMenuItem(value: kAlertStatusAviso, child: Text('Aviso')),
                              DropdownMenuItem(value: kAlertStatusPedido, child: Text('Pedido')),
                            ],
                            onChanged: (v) {
                              if (v != null) setD(() => selectedState = v);
                            },
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          actions: [
            OutlinedButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
            FilledButton(
              onPressed: msgCtrl.text.trim().isNotEmpty
                  ? () async {
                      await ref.read(alertsServiceProvider).upsertPipelineAlert(
                            itemId: 'manual_${DateTime.now().millisecondsSinceEpoch}',
                            itemType: itemType,
                            message: msgCtrl.text,
                            selectedState: selectedState,
                          );
                      if (ctx.mounted) Navigator.pop(ctx);
                    }
                  : null,
              child: const Text('Adicionar'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showEditPipelineDialog(StockAlert entry) async {
    String selectedState = entry.status;
    final msgCtrl = TextEditingController(text: entry.message);
    final reasonCtrl = TextEditingController(text: entry.resolutionReason ?? '');

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) {
          final isForce = selectedState == kAlertStatusResolvido;
          final isRec = selectedState == kAlertStatusRecebido;
          final canSave = msgCtrl.text.trim().isNotEmpty && (!isForce || reasonCtrl.text.trim().isNotEmpty);

          return AlertDialog(
            title: const Text('Editar Registro do Pipeline'),
            content: SizedBox(
              width: 460,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  InputDecorator(
                    decoration: const InputDecoration(
                      labelText: 'Fase',
                      border: OutlineInputBorder(),
                      contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: selectedState,
                        isExpanded: true,
                        items: const [
                          DropdownMenuItem(value: kAlertStatusAviso, child: Text('Aviso (Em aberto)')),
                          DropdownMenuItem(value: kAlertStatusPedido, child: Text('Pedido (Enviado)')),
                          DropdownMenuItem(value: kAlertStatusRecebido, child: Text('Recebido (Auto-resolve)')),
                          DropdownMenuItem(
                            value: kAlertStatusResolvido,
                            child: Text('Resolvido (Forçar c/ justificativa)'),
                          ),
                        ],
                        onChanged: (v) {
                          if (v != null) setD(() => selectedState = v);
                        },
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: msgCtrl,
                    maxLines: 2,
                    onChanged: (_) => setD(() {}),
                    decoration: const InputDecoration(labelText: 'Descrição *', border: OutlineInputBorder()),
                  ),
                  if (isForce || isRec) ...[
                    const SizedBox(height: 12),
                    TextField(
                      controller: reasonCtrl,
                      maxLines: 2,
                      onChanged: (_) => setD(() {}),
                      decoration: InputDecoration(
                        labelText: isForce ? 'Justificativa *' : 'Nota de recebimento (opcional)',
                        border: const OutlineInputBorder(),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            actions: [
              OutlinedButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
              FilledButton(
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
            ],
          );
        },
      ),
    );
  }

  /// Finalizar lote industrial diretamente da aba Validades (Vendido 0 perda vs Perda Ind.)
  Future<void> _showIndustrialFinalizeDialog(IndustrialBread batch) async {
    int mode = 0; // 0 = Vendido (0 perda), 1 = Perda total, 2 = Parcial
    final lossCtrl = TextEditingController(text: '${batch.quantity.clamp(1, 9999)}');
    String cause = kIndustrialCauseVencido;
    final notesCtrl = TextEditingController();

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) {
          final maxQ = batch.quantity.clamp(1, 9999);
          final parsedLoss = (int.tryParse(lossCtrl.text) ?? 0).clamp(0, maxQ);
          final soldQty = mode == 0
              ? maxQ
              : mode == 1
                  ? 0
                  : (maxQ - parsedLoss).clamp(0, maxQ);
          final lossQty = mode == 0
              ? 0
              : mode == 1
                  ? maxQ
                  : parsedLoss;

          return AlertDialog(
            title: Text('Encerrar Lote — ${batch.name}'),
            content: SizedBox(
              width: 460,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${batch.brand} • ${batch.quantity} un. • DV ${DateFormat('dd/MM/yyyy').format(parseIsoDate(batch.expiryDate))}',
                    style: AppTextStyles.bodySecondary,
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      ChoiceChip(
                        label: const Text('Vendido (0 perda)'),
                        selected: mode == 0,
                        onSelected: (_) => setD(() => mode = 0),
                      ),
                      ChoiceChip(
                        label: const Text('Perda Total'),
                        selected: mode == 1,
                        onSelected: (_) => setD(() => mode = 1),
                      ),
                      if (batch.quantity > 1)
                        ChoiceChip(
                          label: const Text('Parcial (Vendido + Perda)'),
                          selected: mode == 2,
                          onSelected: (_) => setD(() {
                            mode = 2;
                            lossCtrl.text = '1';
                          }),
                        ),
                    ],
                  ),
                  if (mode == 2) ...[
                    const SizedBox(height: 12),
                    TextField(
                      controller: lossCtrl,
                      keyboardType: TextInputType.number,
                      onChanged: (_) => setD(() {}),
                      decoration: InputDecoration(
                        labelText: 'Unidades perdidas (de $maxQ)',
                        helperText: 'Vendidas: $soldQty un. • Perda: $lossQty un.',
                        border: const OutlineInputBorder(),
                      ),
                    ),
                  ],
                  if (mode != 0) ...[
                    const SizedBox(height: 12),
                    InputDecorator(
                      decoration: const InputDecoration(
                        labelText: 'Causa da Perda Ind.',
                        border: OutlineInputBorder(),
                        contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: cause,
                          isExpanded: true,
                          items: kIndustrialPerdaCauses
                              .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                              .toList(),
                          onChanged: (v) {
                            if (v != null) setD(() => cause = v);
                          },
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: notesCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Observação (opcional)',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            actions: [
              OutlinedButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: mode == 0 ? AppColors.success : AppColors.diaRed,
                ),
                onPressed: () async {
                  await ref.read(industrialBreadServiceProvider).finalizeBatchOutcome(
                        batch: batch,
                        soldQty: soldQty,
                        lossQty: lossQty,
                        lossCause: cause,
                        notes: notesCtrl.text,
                      );
                  if (ctx.mounted) Navigator.pop(ctx);
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          lossQty == 0
                              ? '${batch.name} encerrado como Vendido (0 perda)!'
                              : 'Encerrado: $soldQty vend. / $lossQty perda registrada em Perda Ind.',
                        ),
                        backgroundColor: lossQty == 0 ? AppColors.success : AppColors.warning,
                      ),
                    );
                  }
                },
                icon: Icon(mode == 0 ? Icons.check_circle_outline : Icons.delete_outline, size: 17),
                label: Text(mode == 0 ? 'Confirmar Vendido' : 'Confirmar Encerramento'),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _exportNearExpiryPdf() async {
    if (_exportingPdf) return;
    setState(() => _exportingPdf = true);
    try {
      final path = await ref.read(industrialBreadServiceProvider).exportNearExpiryPdfReport(maxDaysAhead: 5);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('PDF de validades salvo: $path'), backgroundColor: AppColors.success),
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

  @override
  Widget build(BuildContext context) {
    final stockAlerts = ref.watch(inventoryAlertsProvider);
    final expirationAlerts = ref.watch(expirationAlertsProvider);
    final routineAlerts = ref.watch(routineAlertsProvider);
    final validityAndRoutine = [...expirationAlerts, ...routineAlerts];

    final savedAlerts = ref.watch(stockAlertsStreamProvider).valueOrNull ?? [];
    final openPipeline = savedAlerts.where((a) => a.status != kAlertStatusResolvido).toList();
    final resolvedList = savedAlerts.where((a) => a.status == kAlertStatusResolvido).toList();

    final breads = ref.watch(industrialBreadsStreamProvider).valueOrNull ?? [];
    final breadMap = {for (final b in breads) b.id: b};
    final tasks = ref.watch(cleaningTasksStreamProvider).valueOrNull ?? [];
    final taskMap = {for (final t in tasks) t.id: t};

    final dtFmt = DateFormat('dd/MM/yyyy HH:mm');

    final prodAlerts = stockAlerts.where((a) => a.itemType == 'product').toList();
    final consAlerts = stockAlerts.where((a) => a.itemType == 'consumable').toList();

    final baseByType = switch (_stockTypeFilter) {
      'product' => prodAlerts,
      'consumable' => consAlerts,
      _ => stockAlerts,
    };

    final availableCategories = switch (_stockTypeFilter) {
      'product' => kProductCategories,
      'consumable' => kConsumableCategories,
      _ => [...kProductCategories, ...kConsumableCategories],
    };

    if (_categoryFilter != 'Todas' && !availableCategories.contains(_categoryFilter)) {
      _categoryFilter = 'Todas';
    }

    final catCounts = <String, int>{};
    for (final a in baseByType) {
      if (a.category.isNotEmpty) {
        catCounts[a.category] = (catCounts[a.category] ?? 0) + 1;
      }
    }

    final q = _searchCtrl.text.trim().toLowerCase();
    final filteredStockAlerts = baseByType.where((a) {
      if (_categoryFilter != 'Todas' && a.category != _categoryFilter) return false;
      if (q.isNotEmpty && !'${a.title} ${a.detail} ${a.category}'.toLowerCase().contains(q)) {
        return false;
      }
      return true;
    }).toList();

    final filteredPipeline = openPipeline.where((a) {
      if (_pipelineFilter == kAlertStatusAviso) return a.status == kAlertStatusAviso;
      if (_pipelineFilter == kAlertStatusPedido) return a.status == kAlertStatusPedido;
      return true;
    }).toList();

    return Column(
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(
              children: [
                const Icon(Icons.tune, size: 18, color: AppColors.diaRed),
                const SizedBox(width: 10),
                const Expanded(
                  child: Text(
                    'Fluxos separados: Estoque (Consumíveis 14d / Produtos 10d → Pipeline de Pedidos) • '
                    'Validades (Pães Industriais Carrinho → Reduzido → Vendido/Perda e Pós-Aberto).',
                    style: AppTextStyles.bodySecondary,
                  ),
                ),
              ],
            ),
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
            tabs: [
              Tab(text: 'Estoque (${stockAlerts.length})'),
              Tab(text: 'Validades (${validityAndRoutine.length})'),
              Tab(text: 'Pipeline de Pedidos (${openPipeline.length})'),
              Tab(text: 'Resolvidos (${resolvedList.length})'),
            ],
          ),
        ),
        const SizedBox(height: 12),

        Expanded(
          child: TabBarView(
            controller: _tabController,
            children: [
              // ABA 1: ESTOQUE (Ações tonais — sem parede de botões vermelhos)
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          ChoiceChip(
                            label: Text('Todos (${stockAlerts.length})'),
                            selected: _stockTypeFilter == 'todos',
                            onSelected: (_) => setState(() {
                              _stockTypeFilter = 'todos';
                              _categoryFilter = 'Todas';
                            }),
                          ),
                          ChoiceChip(
                            label: Text('Produtos Padaria (${prodAlerts.length})'),
                            selected: _stockTypeFilter == 'product',
                            onSelected: (_) => setState(() {
                              _stockTypeFilter = 'product';
                              _categoryFilter = 'Todas';
                            }),
                          ),
                          ChoiceChip(
                            label: Text('Consumíveis & Embalagens (${consAlerts.length})'),
                            selected: _stockTypeFilter == 'consumable',
                            onSelected: (_) => setState(() {
                              _stockTypeFilter = 'consumable';
                              _categoryFilter = 'Todas';
                            }),
                          ),
                        ],
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: AppSearchBar(
                          controller: _searchCtrl,
                          hintText: 'Filtrar por código, nome ou categoria...',
                          onChanged: (_) => setState(() {}),
                        ),
                      ),
                      const SizedBox(width: 10),
                      FilledButton.icon(
                        onPressed: _showManualOrderDialog,
                        icon: const Icon(Icons.add_shopping_cart, size: 17),
                        label: const Text('Pedido Manual'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),

                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      FilterChip(
                        visualDensity: VisualDensity.compact,
                        label: Text('Todas categorias (${baseByType.length})', style: const TextStyle(fontSize: 12)),
                        selected: _categoryFilter == 'Todas',
                        onSelected: (_) => setState(() => _categoryFilter = 'Todas'),
                      ),
                      ...availableCategories.map((cat) {
                        final count = catCounts[cat] ?? 0;
                        return FilterChip(
                          visualDensity: VisualDensity.compact,
                          label: Text(
                            count > 0 ? '$cat ($count)' : cat,
                            style: TextStyle(
                              fontSize: 12,
                              color: count == 0 && _categoryFilter != cat ? AppColors.textMuted : null,
                            ),
                          ),
                          selected: _categoryFilter == cat,
                          onSelected: (_) => setState(() => _categoryFilter = cat),
                        );
                      }),
                    ],
                  ),
                  const SizedBox(height: 10),

                  Expanded(
                    child: filteredStockAlerts.isEmpty
                        ? AppEmptyState(
                            icon: Icons.check_circle_outline,
                            title: _categoryFilter == 'Todas'
                                ? 'Nenhum alerta de estoque pendente'
                                : 'Nenhum alerta na categoria "$_categoryFilter"',
                            subtitle: 'Itens resolvidos ou com estoque adequado não aparecem aqui.',
                          )
                        : ListView.separated(
                            itemCount: filteredStockAlerts.length,
                            separatorBuilder: (_, _) => const SizedBox(height: 8),
                            itemBuilder: (_, i) {
                              final a = filteredStockAlerts[i];
                              final (fg, bg) = _severityColors(a.severity, pipelineStatus: a.pipelineStatus);
                              final typeLabel = a.itemType == 'product' ? 'Produto Padaria' : 'Consumível';

                              final (btnColor, btnBg) = switch (a.pipelineStatus) {
                                kAlertStatusPedido => (AppColors.info, AppColors.infoSoft),
                                kAlertStatusAviso => (AppColors.warning, AppColors.warningSoft),
                                _ => (AppColors.diaRed, AppColors.diaRedSoft),
                              };

                              return Card(
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Wrap(
                                              spacing: 6,
                                              runSpacing: 4,
                                              children: [
                                                AppStatusBadge(
                                                  label: _stageBadgeLabel(a),
                                                  color: fg,
                                                  backgroundColor: bg,
                                                ),
                                                AppStatusBadge(
                                                  label: typeLabel,
                                                  color: AppColors.textSecondary,
                                                  backgroundColor: AppColors.surfaceSubtle,
                                                ),
                                                if (a.category.isNotEmpty)
                                                  AppStatusBadge(
                                                    label: a.category,
                                                    color: AppColors.info,
                                                    backgroundColor: AppColors.infoSoft,
                                                  ),
                                              ],
                                            ),
                                            const SizedBox(height: 6),
                                            Text(a.title, style: AppTextStyles.itemPrimary),
                                            const SizedBox(height: 2),
                                            Text(a.detail, style: AppTextStyles.bodySecondary),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      AppTonalButton(
                                        label: a.isHandledInPipeline ? 'Alterar Estado' : 'Definir Estado',
                                        icon: Icons.assignment_turned_in_outlined,
                                        color: btnColor,
                                        backgroundColor: btnBg,
                                        onPressed: () => _showDefineStateDialog(a),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                  ),
                ],
              ),

              // ABA 2: VALIDADES & ROTINA (Ações tonais por etapa)
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Ações diretas de validade: Carrinho Desconto → Preço Reduzido → Vendido (0 perda) ou Perda Ind.',
                          style: AppTextStyles.bodySecondary,
                        ),
                      ),
                      OutlinedButton.icon(
                        onPressed: _exportingPdf ? null : _exportNearExpiryPdf,
                        icon: _exportingPdf
                            ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2))
                            : const Icon(Icons.picture_as_pdf_outlined, size: 17, color: AppColors.diaRed),
                        label: const Text('Relatório PDF (Vencimento)'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Expanded(
                    child: validityAndRoutine.isEmpty
                        ? const AppEmptyState(
                            icon: Icons.verified_outlined,
                            title: 'Nenhum alerta de validade ou rotina',
                            subtitle: 'Pães industriais, pacotes pós-aberto e lavagem de óleo em dia.',
                          )
                        : ListView.separated(
                            itemCount: validityAndRoutine.length,
                            separatorBuilder: (_, _) => const SizedBox(height: 8),
                            itemBuilder: (_, i) {
                              final a = validityAndRoutine[i];
                              final (fg, bg) = _severityColors(a.severity);
                              final batch = a.itemType == 'industrial' ? breadMap[a.itemId] : null;
                              final oilTask = a.itemType == 'oil_wash' ? taskMap[a.itemId] : null;

                              return Card(
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Wrap(
                                              spacing: 6,
                                              runSpacing: 4,
                                              children: [
                                                AppStatusBadge(
                                                  label: a.severity.stageLabel,
                                                  color: fg,
                                                  backgroundColor: bg,
                                                ),
                                                if (batch?.status == kIndustrialStatusCarrinho)
                                                  const AppStatusBadge(
                                                    label: 'NO CARRINHO DESCONTO',
                                                    color: AppColors.info,
                                                    backgroundColor: AppColors.infoSoft,
                                                  ),
                                                if (batch?.status == kIndustrialStatusReduzido)
                                                  const AppStatusBadge(
                                                    label: 'PREÇO REDUZIDO',
                                                    color: AppColors.urgentOrange,
                                                    backgroundColor: AppColors.urgentOrangeSoft,
                                                  ),
                                                if (a.category.isNotEmpty)
                                                  AppStatusBadge(
                                                    label: a.category,
                                                    color: AppColors.textSecondary,
                                                    backgroundColor: AppColors.surfaceSubtle,
                                                  ),
                                              ],
                                            ),
                                            const SizedBox(height: 6),
                                            Text(a.title, style: AppTextStyles.itemPrimary),
                                            const SizedBox(height: 2),
                                            Text(a.detail, style: AppTextStyles.bodySecondary),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      if (batch != null)
                                        Wrap(
                                          spacing: 6,
                                          runSpacing: 6,
                                          children: [
                                            if (batch.status == kIndustrialStatusAtivo)
                                              AppTonalButton(
                                                label: 'Carrinho Desc.',
                                                icon: Icons.shopping_cart_outlined,
                                                color: AppColors.info,
                                                backgroundColor: AppColors.infoSoft,
                                                compact: true,
                                                onPressed: () => ref
                                                    .read(industrialBreadServiceProvider)
                                                    .updateStatus(batch, kIndustrialStatusCarrinho),
                                              ),
                                            if (batch.status == kIndustrialStatusAtivo ||
                                                batch.status == kIndustrialStatusCarrinho)
                                              AppTonalButton(
                                                label: 'Preço Reduzido',
                                                icon: Icons.local_offer_outlined,
                                                color: AppColors.urgentOrange,
                                                backgroundColor: AppColors.urgentOrangeSoft,
                                                compact: true,
                                                onPressed: () => ref
                                                    .read(industrialBreadServiceProvider)
                                                    .updateStatus(batch, kIndustrialStatusReduzido),
                                              ),
                                            AppTonalButton(
                                              label: 'Vendido',
                                              icon: Icons.check,
                                              color: AppColors.success,
                                              backgroundColor: AppColors.successSoft,
                                              compact: true,
                                              onPressed: () => ref
                                                  .read(industrialBreadServiceProvider)
                                                  .finalizeBatchOutcome(
                                                    batch: batch,
                                                    soldQty: batch.quantity,
                                                    lossQty: 0,
                                                  ),
                                            ),
                                            AppTonalButton(
                                              label: 'Encerrar / Perda',
                                              icon: Icons.delete_outline,
                                              color: AppColors.danger,
                                              backgroundColor: AppColors.dangerSoft,
                                              compact: true,
                                              onPressed: () => _showIndustrialFinalizeDialog(batch),
                                            ),
                                          ],
                                        )
                                      else if (a.itemType == 'post_open')
                                        AppTonalButton(
                                          label: 'Finalizar Pacote',
                                          icon: Icons.check,
                                          color: AppColors.success,
                                          backgroundColor: AppColors.successSoft,
                                          onPressed: () =>
                                              ref.read(inventoryServiceProvider).finishOpenPackage(a.itemId),
                                        )
                                      else if (oilTask != null)
                                        AppTonalButton(
                                          label: 'Concluir Lavagem',
                                          icon: Icons.cleaning_services_outlined,
                                          color: AppColors.success,
                                          backgroundColor: AppColors.successSoft,
                                          onPressed: () => ref.read(cleaningServiceProvider).logTaskStatus(
                                                task: oilTask,
                                                scheduledDateIso: formatIsoDate(DateTime.now()),
                                                status: kCleaningStatusDone,
                                              ),
                                        ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                  ),
                ],
              ),

              // ABA 3: PIPELINE DE PEDIDOS (Abertos: Aviso & Pedido)
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Wrap(
                        spacing: 8,
                        children: [
                          ChoiceChip(
                            label: Text('Abertos (${openPipeline.length})'),
                            selected: _pipelineFilter == 'abertos',
                            onSelected: (_) => setState(() => _pipelineFilter = 'abertos'),
                          ),
                          ChoiceChip(
                            label: const Text('Aviso'),
                            selected: _pipelineFilter == kAlertStatusAviso,
                            onSelected: (_) => setState(() => _pipelineFilter = kAlertStatusAviso),
                          ),
                          ChoiceChip(
                            label: const Text('Pedido Enviado'),
                            selected: _pipelineFilter == kAlertStatusPedido,
                            onSelected: (_) => setState(() => _pipelineFilter = kAlertStatusPedido),
                          ),
                        ],
                      ),
                      const Spacer(),
                      FilledButton.icon(
                        onPressed: _showManualOrderDialog,
                        icon: const Icon(Icons.add, size: 17),
                        label: const Text('Pedido Manual'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Expanded(
                    child: filteredPipeline.isEmpty
                        ? const AppEmptyState(
                            icon: Icons.shopping_cart_outlined,
                            title: 'Nenhum pedido em aberto neste filtro',
                            subtitle: 'Use "Definir Estado" na aba Estoque ou crie um Pedido Manual.',
                          )
                        : ListView.separated(
                            itemCount: filteredPipeline.length,
                            separatorBuilder: (_, _) => const SizedBox(height: 8),
                            itemBuilder: (_, i) {
                              final item = filteredPipeline[i];
                              final isPedido = item.status == kAlertStatusPedido;
                              return Card(
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Wrap(
                                              spacing: 6,
                                              crossAxisAlignment: WrapCrossAlignment.center,
                                              children: [
                                                AppStatusBadge(
                                                  label: isPedido ? 'PEDIDO ENVIADO' : 'EM AVISO',
                                                  color: isPedido ? AppColors.info : AppColors.warning,
                                                  backgroundColor:
                                                      isPedido ? AppColors.infoSoft : AppColors.warningSoft,
                                                ),
                                                Text(
                                                  dtFmt.format(item.updatedAt),
                                                  style: AppTextStyles.bodySecondary.copyWith(fontSize: 11.5),
                                                ),
                                              ],
                                            ),
                                            const SizedBox(height: 6),
                                            Text(item.message, style: AppTextStyles.itemPrimary),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      AppTonalButton(
                                        label: 'Recebido',
                                        icon: Icons.check,
                                        color: AppColors.success,
                                        backgroundColor: AppColors.successSoft,
                                        compact: true,
                                        onPressed: () =>
                                            ref.read(alertsServiceProvider).markReceivedAndResolve(item.id),
                                      ),
                                      const SizedBox(width: 6),
                                      OutlinedButton(
                                        onPressed: () => _showEditPipelineDialog(item),
                                        child: const Text('Editar'),
                                      ),
                                      IconButton(
                                        tooltip: 'Excluir do pipeline',
                                        onPressed: () async {
                                          final ok = await confirmDeleteDialog(
                                            context,
                                            title: 'Excluir registro?',
                                            message: 'Remover este item do Pipeline de Pedidos?',
                                          );
                                          if (ok) {
                                            await ref.read(alertsServiceProvider).deleteAlert(item.id);
                                          }
                                        },
                                        icon: const Icon(Icons.delete_outline, color: AppColors.danger),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                  ),
                ],
              ),

              // ABA 4: RESOLVIDOS
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Itens resolvidos (Recebido ou Forçar Resolução). Ficam ocultos dos alertas ativos até nova movimentação ou Reabrir.',
                          style: AppTextStyles.bodySecondary,
                        ),
                      ),
                      if (resolvedList.isNotEmpty)
                        OutlinedButton.icon(
                          onPressed: () async {
                            final ok = await confirmDeleteDialog(
                              context,
                              title: 'Limpar Resolvidos?',
                              message:
                                  'Apagar todos os ${resolvedList.length} itens resolvidos? Itens que ainda estiverem zerados voltarão a alertar.',
                            );
                            if (ok) {
                              await ref.read(alertsServiceProvider).clearResolved();
                            }
                          },
                          icon: const Icon(Icons.delete_sweep_outlined, size: 17, color: AppColors.danger),
                          label: const Text('Limpar Histórico'),
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Expanded(
                    child: resolvedList.isEmpty
                        ? const AppEmptyState(
                            icon: Icons.history,
                            title: 'Nenhum alerta resolvido ainda',
                          )
                        : ListView.separated(
                            itemCount: resolvedList.length,
                            separatorBuilder: (_, _) => const SizedBox(height: 8),
                            itemBuilder: (_, i) {
                              final item = resolvedList[i];
                              final isForced = (item.resolutionReason ?? '').startsWith('Forçado:');
                              return Card(
                                child: ListTile(
                                  title: Row(
                                    children: [
                                      AppStatusBadge(
                                        label: isForced ? 'RESOLUÇÃO FORÇADA' : 'RECEBIDO • RESOLVIDO',
                                        color: isForced ? AppColors.warning : AppColors.success,
                                        backgroundColor:
                                            isForced ? AppColors.warningSoft : AppColors.successSoft,
                                        fontSize: 10.5,
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          item.message,
                                          style: AppTextStyles.itemPrimary.copyWith(fontSize: 13.5),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ],
                                  ),
                                  subtitle: Padding(
                                    padding: const EdgeInsets.only(top: 4),
                                    child: Text(
                                      '${item.resolutionReason ?? "Resolvido"} • ${dtFmt.format(item.resolvedAt ?? item.updatedAt)}',
                                      style: AppTextStyles.bodySecondary,
                                    ),
                                  ),
                                  trailing: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      AppTonalButton(
                                        label: 'Reabrir',
                                        icon: Icons.replay,
                                        color: AppColors.info,
                                        backgroundColor: AppColors.infoSoft,
                                        compact: true,
                                        onPressed: () async {
                                          await ref.read(alertsServiceProvider).reopenAlert(item.id);
                                          if (context.mounted) {
                                            ScaffoldMessenger.of(context).showSnackBar(
                                              const SnackBar(
                                                content: Text('Alerta reaberto e enviado de volta ao Pipeline.'),
                                                backgroundColor: AppColors.info,
                                              ),
                                            );
                                          }
                                        },
                                      ),
                                      IconButton(
                                        tooltip: 'Editar',
                                        onPressed: () => _showEditPipelineDialog(item),
                                        icon: const Icon(Icons.edit_outlined, color: AppColors.info),
                                      ),
                                      IconButton(
                                        tooltip: 'Excluir',
                                        onPressed: () async {
                                          final ok = await confirmDeleteDialog(
                                            context,
                                            title: 'Remover resolvido?',
                                            message: 'Apagar este registro resolvido?',
                                          );
                                          if (ok) {
                                            await ref.read(alertsServiceProvider).deleteAlert(item.id);
                                          }
                                        },
                                        icon: const Icon(Icons.delete_outline, color: AppColors.danger),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}