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

class AlertsScreen extends ConsumerStatefulWidget {
  final ValueChanged<int>? onNavigate;

  const AlertsScreen({super.key, this.onNavigate});

  @override
  ConsumerState<AlertsScreen> createState() => _AlertsScreenState();
}

class _AlertsScreenState extends ConsumerState<AlertsScreen> with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  String _invFilter = 'todos'; // todos, product, consumable
  String _valFilter = 'todos'; // todos, industrial, post_open, oil_wash
  String _pipelineFilter = 'todos'; // todos, aviso, pedido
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

  (Color, Color) _sevColors(AlertSeverity s) => switch (s) {
        AlertSeverity.critico => (AppColors.danger, AppColors.dangerSoft),
        AlertSeverity.urgente => (AppColors.warning, AppColors.warningSoft),
        AlertSeverity.atencao => (const Color(0xFF9A3412), AppColors.warningSoft),
        AlertSeverity.aviso => (AppColors.info, AppColors.infoSoft),
      };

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
      padding: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        onTap: () => onSelect(value),
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: selected ? color.withValues(alpha: 0.08) : AppColors.background,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: selected ? color : AppColors.border,
              width: selected ? 1.6 : 1,
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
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
                    Text(title, style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: selected ? color : AppColors.textPrimary)),
                    const SizedBox(height: 2),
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
                        final fullMessage =
                            note.isEmpty ? '${alert.title} — ${alert.detail}' : '${alert.title} — $note';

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
    final invAlerts = ref.watch(inventoryAlertsProvider);
    final expAlerts = ref.watch(expirationAlertsProvider);
    final routineAlerts = ref.watch(routineAlertsProvider);
    final valAlerts = [...expAlerts, ...routineAlerts];
    final pipelineAsync = ref.watch(stockAlertsStreamProvider);
    final industrialMap = {
      for (final b in ref.watch(industrialBreadsStreamProvider).valueOrNull ?? <IndustrialBread>[]) b.id: b,
    };

    final allSaved = pipelineAsync.valueOrNull ?? [];
    final openPipeline = allSaved.where((a) => a.status != kAlertStatusResolvido).toList();
    final resolved = allSaved.where((a) => a.status == kAlertStatusResolvido).toList();
    final dtFmt = DateFormat('dd/MM/yyyy HH:mm');

    final filteredInv = _invFilter == 'todos'
        ? invAlerts
        : invAlerts.where((a) => a.itemType == _invFilter).toList();

    final filteredVal = _valFilter == 'todos'
        ? valAlerts
        : valAlerts.where((a) => a.itemType == _valFilter).toList();

    final filteredPipe = _pipelineFilter == 'todos'
        ? openPipeline
        : openPipeline.where((a) => a.status == _pipelineFilter).toList();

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
                  'Fluxos separados: Estoque (Consumíveis 14d / Produtos 10d -> Pipeline de Pedidos)  •  '
                  'Validades (Pães Industriais DV e Pós-Aberto -> Reduzir / Retirar / Finalizar).',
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
              Tab(text: 'Estoque (${invAlerts.length})'),
              Tab(text: 'Validades (${valAlerts.length})'),
              Tab(text: 'Pipeline de Pedidos (${openPipeline.length})'),
              Tab(text: 'Resolvidos (${resolved.length})'),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Expanded(
          child: TabBarView(
            controller: _tabController,
            children: [
              // ABA 1: ESTOQUE (Produtos + Consumíveis -> Pipeline de Pedidos)
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: [
                            ChoiceChip(
                              label: Text('Todos (${invAlerts.length})'),
                              selected: _invFilter == 'todos',
                              onSelected: (_) => setState(() => _invFilter = 'todos'),
                            ),
                            ChoiceChip(
                              label: const Text('Produtos Padaria'),
                              selected: _invFilter == 'product',
                              onSelected: (_) => setState(() => _invFilter = 'product'),
                            ),
                            ChoiceChip(
                              label: const Text('Consumíveis & Embalagens'),
                              selected: _invFilter == 'consumable',
                              onSelected: (_) => setState(() => _invFilter = 'consumable'),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      OutlinedButton.icon(
                        onPressed: _showManualOrderDialog,
                        icon: const Icon(Icons.add_shopping_cart, size: 17),
                        label: const Text('Pedido Manual'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Expanded(
                    child: filteredInv.isEmpty
                        ? const AppEmptyState(
                            icon: Icons.inventory_2_outlined,
                            title: 'Estoque sob controle',
                            subtitle: 'Nenhum produto ou consumível em nível de alerta neste filtro.',
                          )
                        : ListView.separated(
                            itemCount: filteredInv.length,
                            separatorBuilder: (_, _) => const SizedBox(height: 8),
                            itemBuilder: (_, i) {
                              final a = filteredInv[i];
                              final (fg, bg) = _sevColors(a.severity);
                              return Card(
                                child: Padding(
                                  padding: const EdgeInsets.all(14),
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
                                                AppStatusBadge(label: a.severity.stageLabel, color: fg, backgroundColor: bg),
                                                AppStatusBadge(
                                                  label: a.itemType == 'product' ? 'Produto Padaria' : 'Consumível',
                                                  color: AppColors.textSecondary,
                                                  backgroundColor: AppColors.background,
                                                ),
                                              ],
                                            ),
                                            const SizedBox(height: 8),
                                            Text(a.title,
                                                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                                            const SizedBox(height: 2),
                                            Text(a.detail,
                                                style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary)),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      FilledButton.icon(
                                        onPressed: () => _showAlertStateDialog(a),
                                        icon: const Icon(Icons.assignment_turned_in_outlined, size: 17),
                                        label: const Text('Definir Estado'),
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

              // ABA 2: VALIDADES (Pães Industriais DV + Pós-Aberto + Lavagem Óleo)
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: [
                            ChoiceChip(
                              label: Text('Todas (${valAlerts.length})'),
                              selected: _valFilter == 'todos',
                              onSelected: (_) => setState(() => _valFilter = 'todos'),
                            ),
                            ChoiceChip(
                              label: const Text('Pães Industriais (DV)'),
                              selected: _valFilter == 'industrial',
                              onSelected: (_) => setState(() => _valFilter = 'industrial'),
                            ),
                            ChoiceChip(
                              label: const Text('Pós-Aberto (Freezer)'),
                              selected: _valFilter == 'post_open',
                              onSelected: (_) => setState(() => _valFilter = 'post_open'),
                            ),
                            ChoiceChip(
                              label: const Text('Rotina POP-14'),
                              selected: _valFilter == 'oil_wash',
                              onSelected: (_) => setState(() => _valFilter = 'oil_wash'),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      FilledButton.icon(
                        onPressed: _exportingPdf ? null : _exportIndustrialReport,
                        icon: _exportingPdf
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                              )
                            : const Icon(Icons.picture_as_pdf_outlined, size: 17),
                        label: const Text('Relatório PDF — Industriais'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Expanded(
                    child: filteredVal.isEmpty
                        ? const AppEmptyState(
                            icon: Icons.event_available_outlined,
                            title: 'Nenhuma validade crítica neste filtro',
                            subtitle: 'Sem Pães Industriais vencendo, Pós-Aberto vencendo ou pendências de óleo.',
                          )
                        : ListView.separated(
                            itemCount: filteredVal.length,
                            separatorBuilder: (_, _) => const SizedBox(height: 8),
                            itemBuilder: (_, i) {
                              final a = filteredVal[i];
                              final (fg, bg) = _sevColors(a.severity);
                              final bread = a.itemType == 'industrial' ? industrialMap[a.itemId] : null;
                              final typeLabel = switch (a.itemType) {
                                'industrial' => 'Pão Industrial (DV)',
                                'post_open' => 'Pós-Aberto',
                                _ => 'Rotina POP-14',
                              };

                              return Card(
                                child: Padding(
                                  padding: const EdgeInsets.all(14),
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
                                                AppStatusBadge(label: a.severity.stageLabel, color: fg, backgroundColor: bg),
                                                AppStatusBadge(
                                                  label: typeLabel,
                                                  color: AppColors.textSecondary,
                                                  backgroundColor: AppColors.background,
                                                ),
                                              ],
                                            ),
                                            const SizedBox(height: 8),
                                            Text(a.title,
                                                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                                            const SizedBox(height: 2),
                                            Text(a.detail,
                                                style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary)),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      if (bread != null) ...[
                                        if (bread.status == kIndustrialStatusAtivo) ...[
                                          OutlinedButton(
                                            onPressed: () => ref
                                                .read(industrialBreadServiceProvider)
                                                .updateStatus(bread, kIndustrialStatusReduzido),
                                            child: const Text('Preço Reduzido'),
                                          ),
                                          const SizedBox(width: 8),
                                        ],
                                        FilledButton(
                                          onPressed: () => ref
                                              .read(industrialBreadServiceProvider)
                                              .updateStatus(bread, kIndustrialStatusRetirado),
                                          child: const Text('Retirar'),
                                        ),
                                      ] else if (a.itemType == 'post_open')
                                        OutlinedButton.icon(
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
                                          icon: const Icon(Icons.check_circle_outline, size: 17),
                                          label: const Text('Finalizar Pacote'),
                                        )
                                      else if (widget.onNavigate != null)
                                        OutlinedButton.icon(
                                          onPressed: () => widget.onNavigate!(6),
                                          icon: const Icon(Icons.cleaning_services_outlined, size: 17),
                                          label: const Text('Abrir Limpeza'),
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

              // ABA 3: PIPELINE DE PEDIDOS (Somente Estoque)
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: [
                            ChoiceChip(
                              label: Text('Todos (${openPipeline.length})'),
                              selected: _pipelineFilter == 'todos',
                              onSelected: (_) => setState(() => _pipelineFilter = 'todos'),
                            ),
                            ChoiceChip(
                              label: const Text('Aviso'),
                              selected: _pipelineFilter == kAlertStatusAviso,
                              onSelected: (_) => setState(() => _pipelineFilter = kAlertStatusAviso),
                            ),
                            ChoiceChip(
                              label: const Text('Pedido'),
                              selected: _pipelineFilter == kAlertStatusPedido,
                              onSelected: (_) => setState(() => _pipelineFilter = kAlertStatusPedido),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      FilledButton.icon(
                        onPressed: _showManualOrderDialog,
                        icon: const Icon(Icons.add, size: 18),
                        label: const Text('Novo Pedido Manual'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Expanded(
                    child: filteredPipe.isEmpty
                        ? const AppEmptyState(
                            icon: Icons.local_shipping_outlined,
                            title: 'Pipeline de pedidos vazio',
                            subtitle: 'Envie alertas de estoque ou crie um pedido manual acima.',
                          )
                        : ListView.separated(
                            itemCount: filteredPipe.length,
                            separatorBuilder: (_, _) => const SizedBox(height: 8),
                            itemBuilder: (_, i) {
                              final item = filteredPipe[i];
                              final isPedido = item.status == kAlertStatusPedido;
                              return Card(
                                child: Padding(
                                  padding: const EdgeInsets.all(14),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Wrap(
                                              spacing: 6,
                                              children: [
                                                AppStatusBadge(
                                                  label: isPedido ? 'PEDIDO' : 'AVISO',
                                                  color: isPedido ? AppColors.info : AppColors.warning,
                                                  backgroundColor:
                                                      isPedido ? AppColors.infoSoft : AppColors.warningSoft,
                                                ),
                                                Text(
                                                  dtFmt.format(item.updatedAt),
                                                  style: const TextStyle(
                                                    fontSize: 12,
                                                    color: AppColors.textSecondary,
                                                  ),
                                                ),
                                              ],
                                            ),
                                            const SizedBox(height: 6),
                                            Text(item.message,
                                                style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5)),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      FilledButton.icon(
                                        style: FilledButton.styleFrom(backgroundColor: AppColors.success),
                                        onPressed: () =>
                                            ref.read(alertsServiceProvider).markReceivedAndResolve(item.id),
                                        icon: const Icon(Icons.check, size: 17),
                                        label: const Text('Recebido'),
                                      ),
                                      const SizedBox(width: 8),
                                      OutlinedButton(
                                        onPressed: () => _showForceResolveDialog(item),
                                        child: const Text('Forçar'),
                                      ),
                                      const SizedBox(width: 8),
                                      IconButton(
                                        tooltip: 'Editar item',
                                        onPressed: () => _showEditPipelineEntryDialog(item),
                                        icon: const Icon(Icons.edit_outlined, color: AppColors.info),
                                      ),
                                      IconButton(
                                        tooltip: 'Excluir',
                                        onPressed: () async {
                                          final ok = await confirmDeleteDialog(
                                            context,
                                            title: 'Excluir do Pipeline?',
                                            message: 'Remover "${item.message}" do Pipeline?',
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
                      Text(
                        'Histórico de Pedidos Resolvidos (${resolved.length})',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const Spacer(),
                      if (resolved.isNotEmpty)
                        OutlinedButton.icon(
                          onPressed: () async {
                            final ok = await confirmDeleteDialog(
                              context,
                              title: 'Limpar Resolvidos?',
                              message: 'Apagar todos os ${resolved.length} registros resolvidos?',
                            );
                            if (ok) {
                              await ref.read(alertsServiceProvider).clearResolved();
                            }
                          },
                          icon: const Icon(Icons.delete_sweep_outlined, size: 17, color: AppColors.danger),
                          label: const Text('Limpar Resolvidos', style: TextStyle(color: AppColors.danger)),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Expanded(
                    child: resolved.isEmpty
                        ? const AppEmptyState(
                            icon: Icons.check_circle_outline,
                            title: 'Nenhum pedido resolvido',
                          )
                        : ListView.separated(
                            itemCount: resolved.length,
                            separatorBuilder: (_, _) => const SizedBox(height: 8),
                            itemBuilder: (_, i) {
                              final item = resolved[i];
                              return Card(
                                child: ListTile(
                                  leading: const Icon(Icons.check_circle, color: AppColors.success),
                                  title: Text(item.message,
                                      style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5)),
                                  subtitle: Text(
                                    'Motivo: ${item.resolutionReason ?? "Resolvido"} • ${dtFmt.format(item.resolvedAt ?? item.updatedAt)}',
                                    style: const TextStyle(fontSize: 12),
                                  ),
                                  trailing: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      IconButton(
                                        tooltip: 'Editar ou Reabrir',
                                        onPressed: () => _showEditPipelineEntryDialog(item),
                                        icon: const Icon(Icons.edit_outlined, color: AppColors.info),
                                      ),
                                      IconButton(
                                        tooltip: 'Excluir',
                                        onPressed: () async {
                                          final ok = await confirmDeleteDialog(
                                            context,
                                            title: 'Excluir registro?',
                                            message: 'Remover "${item.message}" dos Resolvidos?',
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