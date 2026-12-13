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

class AndroidAlertsScreen extends ConsumerStatefulWidget {
  final int initialTab;

  const AndroidAlertsScreen({
    super.key,
    this.initialTab = 0,
  });

  @override
  ConsumerState<AndroidAlertsScreen> createState() => _AndroidAlertsScreenState();
}

class _AndroidAlertsScreenState extends ConsumerState<AndroidAlertsScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  final _searchCtrl = TextEditingController();
  String _stockTypeFilter = 'todos'; // 'todos', 'product', 'consumable'
  String _categoryFilter = 'Todas';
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
    if (alert.pipelineStatus == kAlertStatusPedido) return 'PEDIDO ENVIADO';
    if (alert.pipelineStatus == kAlertStatusAviso) return 'EM AVISO • ${alert.severity.stageLabel}';
    return alert.severity.stageLabel;
  }

  Future<void> _showStateSheet(DetectedAlert alert) async {
    String selectedState = alert.pipelineStatus ?? kAlertStatusPedido;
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

          Widget optionTile({
            required String value,
            required String title,
            required String subtitle,
            required Color color,
            required Color bg,
          }) {
            final selected = selectedState == value;
            return InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: () => setS(() => selectedState = value),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
                decoration: BoxDecoration(
                  color: selected ? bg : AppColors.surface,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: selected ? color : AppColors.border, width: selected ? 1.5 : 1),
                ),
                child: Row(
                  children: [
                    Icon(
                      selected ? Icons.radio_button_checked : Icons.radio_button_unchecked,
                      size: 19,
                      color: selected ? color : AppColors.textMuted,
                    ),
                    const SizedBox(width: 8),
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
                          Text(subtitle, style: AppTextStyles.bodySecondary.copyWith(fontSize: 11)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          }

          return Padding(
            padding: EdgeInsets.fromLTRB(16, 16, 16, MediaQuery.of(ctx).viewInsets.bottom + 16),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(alert.title, style: AppTextStyles.sectionTitle),
                  const SizedBox(height: 2),
                  Text(alert.detail, style: AppTextStyles.bodySecondary),
                  const SizedBox(height: 12),
                  optionTile(
                    value: kAlertStatusAviso,
                    title: 'Aviso (Em acompanhamento)',
                    subtitle: 'Reduz para Atenção e registra no pipeline',
                    color: AppColors.warning,
                    bg: AppColors.warningSoft,
                  ),
                  const SizedBox(height: 6),
                  optionTile(
                    value: kAlertStatusPedido,
                    title: 'Pedido (Comunicado ao gerente / CD)',
                    subtitle: 'Muda cor para azul (Pedido Enviado)',
                    color: AppColors.info,
                    bg: AppColors.infoSoft,
                  ),
                  const SizedBox(height: 6),
                  optionTile(
                    value: kAlertStatusRecebido,
                    title: 'Recebido (Auto-resolve)',
                    subtitle: 'Resolve e envia para Resolvidos',
                    color: AppColors.success,
                    bg: AppColors.successSoft,
                  ),
                  const SizedBox(height: 6),
                  optionTile(
                    value: kAlertStatusResolvido,
                    title: 'Forçar Resolução (Encerrar)',
                    subtitle: 'Exige justificativa e limpa alerta ativo',
                    color: AppColors.diaRed,
                    bg: AppColors.diaRedSoft,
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
                      autofocus: true,
                      maxLines: 2,
                      onChanged: (_) => setS(() {}),
                      decoration: const InputDecoration(
                        labelText: 'Justificativa obrigatória *',
                        hintText: 'Ex.: mudar de fornecedor...',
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
                              if (mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      isForce
                                          ? 'Resolvido manualmente e movido para Resolvidos.'
                                          : 'Estado atualizado no Pipeline.',
                                    ),
                                    backgroundColor: AppColors.success,
                                  ),
                                );
                              }
                            }
                          : null,
                      child: Text(isForce ? 'Forçar Resolução' : 'Confirmar Estado'),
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

  Future<void> _showIndustrialFinalizeSheet(IndustrialBread batch) async {
    int mode = 0; // 0 = Vendido (0 perda), 1 = Perda Total, 2 = Parcial
    int lossQty = 1;
    String cause = kIndustrialCauseVencido;
    final notesCtrl = TextEditingController();

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) {
          final maxQ = batch.quantity.clamp(1, 9999);
          final sold = mode == 0
              ? maxQ
              : mode == 1
                  ? 0
                  : (maxQ - lossQty).clamp(0, maxQ);
          final lost = mode == 0
              ? 0
              : mode == 1
                  ? maxQ
                  : lossQty.clamp(1, maxQ);

          return Padding(
            padding: EdgeInsets.fromLTRB(16, 16, 16, MediaQuery.of(ctx).viewInsets.bottom + 16),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Encerrar — ${batch.name}', style: AppTextStyles.sectionTitle),
                  Text('${batch.brand} • ${batch.quantity} un.', style: AppTextStyles.bodySecondary),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      ChoiceChip(
                        label: const Text('Vendido (0 perda)'),
                        selected: mode == 0,
                        onSelected: (_) => setS(() => mode = 0),
                      ),
                      ChoiceChip(
                        label: const Text('Perda Total'),
                        selected: mode == 1,
                        onSelected: (_) => setS(() => mode = 1),
                      ),
                      if (batch.quantity > 1)
                        ChoiceChip(
                          label: const Text('Parcial'),
                          selected: mode == 2,
                          onSelected: (_) => setS(() => mode = 2),
                        ),
                    ],
                  ),
                  if (mode == 2) ...[
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Perdidas (Vendidas: $sold):',
                            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                        AppThumbStepper(
                          value: lossQty.clamp(1, maxQ),
                          min: 1,
                          max: maxQ,
                          onChanged: (v) => setS(() => lossQty = v),
                        ),
                      ],
                    ),
                  ],
                  if (mode != 0) ...[
                    const SizedBox(height: 10),
                    InputDecorator(
                      decoration: const InputDecoration(
                        labelText: 'Causa da Perda Ind.',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: cause,
                          isExpanded: true,
                          items: kIndustrialPerdaCauses
                              .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                              .toList(),
                          onChanged: (v) {
                            if (v != null) setS(() => cause = v);
                          },
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: notesCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Observação (opcional)',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    height: 46,
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: mode == 0 ? AppColors.success : AppColors.diaRed,
                      ),
                      onPressed: () async {
                        await ref.read(industrialBreadServiceProvider).finalizeBatchOutcome(
                              batch: batch,
                              soldQty: sold,
                              lossQty: lost,
                              lossCause: cause,
                              notes: notesCtrl.text,
                            );
                        if (ctx.mounted) Navigator.pop(ctx);
                      },
                      child: Text(mode == 0 ? 'Confirmar Vendido (0 perda)' : 'Confirmar Encerramento'),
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

  Future<void> _exportNearExpiryPdf() async {
    if (_exportingPdf) return;
    setState(() => _exportingPdf = true);
    try {
      final path = await ref.read(industrialBreadServiceProvider).exportNearExpiryPdfReport(maxDaysAhead: 5);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('PDF salvo: $path'), backgroundColor: AppColors.success),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erro PDF: $e'), backgroundColor: AppColors.danger),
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

    final saved = ref.watch(stockAlertsStreamProvider).valueOrNull ?? [];
    final openPipe = saved.where((a) => a.status != kAlertStatusResolvido).toList();
    final resolved = saved.where((a) => a.status == kAlertStatusResolvido).toList();

    final breads = ref.watch(industrialBreadsStreamProvider).valueOrNull ?? [];
    final breadMap = {for (final b in breads) b.id: b};
    final tasks = ref.watch(cleaningTasksStreamProvider).valueOrNull ?? [];
    final taskMap = {for (final t in tasks) t.id: t};

    final dtFmt = DateFormat('dd/MM HH:mm');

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
    final filteredStock = baseByType.where((a) {
      if (_categoryFilter != 'Todas' && a.category != _categoryFilter) return false;
      if (q.isNotEmpty && !'${a.title} ${a.detail} ${a.category}'.toLowerCase().contains(q)) {
        return false;
      }
      return true;
    }).toList();

    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.diaRed,
        foregroundColor: Colors.white,
        title: const Text('Alertas (Estoque & Validades)'),
        actions: [
          IconButton(
            tooltip: 'PDF Validades',
            onPressed: _exportingPdf ? null : _exportNearExpiryPdf,
            icon: _exportingPdf
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                  )
                : const Icon(Icons.picture_as_pdf_outlined),
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          tabAlignment: TabAlignment.start,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          indicatorColor: Colors.white,
          tabs: [
            Tab(text: 'Estoque (${stockAlerts.length})'),
            Tab(text: 'Validades (${validityAndRoutine.length})'),
            Tab(text: 'Pipeline (${openPipe.length})'),
            Tab(text: 'Resolv. (${resolved.length})'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          // ABA 1: ESTOQUE (Ações tonais + Filtros por Categoria)
          Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
                child: AppSearchBar(
                  controller: _searchCtrl,
                  hintText: 'Buscar código, produto ou categoria...',
                  onChanged: (_) => setState(() {}),
                ),
              ),
              SizedBox(
                height: 38,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  children: [
                    ChoiceChip(
                      visualDensity: VisualDensity.compact,
                      label: Text('Todos (${stockAlerts.length})', style: const TextStyle(fontSize: 12)),
                      selected: _stockTypeFilter == 'todos',
                      onSelected: (_) => setState(() {
                        _stockTypeFilter = 'todos';
                        _categoryFilter = 'Todas';
                      }),
                    ),
                    const SizedBox(width: 6),
                    ChoiceChip(
                      visualDensity: VisualDensity.compact,
                      label: Text('Produtos (${prodAlerts.length})', style: const TextStyle(fontSize: 12)),
                      selected: _stockTypeFilter == 'product',
                      onSelected: (_) => setState(() {
                        _stockTypeFilter = 'product';
                        _categoryFilter = 'Todas';
                      }),
                    ),
                    const SizedBox(width: 6),
                    ChoiceChip(
                      visualDensity: VisualDensity.compact,
                      label: Text('Consumíveis (${consAlerts.length})', style: const TextStyle(fontSize: 12)),
                      selected: _stockTypeFilter == 'consumable',
                      onSelected: (_) => setState(() {
                        _stockTypeFilter = 'consumable';
                        _categoryFilter = 'Todas';
                      }),
                    ),
                  ],
                ),
              ),
              SizedBox(
                height: 38,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  children: [
                    FilterChip(
                      visualDensity: VisualDensity.compact,
                      label: Text('Todas (${baseByType.length})', style: const TextStyle(fontSize: 11.5)),
                      selected: _categoryFilter == 'Todas',
                      onSelected: (_) => setState(() => _categoryFilter = 'Todas'),
                    ),
                    ...availableCategories.map((cat) {
                      final count = catCounts[cat] ?? 0;
                      return Padding(
                        padding: const EdgeInsets.only(left: 6),
                        child: FilterChip(
                          visualDensity: VisualDensity.compact,
                          label: Text(
                            count > 0 ? '$cat ($count)' : cat,
                            style: TextStyle(
                              fontSize: 11.5,
                              color: count == 0 && _categoryFilter != cat ? AppColors.textMuted : null,
                            ),
                          ),
                          selected: _categoryFilter == cat,
                          onSelected: (_) => setState(() => _categoryFilter = cat),
                        ),
                      );
                    }),
                  ],
                ),
              ),
              const Divider(height: 10),
              Expanded(
                child: filteredStock.isEmpty
                    ? AppEmptyState(
                        icon: Icons.check_circle_outline,
                        title: _categoryFilter == 'Todas'
                            ? 'Nenhum alerta de estoque'
                            : 'Sem alertas em "$_categoryFilter"',
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(12, 4, 12, 20),
                        itemCount: filteredStock.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 8),
                        itemBuilder: (_, i) {
                          final a = filteredStock[i];
                          final (fg, bg) = _severityColors(a.severity, pipelineStatus: a.pipelineStatus);
                          final (btnColor, btnBg) = switch (a.pipelineStatus) {
                            kAlertStatusPedido => (AppColors.info, AppColors.infoSoft),
                            kAlertStatusAviso => (AppColors.warning, AppColors.warningSoft),
                            _ => (AppColors.diaRed, AppColors.diaRedSoft),
                          };
                          return Card(
                            child: Padding(
                              padding: const EdgeInsets.all(12),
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
                                        fontSize: 10.5,
                                      ),
                                      if (a.category.isNotEmpty)
                                        AppStatusBadge(
                                          label: a.category,
                                          color: AppColors.info,
                                          backgroundColor: AppColors.infoSoft,
                                          fontSize: 10.5,
                                        ),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  Text(a.title, style: AppTextStyles.itemPrimary.copyWith(fontSize: 13.5)),
                                  const SizedBox(height: 2),
                                  Text(a.detail, style: AppTextStyles.bodySecondary),
                                  const SizedBox(height: 8),
                                  Align(
                                    alignment: Alignment.centerRight,
                                    child: AppTonalButton(
                                      label: a.isHandledInPipeline ? 'Alterar Estado' : 'Definir Estado',
                                      icon: Icons.assignment_turned_in_outlined,
                                      color: btnColor,
                                      backgroundColor: btnBg,
                                      compact: true,
                                      onPressed: () => _showStateSheet(a),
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

          // ABA 2: VALIDADES & ROTINA (Ações tonais)
          validityAndRoutine.isEmpty
              ? const AppEmptyState(
                  icon: Icons.verified_outlined,
                  title: 'Nenhum alerta de validade ou rotina',
                )
              : ListView.separated(
                  padding: const EdgeInsets.all(12),
                  itemCount: validityAndRoutine.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (_, i) {
                    final a = validityAndRoutine[i];
                    final (fg, bg) = _severityColors(a.severity);
                    final batch = a.itemType == 'industrial' ? breadMap[a.itemId] : null;
                    final oilTask = a.itemType == 'oil_wash' ? taskMap[a.itemId] : null;

                    return Card(
                      child: Padding(
                        padding: const EdgeInsets.all(12),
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
                                  fontSize: 10.5,
                                ),
                                if (batch?.status == kIndustrialStatusCarrinho)
                                  const AppStatusBadge(
                                    label: 'NO CARRINHO',
                                    color: AppColors.info,
                                    backgroundColor: AppColors.infoSoft,
                                    fontSize: 10.5,
                                  ),
                                if (batch?.status == kIndustrialStatusReduzido)
                                  const AppStatusBadge(
                                    label: 'PREÇO REDUZIDO',
                                    color: AppColors.urgentOrange,
                                    backgroundColor: AppColors.urgentOrangeSoft,
                                    fontSize: 10.5,
                                  ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(a.title, style: AppTextStyles.itemPrimary.copyWith(fontSize: 13.5)),
                            const SizedBox(height: 2),
                            Text(a.detail, style: AppTextStyles.bodySecondary),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: [
                                if (batch != null) ...[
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
                                      label: 'Reduzir',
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
                                    onPressed: () => ref.read(industrialBreadServiceProvider).finalizeBatchOutcome(
                                          batch: batch,
                                          soldQty: batch.quantity,
                                          lossQty: 0,
                                        ),
                                  ),
                                  AppTonalButton(
                                    label: 'Perda',
                                    icon: Icons.delete_outline,
                                    color: AppColors.danger,
                                    backgroundColor: AppColors.dangerSoft,
                                    compact: true,
                                    onPressed: () => _showIndustrialFinalizeSheet(batch),
                                  ),
                                ] else if (a.itemType == 'post_open')
                                  AppTonalButton(
                                    label: 'Finalizar Pacote',
                                    icon: Icons.check,
                                    color: AppColors.success,
                                    backgroundColor: AppColors.successSoft,
                                    compact: true,
                                    onPressed: () => ref.read(inventoryServiceProvider).finishOpenPackage(a.itemId),
                                  )
                                else if (oilTask != null)
                                  AppTonalButton(
                                    label: 'Concluir Lavagem',
                                    icon: Icons.cleaning_services_outlined,
                                    color: AppColors.success,
                                    backgroundColor: AppColors.successSoft,
                                    compact: true,
                                    onPressed: () => ref.read(cleaningServiceProvider).logTaskStatus(
                                          task: oilTask,
                                          scheduledDateIso: formatIsoDate(DateTime.now()),
                                          status: kCleaningStatusDone,
                                        ),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),

          // ABA 3: PIPELINE ABERTO
          openPipe.isEmpty
              ? const AppEmptyState(icon: Icons.shopping_cart_outlined, title: 'Pipeline vazio')
              : ListView.separated(
                  padding: const EdgeInsets.all(12),
                  itemCount: openPipe.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (_, i) {
                    final item = openPipe[i];
                    final isPedido = item.status == kAlertStatusPedido;
                    return Card(
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            AppStatusBadge(
                              label: isPedido ? 'PEDIDO ENVIADO' : 'EM AVISO',
                              color: isPedido ? AppColors.info : AppColors.warning,
                              backgroundColor: isPedido ? AppColors.infoSoft : AppColors.warningSoft,
                              fontSize: 10.5,
                            ),
                            const SizedBox(height: 6),
                            Text(item.message, style: AppTextStyles.itemPrimary.copyWith(fontSize: 13.5)),
                            const SizedBox(height: 2),
                            Text(dtFmt.format(item.updatedAt), style: AppTextStyles.bodySecondary),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                AppTonalButton(
                                  label: 'Recebido',
                                  icon: Icons.check,
                                  color: AppColors.success,
                                  backgroundColor: AppColors.successSoft,
                                  compact: true,
                                  onPressed: () =>
                                      ref.read(alertsServiceProvider).markReceivedAndResolve(item.id),
                                ),
                                const SizedBox(width: 8),
                                OutlinedButton(
                                  style: OutlinedButton.styleFrom(visualDensity: VisualDensity.compact),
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

          // ABA 4: RESOLVIDOS
          resolved.isEmpty
              ? const AppEmptyState(icon: Icons.history, title: 'Nenhum resolvido')
              : ListView.separated(
                  padding: const EdgeInsets.all(12),
                  itemCount: resolved.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (_, i) {
                    final item = resolved[i];
                    final isForced = (item.resolutionReason ?? '').startsWith('Forçado:');
                    return Card(
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            AppStatusBadge(
                              label: isForced ? 'RESOLUÇÃO FORÇADA' : 'RECEBIDO • RESOLVIDO',
                              color: isForced ? AppColors.warning : AppColors.success,
                              backgroundColor: isForced ? AppColors.warningSoft : AppColors.successSoft,
                              fontSize: 10.5,
                            ),
                            const SizedBox(height: 6),
                            Text(item.message, style: AppTextStyles.itemPrimary.copyWith(fontSize: 13.5)),
                            const SizedBox(height: 2),
                            Text(
                              '${item.resolutionReason ?? "Resolvido"}\n${dtFmt.format(item.resolvedAt ?? item.updatedAt)}',
                              style: AppTextStyles.bodySecondary,
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                AppTonalButton(
                                  label: 'Reabrir',
                                  icon: Icons.replay,
                                  color: AppColors.info,
                                  backgroundColor: AppColors.infoSoft,
                                  compact: true,
                                  onPressed: () => ref.read(alertsServiceProvider).reopenAlert(item.id),
                                ),
                                const SizedBox(width: 6),
                                IconButton(
                                  visualDensity: VisualDensity.compact,
                                  onPressed: () => _showEditSheet(item),
                                  icon: const Icon(Icons.edit_outlined, size: 19, color: AppColors.info),
                                ),
                                IconButton(
                                  visualDensity: VisualDensity.compact,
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
                                  icon: const Icon(Icons.delete_outline, size: 19, color: AppColors.danger),
                                ),
                              ],
                            ),
                          ],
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