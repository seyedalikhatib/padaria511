import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/database/app_database.dart';
import '../../../domain/services/alerts_service.dart';
import '../../../domain/services/inventory_service.dart';
import '../../shared/confirm_delete_dialog.dart';

class AlertsScreen extends ConsumerStatefulWidget {
  final ValueChanged<int>? onNavigate;

  const AlertsScreen({super.key, this.onNavigate});

  @override
  ConsumerState<AlertsScreen> createState() => _AlertsScreenState();
}

class _AlertsScreenState extends ConsumerState<AlertsScreen> with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  String _typeFilter = 'todos';
  String _pipelineFilter = 'todos';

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

  Future<void> _showAlertStateDialog(DetectedAlert alert) async {
    String selectedState = kAlertStatusPedido;
    final noteCtrl = TextEditingController();
    final reasonCtrl = TextEditingController();

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          final isForceResolve = selectedState == kAlertStatusResolvido;
          final isRecebido = selectedState == kAlertStatusRecebido;
          final canSave = !isForceResolve || reasonCtrl.text.trim().isNotEmpty;

          return AlertDialog(
            title: const Text('Definir Estado do Item no Pipeline'),
            content: SizedBox(
              width: 520,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(alert.title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5)),
                    const SizedBox(height: 4),
                    Text(alert.detail, style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary)),
                    const SizedBox(height: 16),
                    const Text(
                      'Em qual fase este item está agora?',
                      style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                    ),
                    const SizedBox(height: 8),
                    _stateOptionTile(
                      value: kAlertStatusAviso,
                      groupValue: selectedState,
                      title: 'Aviso (Em acompanhamento)',
                      subtitle: 'Registrar no pipeline para monitorar antes de pedir.',
                      color: AppColors.warning,
                      onSelect: (v) => setDialogState(() => selectedState = v),
                    ),
                    _stateOptionTile(
                      value: kAlertStatusPedido,
                      groupValue: selectedState,
                      title: 'Pedido (Já comunicado ao gerente / solicitado ao CD)',
                      subtitle: 'Use quando o pedido já foi feito no mesmo dia do alerta.',
                      color: AppColors.info,
                      onSelect: (v) => setDialogState(() => selectedState = v),
                    ),
                    _stateOptionTile(
                      value: kAlertStatusRecebido,
                      groupValue: selectedState,
                      title: 'Recebido (Entrega automática / mercadoria já chegou)',
                      subtitle: 'Resolve automaticamente e envia para a aba Resolvidos.',
                      color: AppColors.success,
                      onSelect: (v) => setDialogState(() => selectedState = v),
                    ),
                    _stateOptionTile(
                      value: kAlertStatusResolvido,
                      groupValue: selectedState,
                      title: 'Forçar Resolução (Encerrar manualmente)',
                      subtitle: 'Exige justificativa obrigatória para mover aos Resolvidos.',
                      color: AppColors.danger,
                      onSelect: (v) => setDialogState(() => selectedState = v),
                    ),
                    const SizedBox(height: 12),
                    if (!isForceResolve)
                      TextField(
                        controller: noteCtrl,
                        decoration: InputDecoration(
                          labelText: isRecebido
                              ? 'Observação do recebimento (opcional)'
                              : 'Observação / Quantidade pedida (opcional)',
                          hintText: isRecebido
                              ? 'Ex: Entrega automática do CD hoje de manhã'
                              : 'Ex: Falei com o gerente — pediu 5 caixas',
                          border: const OutlineInputBorder(),
                        ),
                      ),
                    if (isForceResolve)
                      TextField(
                        controller: reasonCtrl,
                        autofocus: true,
                        maxLines: 2,
                        onChanged: (_) => setDialogState(() {}),
                        decoration: const InputDecoration(
                          labelText: 'Justificativa obrigatória para forçar resolução *',
                          hintText: 'Ex: Produto suspenso temporariamente, erro de contagem corrigido...',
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
                onPressed: canSave
                    ? () async {
                        final note = noteCtrl.text.trim();
                        final fullMessage = note.isEmpty
                            ? '${alert.title} — ${alert.detail}'
                            : '${alert.title} — $note';

                        await ref.read(alertsServiceProvider).upsertPipelineAlert(
                              itemId: alert.itemId,
                              itemType: alert.itemType,
                              message: fullMessage,
                              daysRemainingEst: alert.daysRemainingEst,
                              selectedState: selectedState,
                              resolutionReason: isForceResolve ? reasonCtrl.text : note,
                            );
                        if (ctx.mounted) Navigator.pop(ctx);
                        if (mounted) {
                          final feedback = isRecebido
                              ? 'Marcado como Recebido e movido automaticamente para Resolvidos.'
                              : isForceResolve
                                  ? 'Resolvido manualmente com justificativa registrada.'
                                  : 'Item salvo no Pipeline como ${kAlertStatusLabels[selectedState]}.';
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text(feedback), backgroundColor: AppColors.success),
                          );
                        }
                      }
                    : null,
                icon: const Icon(Icons.check, size: 18),
                label: Text(
                  isRecebido
                      ? 'Confirmar Recebimento'
                      : isForceResolve
                          ? 'Forçar Resolução'
                          : 'Salvar no Pipeline',
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _showEditPipelineEntryDialog(StockAlert entry) async {
    String selectedState = entry.status;
    final msgCtrl = TextEditingController(text: entry.message);
    final reasonCtrl = TextEditingController(text: entry.resolutionReason ?? '');

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          final isForceResolve = selectedState == kAlertStatusResolvido;
          final isRecebido = selectedState == kAlertStatusRecebido;
          final canSave =
              msgCtrl.text.trim().isNotEmpty && (!isForceResolve || reasonCtrl.text.trim().isNotEmpty);

          return AlertDialog(
            title: const Text('Editar Item do Pipeline'),
            content: SizedBox(
              width: 500,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    InputDecorator(
                      decoration: const InputDecoration(
                        labelText: 'Fase / Estado *',
                        border: OutlineInputBorder(),
                        contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: selectedState,
                          isExpanded: true,
                          items: const [
                            DropdownMenuItem(value: kAlertStatusAviso, child: Text('Aviso (Em aberto)')),
                            DropdownMenuItem(value: kAlertStatusPedido, child: Text('Pedido (Solicitado ao CD)')),
                            DropdownMenuItem(
                              value: kAlertStatusRecebido,
                              child: Text('Recebido (Resolve automaticamente)'),
                            ),
                            DropdownMenuItem(
                              value: kAlertStatusResolvido,
                              child: Text('Resolvido (Forçado — exige justificativa)'),
                            ),
                          ],
                          onChanged: (v) {
                            if (v != null) setDialogState(() => selectedState = v);
                          },
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: msgCtrl,
                      maxLines: 2,
                      onChanged: (_) => setDialogState(() {}),
                      decoration: const InputDecoration(
                        labelText: 'Descrição / Observação do item *',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    if (isRecebido || isForceResolve) ...[
                      const SizedBox(height: 12),
                      TextField(
                        controller: reasonCtrl,
                        maxLines: 2,
                        onChanged: (_) => setDialogState(() {}),
                        decoration: InputDecoration(
                          labelText: isForceResolve
                              ? 'Justificativa da resolução *'
                              : 'Observação do recebimento (opcional)',
                          border: const OutlineInputBorder(),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            actions: [
              OutlinedButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
              FilledButton.icon(
                onPressed: canSave
                    ? () async {
                        await ref.read(alertsServiceProvider).updatePipelineEntry(
                              alertId: entry.id,
                              selectedState: selectedState,
                              message: msgCtrl.text,
                              resolutionReason: (isRecebido || isForceResolve) ? reasonCtrl.text : null,
                            );
                        if (ctx.mounted) Navigator.pop(ctx);
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Item atualizado com sucesso.'),
                              backgroundColor: AppColors.success,
                            ),
                          );
                        }
                      }
                    : null,
                icon: const Icon(Icons.save_outlined, size: 18),
                label: const Text('Salvar Alterações'),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _showForceResolveDialog(StockAlert entry) async {
    final reasonCtrl = TextEditingController();

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Forçar Resolução'),
          content: SizedBox(
            width: 460,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(entry.message, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5)),
                const SizedBox(height: 12),
                TextField(
                  controller: reasonCtrl,
                  autofocus: true,
                  maxLines: 3,
                  onChanged: (_) => setDialogState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Justificativa obrigatória *',
                    hintText: 'Informe por que este alerta está sendo resolvido sem recebimento...',
                    border: OutlineInputBorder(),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            OutlinedButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
            FilledButton.icon(
              onPressed: reasonCtrl.text.trim().isNotEmpty
                  ? () async {
                      await ref.read(alertsServiceProvider).forceResolve(
                            entry.id,
                            reason: reasonCtrl.text,
                          );
                      if (ctx.mounted) Navigator.pop(ctx);
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Item movido para Resolvidos com justificativa.'),
                            backgroundColor: AppColors.warning,
                          ),
                        );
                      }
                    }
                  : null,
              icon: const Icon(Icons.gavel_outlined, size: 18),
              label: const Text('Confirmar Resolução'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showManualOrderDialog() async {
    final products = ref.read(productsStreamProvider).valueOrNull ?? [];
    final consumables = ref.read(consumablesStreamProvider).valueOrNull ?? [];

    String itemType = 'product';
    String? selectedId = products.isNotEmpty ? products.first.id : null;
    final msgCtrl = TextEditingController();
    final reasonCtrl = TextEditingController();
    String selectedState = kAlertStatusPedido;

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          final isProd = itemType == 'product';
          final activeProds = products.where((p) => p.isActive).toList();
          final isForceResolve = selectedState == kAlertStatusResolvido;

          if (isProd && activeProds.isNotEmpty && !activeProds.any((p) => p.id == selectedId)) {
            selectedId = activeProds.first.id;
          } else if (!isProd && consumables.isNotEmpty && !consumables.any((c) => c.id == selectedId)) {
            selectedId = consumables.first.id;
          }

          final canSave = selectedId != null && (!isForceResolve || reasonCtrl.text.trim().isNotEmpty);

          return AlertDialog(
            title: const Text('Novo Item no Pipeline de Pedidos'),
            content: SizedBox(
              width: 480,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      children: [
                        ChoiceChip(
                          label: const Text('Produto da Padaria'),
                          selected: isProd,
                          onSelected: (_) => setDialogState(() {
                            itemType = 'product';
                            selectedId = activeProds.isNotEmpty ? activeProds.first.id : null;
                          }),
                        ),
                        ChoiceChip(
                          label: const Text('Consumível / Embalagem'),
                          selected: !isProd,
                          onSelected: (_) => setDialogState(() {
                            itemType = 'consumable';
                            selectedId = consumables.isNotEmpty ? consumables.first.id : null;
                          }),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    InputDecorator(
                      decoration: const InputDecoration(
                        labelText: 'Item *',
                        border: OutlineInputBorder(),
                        contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: selectedId,
                          isExpanded: true,
                          items: isProd
                              ? activeProds
                                  .map(
                                    (p) => DropdownMenuItem(
                                      value: p.id,
                                      child: Text(
                                        '${p.scaleCode} | ${p.name} (${p.brand})',
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  )
                                  .toList()
                              : consumables
                                  .map(
                                    (c) => DropdownMenuItem(
                                      value: c.id,
                                      child: Text(c.name, overflow: TextOverflow.ellipsis),
                                    ),
                                  )
                                  .toList(),
                          onChanged: (v) => setDialogState(() => selectedId = v),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    InputDecorator(
                      decoration: const InputDecoration(
                        labelText: 'Estado Inicial',
                        border: OutlineInputBorder(),
                        contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: selectedState,
                          isExpanded: true,
                          items: const [
                            DropdownMenuItem(value: kAlertStatusAviso, child: Text('Aviso (Acompanhar)')),
                            DropdownMenuItem(value: kAlertStatusPedido, child: Text('Pedido (Solicitado ao CD)')),
                            DropdownMenuItem(
                              value: kAlertStatusRecebido,
                              child: Text('Recebido (Resolve automaticamente)'),
                            ),
                            DropdownMenuItem(
                              value: kAlertStatusResolvido,
                              child: Text('Forçar Resolução (Exige justificativa)'),
                            ),
                          ],
                          onChanged: (v) {
                            if (v != null) setDialogState(() => selectedState = v);
                          },
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: msgCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Observação / Quantidade solicitada',
                        hintText: 'Ex: Solicitar 4 caixas no próximo pedido CD',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    if (isForceResolve) ...[
                      const SizedBox(height: 12),
                      TextField(
                        controller: reasonCtrl,
                        onChanged: (_) => setDialogState(() {}),
                        decoration: const InputDecoration(
                          labelText: 'Justificativa obrigatória *',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            actions: [
              OutlinedButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
              FilledButton.icon(
                onPressed: canSave
                    ? () async {
                        String label = 'Item';
                        if (isProd) {
                          final prod = activeProds.firstWhere((p) => p.id == selectedId);
                          label = '${prod.scaleCode} • ${prod.name} (${prod.brand})';
                        } else {
                          final cons = consumables.firstWhere((c) => c.id == selectedId);
                          label = cons.name;
                        }
                        final note = msgCtrl.text.trim();
                        final fullMsg = note.isEmpty ? label : '$label — $note';

                        await ref.read(alertsServiceProvider).upsertPipelineAlert(
                              itemId: selectedId!,
                              itemType: itemType,
                              message: fullMsg,
                              selectedState: selectedState,
                              resolutionReason: isForceResolve ? reasonCtrl.text : note,
                            );
                        if (ctx.mounted) Navigator.pop(ctx);
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Registro salvo no Pipeline.'),
                              backgroundColor: AppColors.success,
                            ),
                          );
                        }
                      }
                    : null,
                icon: const Icon(Icons.add_shopping_cart, size: 18),
                label: const Text('Salvar'),
              ),
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final liveAsync = ref.watch(liveAlertsProvider);
    final pipelineAsync = ref.watch(stockAlertsStreamProvider);

    final allSaved = pipelineAsync.valueOrNull ?? [];
    final liveCount = liveAsync.valueOrNull?.length ?? 0;
    final openPipelineCount = allSaved.where((a) => a.status != kAlertStatusResolvido).length;
    final resolvedCount = allSaved.where((a) => a.status == kAlertStatusResolvido).length;

    return Column(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: AppColors.border),
          ),
          child: const Row(
            children: [
              Icon(Icons.tune, size: 17, color: AppColors.diaRed),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Consumíveis: 1º alerta em 14d (4 estágios: 14–10d • 9–5d • 4–2d • ≤1d)  •  '
                  'Produtos Padaria: 1º alerta em 10d (4 estágios: 10–7d • 6–4d • 3–2d • ≤1d)  •  '
                  'Recebido = Resolvido automático.',
                  style: TextStyle(fontSize: 12, color: AppColors.textSecondary, fontWeight: FontWeight.w500),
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
            tabs: [
              Tab(
                icon: const Icon(Icons.notifications_active_outlined),
                text: 'Alertas Ativos ($liveCount)',
              ),
              Tab(
                icon: const Icon(Icons.local_shipping_outlined),
                text: 'Pipeline de Pedidos ($openPipelineCount)',
              ),
              Tab(
                icon: const Icon(Icons.task_alt_outlined),
                text: 'Resolvidos ($resolvedCount)',
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Expanded(
          child: TabBarView(
            controller: _tabController,
            children: [
              _buildLiveAlertsTab(liveAsync, allSaved),
              _buildPipelineTab(pipelineAsync),
              _buildResolvedTab(pipelineAsync),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildLiveAlertsTab(AsyncValue<List<DetectedAlert>> liveAsync, List<StockAlert> savedAlerts) {
    return liveAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Erro ao calcular alertas: $e')),
      data: (alerts) {
        final openByItemId = <String, StockAlert>{};
        for (final a in savedAlerts) {
          if (a.status != kAlertStatusResolvido) {
            openByItemId.putIfAbsent(a.itemId, () => a);
          }
        }

        final filtered = _typeFilter == 'todos'
            ? alerts
            : alerts.where((a) => a.itemType == _typeFilter).toList();

        return Column(
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  _typeChip('Todos (${alerts.length})', 'todos'),
                  _typeChip('Produtos', 'product'),
                  _typeChip('Consumíveis', 'consumable'),
                  _typeChip('Pós Aberto', 'post_open'),
                  _typeChip('Pães Industriais', 'industrial'),
                  _typeChip('Recipiente Óleo', 'oil_wash'),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: filtered.isEmpty
                  ? Center(
                      child: Card(
                        child: Padding(
                          padding: const EdgeInsets.all(28),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.verified_outlined, size: 42, color: AppColors.success),
                              const SizedBox(height: 10),
                              Text('Tudo sob controle!', style: Theme.of(context).textTheme.titleLarge),
                              const SizedBox(height: 4),
                              const Text(
                                'Nenhum alerta crítico ou pendente para este filtro no momento.',
                                style: TextStyle(color: AppColors.textSecondary),
                              ),
                            ],
                          ),
                        ),
                      ),
                    )
                  : ListView.separated(
                      itemCount: filtered.length,
                      separatorBuilder: (context, index) => const SizedBox(height: 8),
                      itemBuilder: (context, index) {
                        final alert = filtered[index];
                        final openEntry = openByItemId[alert.itemId];

                        final (Color color, Color bg, IconData icon) = switch (alert.severity) {
                          AlertSeverity.critico => (AppColors.danger, AppColors.dangerSoft, Icons.error_outline),
                          AlertSeverity.urgente => (
                              AppColors.warning,
                              AppColors.warningSoft,
                              Icons.warning_amber_rounded,
                            ),
                          AlertSeverity.atencao => (
                              const Color(0xFF9A3412),
                              const Color(0xFFFFEDD5),
                              Icons.schedule_outlined,
                            ),
                          AlertSeverity.aviso => (AppColors.info, AppColors.infoSoft, Icons.info_outline),
                        };

                        return Card(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                            child: Row(
                              children: [
                                Container(
                                  width: 40,
                                  height: 40,
                                  decoration: BoxDecoration(
                                    color: bg,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Icon(icon, color: color, size: 22),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                            decoration: BoxDecoration(
                                              color: bg,
                                              borderRadius: BorderRadius.circular(4),
                                            ),
                                            child: Text(
                                              '${alert.severity.stageLabel} • P${alert.priorityTier}',
                                              style: TextStyle(
                                                fontSize: 10.5,
                                                fontWeight: FontWeight.w800,
                                                color: color,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Expanded(
                                            child: Text(
                                              alert.title,
                                              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        alert.detail,
                                        style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 12),
                                if (alert.canSendToOrderPipeline)
                                  openEntry != null
                                      ? OutlinedButton.icon(
                                          onPressed: () => _showEditPipelineEntryDialog(openEntry),
                                          icon: const Icon(Icons.edit_outlined, size: 16, color: AppColors.info),
                                          label: Text(
                                            'No Pipeline (${kAlertStatusLabels[openEntry.status] ?? openEntry.status})',
                                          ),
                                        )
                                      : FilledButton.icon(
                                          onPressed: () => _showAlertStateDialog(alert),
                                          icon: const Icon(Icons.playlist_add, size: 18),
                                          label: const Text('Definir Estado / Pedido'),
                                        )
                                else if (alert.itemType == 'oil_wash' && widget.onNavigate != null)
                                  FilledButton.icon(
                                    onPressed: () => widget.onNavigate!(6),
                                    icon: const Icon(Icons.cleaning_services_outlined, size: 17),
                                    label: const Text('Ir p/ Limpeza'),
                                  )
                                else if (alert.itemType == 'industrial' && widget.onNavigate != null)
                                  FilledButton.icon(
                                    onPressed: () => widget.onNavigate!(5),
                                    icon: const Icon(Icons.bakery_dining_outlined, size: 17),
                                    label: const Text('Ir p/ Industriais'),
                                  )
                                else if (alert.itemType == 'post_open' && widget.onNavigate != null)
                                  OutlinedButton.icon(
                                    onPressed: () => widget.onNavigate!(4),
                                    icon: const Icon(Icons.inventory_2_outlined, size: 17),
                                    label: const Text('Ver Inventário'),
                                  ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildPipelineTab(AsyncValue<List<StockAlert>> pipelineAsync) {
    final dtFmt = DateFormat('dd/MM HH:mm');

    return pipelineAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Erro ao carregar pipeline: $e')),
      data: (items) {
        final openItems = items.where((a) => a.status != kAlertStatusResolvido).toList();
        final filtered = _pipelineFilter == 'todos'
            ? openItems
            : openItems.where((a) => a.status == _pipelineFilter).toList();

        return Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      _pipeChip('Todos Abertos (${openItems.length})', 'todos'),
                      _pipeChip('Aviso', kAlertStatusAviso),
                      _pipeChip('Pedido', kAlertStatusPedido),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton.icon(
                  onPressed: _showManualOrderDialog,
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('Novo Pedido Manual'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Expanded(
              child: filtered.isEmpty
                  ? const Center(
                      child: Text(
                        'Nenhum pedido em aberto no Pipeline.\nClique em "Definir Estado / Pedido" em Alertas Ativos ou em "Novo Pedido Manual".',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: AppColors.textSecondary),
                      ),
                    )
                  : ListView.separated(
                      itemCount: filtered.length,
                      separatorBuilder: (context, index) => const SizedBox(height: 8),
                      itemBuilder: (context, index) {
                        final item = filtered[index];
                        final isAviso = item.status == kAlertStatusAviso;
                        final statusColor = isAviso ? AppColors.warning : AppColors.info;
                        final statusBg = isAviso ? AppColors.warningSoft : AppColors.infoSoft;

                        return Card(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                            child: Row(
                              children: [
                                Container(
                                  width: 86,
                                  padding: const EdgeInsets.symmetric(vertical: 6),
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: statusBg,
                                    borderRadius: BorderRadius.circular(6),
                                    border: Border.all(color: statusColor),
                                  ),
                                  child: Text(
                                    (kAlertStatusLabels[item.status] ?? item.status).toUpperCase(),
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w800,
                                      color: statusColor,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        item.message,
                                        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5),
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        'Atualizado em ${dtFmt.format(item.updatedAt)}'
                                        '${item.daysRemainingEst != null ? " • Est. ${item.daysRemainingEst!.toStringAsFixed(1).replaceAll('.', ',')}d" : ""}',
                                        style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                if (isAviso)
                                  OutlinedButton(
                                    onPressed: () => ref.read(alertsServiceProvider).updatePipelineEntry(
                                          alertId: item.id,
                                          selectedState: kAlertStatusPedido,
                                          message: item.message,
                                        ),
                                    child: const Text('Marcar Pedido'),
                                  ),
                                const SizedBox(width: 6),
                                FilledButton.icon(
                                  style: FilledButton.styleFrom(backgroundColor: AppColors.success),
                                  onPressed: () async {
                                    await ref.read(alertsServiceProvider).markReceivedAndResolve(item.id);
                                    if (context.mounted) {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        const SnackBar(
                                          content: Text('Marcado como Recebido → movido automaticamente para Resolvidos.'),
                                          backgroundColor: AppColors.success,
                                        ),
                                      );
                                    }
                                  },
                                  icon: const Icon(Icons.inventory_outlined, size: 16),
                                  label: const Text('Recebido'),
                                ),
                                const SizedBox(width: 6),
                                OutlinedButton(
                                  onPressed: () => _showForceResolveDialog(item),
                                  child: const Text('Forçar Resol.'),
                                ),
                                IconButton(
                                  tooltip: 'Editar fase / observação',
                                  onPressed: () => _showEditPipelineEntryDialog(item),
                                  icon: const Icon(Icons.edit_outlined, size: 19, color: AppColors.info),
                                ),
                                IconButton(
                                  tooltip: 'Excluir do pipeline',
                                  onPressed: () async {
                                    final ok = await confirmDeleteDialog(
                                      context,
                                      title: 'Excluir do Pipeline?',
                                      message: 'Tem certeza que deseja remover "${item.message}"?',
                                    );
                                    if (ok) {
                                      await ref.read(alertsServiceProvider).deleteAlert(item.id);
                                    }
                                  },
                                  icon: const Icon(Icons.delete_outline, size: 19, color: AppColors.danger),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildResolvedTab(AsyncValue<List<StockAlert>> pipelineAsync) {
    final dtFmt = DateFormat('dd/MM/yyyy HH:mm');

    return pipelineAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Erro ao carregar resolvidos: $e')),
      data: (items) {
        final resolved = items.where((a) => a.status == kAlertStatusResolvido).toList();

        return Column(
          children: [
            Row(
              children: [
                Text(
                  '${resolved.length} problema(s) resolvido(s) — você pode editar ou reabrir qualquer item.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const Spacer(),
                if (resolved.isNotEmpty)
                  OutlinedButton.icon(
                    onPressed: () async {
                      final ok = await confirmDeleteDialog(
                        context,
                        title: 'Limpar Histórico de Resolvidos?',
                        message: 'Todos os ${resolved.length} registro(s) resolvidos serão excluídos permanentemente.',
                        confirmLabel: 'Limpar Tudo',
                      );
                      if (ok) {
                        await ref.read(alertsServiceProvider).clearResolved();
                      }
                    },
                    icon: const Icon(Icons.delete_sweep_outlined, size: 17),
                    label: const Text('Limpar Histórico'),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Expanded(
              child: resolved.isEmpty
                  ? const Center(
                      child: Text(
                        'Nenhum item resolvido ainda.\nItens marcados como "Recebido" ou resolvidos manualmente aparecerão aqui.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: AppColors.textSecondary),
                      ),
                    )
                  : ListView.separated(
                      itemCount: resolved.length,
                      separatorBuilder: (context, index) => const SizedBox(height: 8),
                      itemBuilder: (context, index) {
                        final item = resolved[index];
                        final reason = item.resolutionReason ?? 'Resolvido';
                        final isAutoReceipt = reason.toLowerCase().startsWith('recebido');
                        final badgeColor = isAutoReceipt ? AppColors.success : AppColors.textSecondary;
                        final badgeBg = isAutoReceipt ? AppColors.successSoft : AppColors.background;

                        return Card(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                            child: Row(
                              children: [
                                Container(
                                  width: 112,
                                  padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 6),
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: badgeBg,
                                    borderRadius: BorderRadius.circular(6),
                                    border: Border.all(color: badgeColor),
                                  ),
                                  child: Text(
                                    isAutoReceipt ? 'RECEBIDO ✓' : 'FORÇADO ✓',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w800,
                                      color: badgeColor,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        item.message,
                                        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5),
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        'Motivo: $reason',
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                          color: isAutoReceipt ? AppColors.success : AppColors.warning,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        'Resolvido em ${dtFmt.format(item.resolvedAt ?? item.updatedAt)}',
                                        style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
                                      ),
                                    ],
                                  ),
                                ),
                                OutlinedButton.icon(
                                  onPressed: () => _showEditPipelineEntryDialog(item),
                                  icon: const Icon(Icons.edit_outlined, size: 16),
                                  label: const Text('Editar / Reabrir'),
                                ),
                                const SizedBox(width: 4),
                                IconButton(
                                  tooltip: 'Excluir registro',
                                  onPressed: () async {
                                    final ok = await confirmDeleteDialog(
                                      context,
                                      title: 'Excluir Registro Resolvido?',
                                      message: 'Tem certeza que deseja excluir "${item.message}"?',
                                    );
                                    if (ok) {
                                      await ref.read(alertsServiceProvider).deleteAlert(item.id);
                                    }
                                  },
                                  icon: const Icon(Icons.delete_outline, size: 19, color: AppColors.danger),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        );
      },
    );
  }

  Widget _stateOptionTile({
    required String value,
    required String groupValue,
    required String title,
    required String subtitle,
    required Color color,
    required ValueChanged<String> onSelect,
  }) {
    final selected = value == groupValue;
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: () => onSelect(value),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: selected ? color.withValues(alpha: 0.08) : AppColors.background,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: selected ? color : AppColors.border, width: selected ? 1.5 : 1),
          ),
          child: Row(
            children: [
              Icon(
                selected ? Icons.radio_button_checked : Icons.radio_button_off,
                color: selected ? color : AppColors.textSecondary,
                size: 20,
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
                        fontSize: 13,
                        color: selected ? color : AppColors.textPrimary,
                      ),
                    ),
                    Text(subtitle, style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _typeChip(String label, String value) {
    return ChoiceChip(
      label: Text(label, style: const TextStyle(fontSize: 12.5)),
      selected: _typeFilter == value,
      onSelected: (_) => setState(() => _typeFilter = value),
    );
  }

  Widget _pipeChip(String label, String value) {
    return ChoiceChip(
      label: Text(label, style: const TextStyle(fontSize: 12.5)),
      selected: _pipelineFilter == value,
      onSelected: (_) => setState(() => _pipelineFilter = value),
    );
  }
}