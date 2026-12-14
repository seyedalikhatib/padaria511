import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/database/app_database.dart';
import '../../../domain/services/industrial_bread_service.dart';
import '../../../domain/services/production_service.dart';
import '../../shared/confirm_delete_dialog.dart';
import '../../shared/ui_kit.dart';

class IndustrialBreadsScreen extends ConsumerStatefulWidget {
  const IndustrialBreadsScreen({super.key});

  @override
  ConsumerState<IndustrialBreadsScreen> createState() => _IndustrialBreadsScreenState();
}

class _IndustrialBreadsScreenState extends ConsumerState<IndustrialBreadsScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  final _searchCtrl = TextEditingController();
  final _searchFocus = FocusNode();

  // Filtros Prateleira
  String _statusFilter = 'ativos'; // ativos, caminhão, pre_app, vendidos, retirados
  String _brandFilter = 'Todas';
  String _sortBy = 'dv'; // dv, brand

  // Estado Modo Caminhão (Receber Mercadoria)
  DateTime _truckReceiptDate = DateTime.now();
  String _truckSelectedBrand = '';
  IndustrialCatalogItem? _truckSelectedItem;
  final _truckQtyCtrl = TextEditingController(text: '10');
  DateTime _truckItemDv = DateTime.now().add(const Duration(days: 20));
  final List<TruckDeliveryItemInput> _stagedTruckItems = [];

  // Data Perda Ind.
  DateTime _perdaDate = DateTime.now();
  bool _exportingPdf = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 5, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchCtrl.dispose();
    _searchFocus.dispose();
    _truckQtyCtrl.dispose();
    super.dispose();
  }

  (Color fg, Color bg) _warningStageColors(IndustrialWarningStage stage) => switch (stage) {
        IndustrialWarningStage.vencidoAguardando => (AppColors.danger, AppColors.dangerSoft),
        IndustrialWarningStage.critico1d => (AppColors.danger, AppColors.dangerSoft),
        IndustrialWarningStage.urgente3d => (AppColors.urgentOrange, AppColors.urgentOrangeSoft),
        IndustrialWarningStage.aviso5d => (AppColors.warning, AppColors.warningSoft),
        IndustrialWarningStage.aviso7d => (AppColors.weatherChuva, AppColors.weatherChuvaSoft),
        IndustrialWarningStage.aviso10d => (AppColors.textSecondary, AppColors.surfaceSubtle),
        IndustrialWarningStage.none => (AppColors.success, AppColors.successSoft),
      };

  Color _pipelineColor(String status) => switch (status) {
        kIndustrialStatusAppInterno => AppColors.weatherChuva,
        kIndustrialStatusCarrinhoPedido => AppColors.warning,
        kIndustrialStatusEtiquetado => AppColors.urgentOrange,
        kIndustrialStatusVendido => AppColors.success,
        kIndustrialStatusRetirado => AppColors.danger,
        _ => AppColors.textMuted,
      };

  void _shiftPerdaDate(int deltaDays) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final next =
        DateTime(_perdaDate.year, _perdaDate.month, _perdaDate.day).add(Duration(days: deltaDays));
    if (next.isAfter(today)) return;
    setState(() => _perdaDate = next);
  }

  Future<void> _pickPerdaDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _perdaDate,
      firstDate: now.subtract(const Duration(days: 60)),
      lastDate: now,
      locale: const Locale('pt', 'BR'),
    );
    if (picked != null && mounted) setState(() => _perdaDate = picked);
  }

  Future<void> _showNearExpiryReportDialog() async {
    int selectedDays = 10;
    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          title: const Text('Relatório PDF — Perto de Vencimento'),
          content: SizedBox(
            width: 440,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Gera um PDF com todos os lotes ativos vencidos e os que vencem dentro da janela selecionada:',
                  style: AppTextStyles.bodySecondary,
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [3, 5, 7, 10, 15].map((d) {
                    return ChoiceChip(
                      label: Text('Vencidos + até ${d}d'),
                      selected: selectedDays == d,
                      onSelected: (_) => setD(() => selectedDays = d),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
          actions: [
            OutlinedButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
            FilledButton.icon(
              onPressed: () async {
                Navigator.pop(ctx);
                await _runNearExpiryPdf(selectedDays);
              },
              icon: const Icon(Icons.picture_as_pdf_outlined, size: 18),
              label: const Text('Gerar Relatório PDF'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _runNearExpiryPdf(int maxDaysAhead) async {
    if (_exportingPdf) return;
    setState(() => _exportingPdf = true);
    try {
      final path = await ref
          .read(industrialBreadServiceProvider)
          .exportNearExpiryPdfReport(maxDaysAhead: maxDaysAhead);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Relatório PDF salvo em: $path'), backgroundColor: AppColors.success),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erro ao gerar relatório PDF: $e'), backgroundColor: AppColors.danger),
        );
      }
    } finally {
      if (mounted) setState(() => _exportingPdf = false);
    }
  }

  /// Avança exatamente 1 etapa do pipeline com Undo de 30 segundos
  Future<void> _advanceStepWithUndo(IndustrialBread batch) async {
    final prev = batch;
    final next = await ref.read(industrialBreadServiceProvider).advancePipelineStep(batch);
    if (next == null || !mounted) return;
    final nextLabel = kIndustrialPipelineLabels[next] ?? next;
    showUndoSnackBar(
      context,
      message: '${batch.name} avançou para "$nextLabel".',
      undoConfirmedMessage: 'Etapa de ${batch.name} restaurada.',
      onUndo: () => ref.read(industrialBreadServiceProvider).restoreBatchSnapshot(prev),
    );
  }

  /// Atalho 1-clique para Vendido (0 perda) com Undo de 30 segundos
  Future<void> _markBatchSoldZeroLoss(IndustrialBread batch) async {
    final prev = batch;
    await ref.read(industrialBreadServiceProvider).finalizeBatchOutcome(
          batch: batch,
          soldQty: batch.quantity,
          lossQty: 0,
        );
    if (!mounted) return;
    showUndoSnackBar(
      context,
      message: '${batch.name} encerrado como Vendido (0 perda)!',
      undoConfirmedMessage: '${batch.name} reaberto na prateleira.',
      backgroundColor: AppColors.success,
      onUndo: () => ref.read(industrialBreadServiceProvider).restoreBatchSnapshot(prev),
    );
  }

  /// Check-in não-destrutivo na prateleira (Perto de Vencimento):
  /// mostra "Vendido até hoje = Recebido - Prateleira" em tempo real e trava contagem <= receivedQty
  Future<void> _showShelfCheckInDialog(IndustrialBatchMetrics metrics) async {
    final batch = metrics.batch;
    final isRec = metrics.isRecebimento;
    final maxAllowed = isRec ? (metrics.receivedQty ?? batch.quantity) : 9999;
    final qtyCtrl = TextEditingController(text: '${metrics.currentShelfQty}');
    final suggestedNext = nextIndustrialPipelineStatus(batch.status);
    bool advancePipeline = suggestedNext != null;
    final fmt = DateFormat('dd/MM/yyyy');

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) {
          final rawTyped = int.tryParse(qtyCtrl.text.trim());
          final valid = rawTyped != null && rawTyped >= 0 && rawTyped <= maxAllowed;
          final counted = (rawTyped ?? 0).clamp(0, maxAllowed);
          final impliedSold = isRec ? (maxAllowed - counted).clamp(0, maxAllowed) : null;

          return AlertDialog(
            title: Text('Contar Prateleira — ${batch.name}'),
            content: SizedBox(
              width: 470,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${batch.brand} • DV ${fmt.format(parseIsoDate(batch.expiryDate))}'
                    '${isRec ? " • Recebido no caminhão: $maxAllowed un." : " • Estoque Pré-App"}',
                    style: AppTextStyles.bodySecondary,
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: qtyCtrl,
                    autofocus: true,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    onChanged: (_) => setD(() {}),
                    decoration: InputDecoration(
                      labelText: isRec
                          ? 'Quantidade restante na prateleira/carrinho (0 a $maxAllowed) *'
                          : 'Quantidade restante na prateleira/carrinho *',
                      errorText: rawTyped != null && rawTyped > maxAllowed
                          ? 'Não pode exceder a quantidade recebida ($maxAllowed un.).'
                          : null,
                      border: const OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: counted == 0 ? AppColors.successSoft : AppColors.surfaceSubtle,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: counted == 0 ? AppColors.success.withValues(alpha: 0.35) : AppColors.border,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (isRec)
                          Text(
                            counted == 0
                                ? 'Vendido até hoje: $maxAllowed / $maxAllowed un. (100% — encerrará com 0 perda!)'
                                : 'Vendido até hoje: $impliedSold de $maxAllowed un. • Restam $counted un. em risco',
                            style: AppTextStyles.metricNumber(
                              fontSize: 13,
                              color: counted == 0 ? AppColors.success : AppColors.metricVenda,
                            ),
                          )
                        else
                          Text(
                            counted == 0
                                ? '0 restantes — lote Pré-App será encerrado como Vendido (0 perda).'
                                : 'Restam $counted un. (lote Pré-App não entra no % Perda de caminhão).',
                            style: AppTextStyles.bodySecondary,
                          ),
                      ],
                    ),
                  ),
                  if (suggestedNext != null && counted > 0) ...[
                    const SizedBox(height: 10),
                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                      value: advancePipeline,
                      onChanged: (v) => setD(() => advancePipeline = v ?? false),
                      title: Text(
                        'Avançar etapa para "${kIndustrialPipelineLabels[suggestedNext]}"',
                        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            actions: [
              OutlinedButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
              FilledButton.icon(
                onPressed: valid
                    ? () async {
                        final prev = batch;
                        await ref.read(industrialBreadServiceProvider).recordShelfCheckIn(
                              batch: batch,
                              countedQty: counted,
                              nextStatus: (advancePipeline && counted > 0) ? suggestedNext : null,
                            );
                        if (ctx.mounted) Navigator.pop(ctx);
                        if (mounted) {
                          showUndoSnackBar(
                            context,
                            message: counted == 0
                                ? '${batch.name}: 0 restantes — encerrado como Vendido!'
                                : isRec
                                    ? '${batch.name}: $counted na prateleira ($impliedSold vendidos até hoje).'
                                    : '${batch.name}: contagem atualizada para $counted un.',
                            undoConfirmedMessage: 'Contagem de ${batch.name} desfeita.',
                            onUndo: () =>
                                ref.read(industrialBreadServiceProvider).restoreBatchSnapshot(prev),
                          );
                        }
                      }
                    : null,
                icon: const Icon(Icons.check, size: 17),
                label: Text(counted == 0 ? 'Encerrar (100% Vendido)' : 'Salvar Contagem'),
              ),
            ],
          );
        },
      ),
    );
  }

  /// Encerramento explícito: Vendido (0 perda), Perda Total ou Parcial (com Undo de 30s)
  Future<void> _showFinalizeBatchDialog(IndustrialBread batch, {int initialMode = 1}) async {
    int mode = initialMode; // 0 = Vendido (0 perda), 1 = Perda Total, 2 = Parcial
    final maxQ = batch.quantity.clamp(1, 9999);
    final lossCtrl = TextEditingController(text: '${mode == 2 ? 1 : maxQ}');
    String cause = kIndustrialCauseVencido;
    DateTime loggedDate = DateTime.now();
    final notesCtrl = TextEditingController();
    final fmt = DateFormat('dd/MM/yyyy');

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) {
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
          final needsNote = mode != 0 && cause == 'Outro' && notesCtrl.text.trim().isEmpty;
          final invalidPartial = mode == 2 && (lossQty <= 0 || lossQty > maxQ);

          return AlertDialog(
            title: Text('Encerrar Lote — ${batch.name}'),
            content: SizedBox(
              width: 480,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${batch.brand} • $maxQ un. restantes • DV ${fmt.format(parseIsoDate(batch.expiryDate))}',
                      style: AppTextStyles.bodySecondary,
                    ),
                    const SizedBox(height: 12),
                    const Text('Qual foi o desfecho deste lote?',
                        style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                    const SizedBox(height: 8),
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
                          label: Text('Perda Total ($maxQ un.)'),
                          selected: mode == 1,
                          onSelected: (_) => setD(() => mode = 1),
                        ),
                        if (maxQ > 1)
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
                          labelText: 'Unidades perdidas (de $maxQ) *',
                          helperText: 'Vendidas: $soldQty un. • Perda Ind.: $lossQty un.',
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
                          contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 4),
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
                      Row(
                        children: [
                          Expanded(
                            child: Text('Data da Perda: ${fmt.format(loggedDate)}',
                                style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                          ),
                          OutlinedButton.icon(
                            onPressed: () async {
                              final picked = await showDatePicker(
                                context: ctx,
                                initialDate: loggedDate,
                                firstDate: DateTime.now().subtract(const Duration(days: 60)),
                                lastDate: DateTime.now(),
                                locale: const Locale('pt', 'BR'),
                              );
                              if (picked != null) setD(() => loggedDate = picked);
                            },
                            icon: const Icon(Icons.calendar_today, size: 15),
                            label: const Text('Data'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: notesCtrl,
                        onChanged: (_) => setD(() {}),
                        decoration: InputDecoration(
                          labelText: cause == 'Outro' ? 'Descreva o motivo *' : 'Observação (opcional)',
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
                style: FilledButton.styleFrom(
                  backgroundColor: mode == 0 ? AppColors.success : AppColors.diaRed,
                ),
                onPressed: (!needsNote && !invalidPartial)
                    ? () async {
                        final prev = batch;
                        final createdPerdaId =
                            await ref.read(industrialBreadServiceProvider).finalizeBatchOutcome(
                                  batch: batch,
                                  soldQty: soldQty,
                                  lossQty: lossQty,
                                  lossCause: cause,
                                  loggedDateIso: formatIsoDate(loggedDate),
                                  notes: notesCtrl.text,
                                );
                        if (ctx.mounted) Navigator.pop(ctx);
                        if (mounted) {
                          final msg = lossQty == 0
                              ? '${batch.name} encerrado como Vendido (0 perda)!'
                              : soldQty > 0
                                  ? 'Parcial: $soldQty vend. + $lossQty perda em Perda Ind.'
                                  : 'Perda Ind. registrada: -$lossQty un. de ${batch.name}.';
                          showUndoSnackBar(
                            context,
                            message: msg,
                            undoConfirmedMessage: 'Encerramento de ${batch.name} desfeito.',
                            backgroundColor: lossQty == 0 ? AppColors.success : AppColors.sidebarBg,
                            onUndo: () => ref.read(industrialBreadServiceProvider).restoreBatchSnapshot(
                                  prev,
                                  deletePerdaEntryId: createdPerdaId,
                                ),
                          );
                        }
                      }
                    : null,
                icon: Icon(mode == 0 ? Icons.check_circle_outline : Icons.delete_outline, size: 17),
                label: Text(mode == 0 ? 'Confirmar Vendido' : 'Confirmar Encerramento'),
              ),
            ],
          );
        },
      ),
    );
  }

  /// Cadastro de Estoque Pré-App na Vitrine ou Edição de Lote existente
  Future<void> _showPreAppOrEditBatchDialog({
    IndustrialBread? existingBatch,
    IndustrialCatalogItem? preselectedCatalog,
    required List<IndustrialCatalogItem> catalog,
    required List<String> brands,
  }) async {
    final localCatalog = [...catalog];
    final localBrands = [...brands];
    IndustrialCatalogItem? initialItem = preselectedCatalog;

    if (initialItem == null && existingBatch != null) {
      for (final c in localCatalog) {
        if ((existingBatch.catalogId != null && c.id == existingBatch.catalogId) ||
            (c.brand.toUpperCase() == existingBatch.brand.toUpperCase() &&
                c.name.toLowerCase() == existingBatch.name.toLowerCase())) {
          initialItem = c;
          break;
        }
      }
    }

    String selectedBrand = initialItem?.brand.toUpperCase() ??
        existingBatch?.brand.toUpperCase() ??
        (localBrands.isNotEmpty ? localBrands.first : '');
    IndustrialCatalogItem? selectedItem = initialItem;
    final qtyCtrl = TextEditingController(text: '${existingBatch?.quantity ?? 1}');
    DateTime dv = existingBatch != null
        ? parseIsoDate(existingBatch.expiryDate)
        : DateTime.now().add(const Duration(days: 7));
    String status = existingBatch?.status ?? kIndustrialStatusAtivo;
    final isEditingRecebimento = existingBatch?.batchOrigin == kIndustrialOriginRecebimento;
    final fmt = DateFormat('dd/MM/yyyy');

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) {
          final brandItems = localCatalog
              .where((c) => selectedBrand.isEmpty || c.brand.toUpperCase() == selectedBrand)
              .toList();
          if (selectedItem != null && !brandItems.any((c) => c.id == selectedItem!.id)) {
            selectedItem = brandItems.isNotEmpty ? brandItems.first : null;
          }
          final qty = int.tryParse(qtyCtrl.text) ?? 0;

          return AlertDialog(
            title: Text(
              existingBatch == null
                  ? 'Registrar Estoque Atual na Vitrine (Pré-App)'
                  : 'Editar Lote DV (${isEditingRecebimento ? "Caminhão CD" : "Pré-App"})',
            ),
            content: SizedBox(
              width: 520,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (existingBatch == null) ...[
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppColors.infoSoft,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Text(
                          'Use esta opção apenas para produtos que já estavam na prateleira antes do rastreio. '
                          'Eles recebem os 5 avisos de vencimento sem distorcer o % Perda dos caminhões.',
                          style: TextStyle(fontSize: 12, color: AppColors.info, fontWeight: FontWeight.w600),
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                    Row(
                      children: [
                        const Expanded(
                          child: Text('Produto do Catálogo:',
                              style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
                        ),
                        TextButton.icon(
                          onPressed: () async {
                            final created = await _showCatalogDialog(knownBrands: localBrands);
                            if (created != null && ctx.mounted) {
                              setD(() {
                                localCatalog.removeWhere((e) => e.id == created.id);
                                localCatalog.add(created);
                                if (!localBrands.contains(created.brand)) {
                                  localBrands.add(created.brand);
                                  localBrands.sort();
                                }
                                selectedBrand = created.brand;
                                selectedItem = created;
                              });
                            }
                          },
                          icon: const Icon(Icons.add, size: 17),
                          label: const Text('Novo Produto'),
                        ),
                      ],
                    ),
                    if (localBrands.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      InputDecorator(
                        decoration: const InputDecoration(
                          labelText: 'Marca',
                          border: OutlineInputBorder(),
                          contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            value: localBrands.contains(selectedBrand) ? selectedBrand : localBrands.first,
                            isExpanded: true,
                            items: localBrands.map((b) => DropdownMenuItem(value: b, child: Text(b))).toList(),
                            onChanged: (v) {
                              if (v == null) return;
                              setD(() {
                                selectedBrand = v;
                                final matches = localCatalog.where((c) => c.brand == v).toList();
                                selectedItem = matches.isNotEmpty ? matches.first : null;
                              });
                            },
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      InputDecorator(
                        decoration: const InputDecoration(
                          labelText: 'Produto *',
                          border: OutlineInputBorder(),
                          contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            value: selectedItem?.id,
                            hint: const Text('Selecione um produto...'),
                            isExpanded: true,
                            items: brandItems
                                .map((c) =>
                                    DropdownMenuItem(value: c.id, child: Text(c.name, overflow: TextOverflow.ellipsis)))
                                .toList(),
                            onChanged: (id) {
                              if (id == null) return;
                              setD(() => selectedItem = brandItems.firstWhere((c) => c.id == id));
                            },
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: qtyCtrl,
                            keyboardType: TextInputType.number,
                            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                            onChanged: (_) => setD(() {}),
                            decoration: const InputDecoration(
                              labelText: 'Quantidade na Prateleira *',
                              border: OutlineInputBorder(),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 16)),
                            onPressed: () async {
                              final picked = await showDatePicker(
                                context: ctx,
                                initialDate: dv,
                                firstDate: DateTime.now().subtract(const Duration(days: 30)),
                                lastDate: DateTime.now().add(const Duration(days: 365)),
                                locale: const Locale('pt', 'BR'),
                              );
                              if (picked != null) setD(() => dv = picked);
                            },
                            icon: const Icon(Icons.calendar_today, size: 17),
                            label: Text('DV: ${fmt.format(dv)}'),
                          ),
                        ),
                      ],
                    ),
                    if (existingBatch != null) ...[
                      const SizedBox(height: 12),
                      const Text('Etapa no Fluxo:', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          for (final st in [
                            kIndustrialStatusAtivo,
                            kIndustrialStatusAppInterno,
                            kIndustrialStatusCarrinhoPedido,
                            kIndustrialStatusEtiquetado,
                          ])
                            ChoiceChip(
                              label: Text(kIndustrialPipelineLabels[st] ?? st),
                              selected: status == st,
                              onSelected: (_) => setD(() => status = st),
                            ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
            actions: [
              OutlinedButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
              FilledButton.icon(
                onPressed: ((selectedItem != null || existingBatch != null) && qty > 0)
                    ? () async {
                        final service = ref.read(industrialBreadServiceProvider);
                        final dvIso = formatIsoDate(dv);
                        final targetName = selectedItem?.name ?? existingBatch!.name;
                        final targetBrand = selectedItem?.brand ?? existingBatch!.brand;
                        final targetBarcode = selectedItem?.barcode ?? existingBatch!.barcode;

                        await service.saveBatch(
                          existingBatchId: existingBatch?.id,
                          catalogItem: selectedItem,
                          barcode: targetBarcode,
                          name: targetName,
                          brand: targetBrand,
                          quantity: qty,
                          expiryDateIso: dvIso,
                          status: status,
                          batchOrigin: existingBatch?.batchOrigin ?? kIndustrialOriginPrateleiraInicial,
                          mergeIntoExistingSameDv: existingBatch == null,
                        );
                        if (ctx.mounted) Navigator.pop(ctx);
                      }
                    : null,
                icon: const Icon(Icons.save_outlined, size: 18),
                label: Text(existingBatch == null ? 'Salvar Estoque Pré-App' : 'Atualizar Lote'),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _showLogIndustrialPerdaDialog({
    IndustrialBread? fromBatch,
    required List<IndustrialCatalogItem> catalog,
    required List<String> brands,
  }) async {
    String selectedBrand = fromBatch?.brand.toUpperCase() ?? (brands.isNotEmpty ? brands.first : '');
    IndustrialCatalogItem? selectedItem;
    if (fromBatch == null && catalog.isNotEmpty) {
      final matches =
          catalog.where((c) => selectedBrand.isEmpty || c.brand.toUpperCase() == selectedBrand).toList();
      selectedItem = matches.isNotEmpty ? matches.first : catalog.first;
    }

    final qtyCtrl = TextEditingController(text: '${(fromBatch?.quantity ?? 1).clamp(1, 9999)}');
    final customNameCtrl = TextEditingController();
    final notesCtrl = TextEditingController();
    String cause = kIndustrialCauseVencido;
    DateTime loggedDate = _perdaDate;
    final fmt = DateFormat('dd/MM/yyyy');

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) {
          final brandItems = catalog
              .where((c) => selectedBrand.isEmpty || c.brand.toUpperCase() == selectedBrand)
              .toList();
          if (fromBatch == null &&
              selectedItem != null &&
              !brandItems.any((c) => c.id == selectedItem!.id)) {
            selectedItem = brandItems.isNotEmpty ? brandItems.first : null;
          }

          final qty = int.tryParse(qtyCtrl.text) ?? 0;
          final hasName = fromBatch != null || selectedItem != null || customNameCtrl.text.trim().isNotEmpty;
          final needsNote = cause == 'Outro' && notesCtrl.text.trim().isEmpty;

          return AlertDialog(
            title: const Text('Registrar Perda — Pão Industrial'),
            content: SizedBox(
              width: 480,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (fromBatch != null) ...[
                      Text('${fromBatch.name} (${fromBatch.brand})', style: AppTextStyles.itemPrimary),
                      Text('DV: ${fmt.format(parseIsoDate(fromBatch.expiryDate))}',
                          style: AppTextStyles.bodySecondary),
                    ] else if (catalog.isNotEmpty) ...[
                      if (brands.isNotEmpty) ...[
                        InputDecorator(
                          decoration: const InputDecoration(
                            labelText: 'Marca',
                            border: OutlineInputBorder(),
                            contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                          ),
                          child: DropdownButtonHideUnderline(
                            child: DropdownButton<String>(
                              value: brands.contains(selectedBrand) ? selectedBrand : brands.first,
                              isExpanded: true,
                              items: brands.map((b) => DropdownMenuItem(value: b, child: Text(b))).toList(),
                              onChanged: (v) {
                                if (v == null) return;
                                setD(() {
                                  selectedBrand = v;
                                  final matches = catalog.where((c) => c.brand.toUpperCase() == v).toList();
                                  selectedItem = matches.isNotEmpty ? matches.first : null;
                                });
                              },
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                      ],
                      InputDecorator(
                        decoration: const InputDecoration(
                          labelText: 'Produto Industrial *',
                          border: OutlineInputBorder(),
                          contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            value: selectedItem?.id,
                            isExpanded: true,
                            items: brandItems
                                .map((c) =>
                                    DropdownMenuItem(value: c.id, child: Text(c.name, overflow: TextOverflow.ellipsis)))
                                .toList(),
                            onChanged: (id) {
                              if (id == null) return;
                              setD(() => selectedItem = brandItems.firstWhere((c) => c.id == id));
                            },
                          ),
                        ),
                      ),
                    ] else
                      TextField(
                        controller: customNameCtrl,
                        onChanged: (_) => setD(() {}),
                        decoration: const InputDecoration(
                          labelText: 'Nome do Pão Industrial *',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    const SizedBox(height: 12),
                    InputDecorator(
                      decoration: const InputDecoration(
                        labelText: 'Causa da Perda',
                        border: OutlineInputBorder(),
                        contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 4),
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
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: qtyCtrl,
                            keyboardType: TextInputType.number,
                            onChanged: (_) => setD(() {}),
                            decoration: const InputDecoration(
                              labelText: 'Quantidade perdida *',
                              border: OutlineInputBorder(),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 16)),
                            onPressed: () async {
                              final picked = await showDatePicker(
                                context: ctx,
                                initialDate: loggedDate,
                                firstDate: DateTime.now().subtract(const Duration(days: 60)),
                                lastDate: DateTime.now(),
                                locale: const Locale('pt', 'BR'),
                              );
                              if (picked != null) setD(() => loggedDate = picked);
                            },
                            icon: const Icon(Icons.calendar_today, size: 16),
                            label: Text(fmt.format(loggedDate)),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: notesCtrl,
                      onChanged: (_) => setD(() {}),
                      decoration: InputDecoration(
                        labelText: cause == 'Outro' ? 'Descreva o motivo *' : 'Observação (opcional)',
                        border: const OutlineInputBorder(),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              OutlinedButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
              FilledButton.icon(
                onPressed: (qty > 0 && hasName && !needsNote)
                    ? () async {
                        await ref.read(industrialBreadServiceProvider).logIndustrialPerda(
                              fromBatch: fromBatch,
                              catalogItem: selectedItem,
                              name: fromBatch == null && selectedItem == null ? customNameCtrl.text : null,
                              quantity: qty,
                              cause: cause,
                              loggedDateIso: formatIsoDate(loggedDate),
                              notes: notesCtrl.text,
                            );
                        if (ctx.mounted) Navigator.pop(ctx);
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Perda Ind. registrada: -$qty un. ($cause).'),
                              backgroundColor: AppColors.warning,
                            ),
                          );
                        }
                      }
                    : null,
                icon: const Icon(Icons.delete_outline, size: 18),
                label: const Text('Confirmar Perda Ind.'),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<IndustrialCatalogItem?> _showCatalogDialog({
    IndustrialCatalogItem? existing,
    required List<String> knownBrands,
  }) async {
    final brandCtrl = TextEditingController(text: existing?.brand ?? '');
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final barcodeCtrl = TextEditingController(text: existing?.barcode ?? '');
    IndustrialCatalogItem? saved;

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          title: Text(existing == null ? 'Novo Produto — Catálogo Industrial' : 'Editar Produto Industrial'),
          content: SizedBox(
            width: 460,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: brandCtrl,
                    textCapitalization: TextCapitalization.characters,
                    onChanged: (_) => setD(() {}),
                    decoration: const InputDecoration(
                      labelText: 'Marca * (ex: PADERRI, WICKBOLD, PULLMAN)',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  if (knownBrands.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: knownBrands
                          .take(10)
                          .map(
                            (b) => ActionChip(
                              visualDensity: VisualDensity.compact,
                              label: Text(b, style: const TextStyle(fontSize: 11.5)),
                              onPressed: () {
                                brandCtrl.text = b;
                                setD(() {});
                              },
                            ),
                          )
                          .toList(),
                    ),
                  ],
                  const SizedBox(height: 12),
                  TextField(
                    controller: nameCtrl,
                    onChanged: (_) => setD(() {}),
                    decoration: const InputDecoration(
                      labelText: 'Nome do Produto *',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: barcodeCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Código de Barras (EAN-13)',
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
              onPressed: (brandCtrl.text.trim().isNotEmpty && nameCtrl.text.trim().isNotEmpty)
                  ? () async {
                      saved = await ref.read(industrialBreadServiceProvider).saveCatalogItem(
                            existingId: existing?.id,
                            name: nameCtrl.text,
                            brand: brandCtrl.text,
                            barcode: barcodeCtrl.text,
                          );
                      if (ctx.mounted) Navigator.pop(ctx);
                    }
                  : null,
              icon: const Icon(Icons.save_outlined, size: 18),
              label: const Text('Salvar no Catálogo'),
            ),
          ],
        ),
      ),
    );
    return saved;
  }

  /// Card unificado de lote com barra visual de 4 etapas + botão contextual "Próxima Etapa"
  Widget _buildBatchCard(
    IndustrialBatchMetrics m, {
    required List<IndustrialCatalogItem> catalog,
    required List<String> brands,
    bool showCheckInProminent = false,
  }) {
    final b = m.batch;
    final brFmt = DateFormat('dd/MM/yyyy');
    final isClosed = isIndustrialBatchClosed(b.status);
    final (wFg, wBg) = _warningStageColors(m.warningStage);
    final nextStep = nextIndustrialPipelineStatus(b.status);
    final stepIdx = industrialPipelineStepIndex(b.status);

    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 6,
                    runSpacing: 5,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      if (!isClosed && m.warningStage.isVisibleInNearExpiry)
                        AppStatusBadge(
                          label: m.warningStage.shortLabel,
                          color: wFg,
                          backgroundColor: wBg,
                        )
                      else if (isClosed)
                        AppStatusBadge(
                          label: b.status == kIndustrialStatusVendido
                              ? (b.autoClosed ? 'VENDIDO (AUTO 48h)' : 'VENDIDO (0 PERDA)')
                              : 'RETIRADO / PERDA',
                          color: b.status == kIndustrialStatusVendido ? AppColors.success : AppColors.danger,
                          backgroundColor:
                              b.status == kIndustrialStatusVendido ? AppColors.successSoft : AppColors.dangerSoft,
                        ),
                      AppStatusBadge(
                        label: 'DV ${brFmt.format(parseIsoDate(b.expiryDate))}',
                        color: m.daysUntilExpiry < 0 ? AppColors.danger : AppColors.textPrimary,
                        backgroundColor: m.daysUntilExpiry < 0 ? AppColors.dangerSoft : AppColors.surfaceSubtle,
                      ),
                      AppStatusBadge(
                        label: m.isRecebimento ? 'Caminhão CD' : 'Pré-App',
                        color: m.isRecebimento ? AppColors.info : AppColors.textMuted,
                        backgroundColor: m.isRecebimento ? AppColors.infoSoft : AppColors.surfaceSubtle,
                        fontSize: 10.5,
                      ),
                      if (b.brand.isNotEmpty)
                        AppStatusBadge(
                          label: b.brand,
                          color: AppColors.textSecondary,
                          backgroundColor: AppColors.surfaceSubtle,
                          fontSize: 10.5,
                        ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      if (b.barcode.isNotEmpty) ...[
                        AppCodeChip(code: b.barcode, fontSize: 11),
                        const SizedBox(width: 8),
                      ],
                      Expanded(
                        child: Text(b.name, style: AppTextStyles.itemPrimary, overflow: TextOverflow.ellipsis),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),

                  // Barra de progresso visual de 4 etapas (substitui pilhas de selos)
                  if (!isClosed) ...[
                    AppPipelineProgress(
                      currentStep: stepIdx,
                      activeColor: _pipelineColor(b.status),
                    ),
                    const SizedBox(height: 6),
                  ],

                  // Métricas reais do lote (Recebido, Vendido até hoje, Restante, Resgate, % Perda)
                  if (m.isRecebimento)
                    Text(
                      'Recebido: ${m.receivedQty} un.'
                      '${b.receivedDate != null ? " (${brFmt.format(parseIsoDate(b.receivedDate!))})" : ""}'
                      '  •  Vendido até hoje: ${m.impliedSoldToDate} un.'
                      '  •  Prateleira: ${m.currentShelfQty} un.'
                      '${m.lossQty > 0 ? "  •  Perda: ${m.lossQty} (${m.lossPercent!.toStringAsFixed(1).replaceAll('.', ',')}%)" : ""}'
                      '${m.graceHoursLeft != null ? "  •  Fecha auto em ${m.graceHoursLeft}h" : ""}',
                      style: AppTextStyles.bodySecondary,
                    )
                  else
                    Text(
                      'Prateleira (Pré-App): ${m.currentShelfQty} un. (fora do % Perda de caminhões)'
                      '${m.lossQty > 0 ? "  •  Perda Ind.: ${m.lossQty} un." : ""}'
                      '${m.graceHoursLeft != null ? "  •  Fecha auto em ${m.graceHoursLeft}h" : ""}',
                      style: AppTextStyles.bodySecondary,
                    ),
                ],
              ),
            ),
            const SizedBox(width: 12),

            // Ações limpas com AppTonalButton (1 botão contextual "Próxima Etapa" + Contar + Encerrar)
            if (!isClosed)
              Wrap(
                spacing: 6,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  AppTonalButton(
                    label: showCheckInProminent ? 'Contar Prateleira' : 'Contar',
                    icon: Icons.inventory_outlined,
                    color: AppColors.metricFornada,
                    backgroundColor: AppColors.metricFornadaSoft,
                    compact: !showCheckInProminent,
                    onPressed: () => _showShelfCheckInDialog(m),
                  ),
                  if (nextStep != null && m.daysUntilExpiry >= 0)
                    AppTonalButton(
                      label: nextIndustrialActionLabel(b.status),
                      icon: Icons.arrow_forward,
                      color: _pipelineColor(nextStep),
                      backgroundColor: _pipelineColor(nextStep).withValues(alpha: 0.12),
                      compact: true,
                      onPressed: () => _advanceStepWithUndo(b),
                    ),
                  if (b.status == kIndustrialStatusEtiquetado || m.daysUntilExpiry < 0)
                    AppTonalButton(
                      label: 'Vendido (0 perda)',
                      icon: Icons.check,
                      color: AppColors.success,
                      backgroundColor: AppColors.successSoft,
                      compact: true,
                      onPressed: () => _markBatchSoldZeroLoss(b),
                    ),
                  AppTonalButton(
                    label: 'Perda',
                    icon: Icons.delete_outline,
                    color: AppColors.danger,
                    backgroundColor: AppColors.dangerSoft,
                    compact: true,
                    onPressed: () => _showFinalizeBatchDialog(
                      b,
                      initialMode: b.quantity > 1 ? 2 : 1,
                    ),
                  ),
                ],
              )
            else
              AppTonalButton(
                label: 'Reabrir',
                icon: Icons.replay,
                color: AppColors.info,
                backgroundColor: AppColors.infoSoft,
                compact: true,
                onPressed: () async {
                  await ref.read(industrialBreadServiceProvider).reopenClosedBatch(b);
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('${b.name} reaberto para acompanhamento.'),
                        backgroundColor: AppColors.info,
                      ),
                    );
                  }
                },
              ),

            const SizedBox(width: 4),
            IconButton(
              tooltip: 'Editar lote',
              onPressed: () => _showPreAppOrEditBatchDialog(
                existingBatch: b,
                catalog: catalog,
                brands: brands,
              ),
              icon: const Icon(Icons.edit_outlined, size: 19, color: AppColors.info),
            ),
            IconButton(
              tooltip: 'Excluir lote',
              onPressed: () async {
                final ok = await confirmDeleteDialog(
                  context,
                  title: 'Remover Lote?',
                  message: 'Remover ${b.name} (DV ${brFmt.format(parseIsoDate(b.expiryDate))})?',
                );
                if (ok) {
                  await ref.read(industrialBreadServiceProvider).deleteBread(b.id);
                }
              },
              icon: const Icon(Icons.delete_outline, size: 19, color: AppColors.danger),
            ),
          ],
        ),
      ),
    );
  }

  /// ABA 2: Receber Mercadoria (Modo Caminhão) + Histórico de Entregas
  Widget _buildTruckReceivingTab(List<IndustrialCatalogItem> catalog, List<String> brands) {
    final deliveries = ref.watch(truckDeliveryHistoryProvider);
    final brFmt = DateFormat('dd/MM/yyyy');
    final today = DateTime.now();
    final todayIso = formatIsoDate(today);
    final yesterdayIso = formatIsoDate(today.subtract(const Duration(days: 1)));
    final recIso = formatIsoDate(_truckReceiptDate);

    if (_truckSelectedBrand.isEmpty && brands.isNotEmpty) {
      _truckSelectedBrand = brands.first;
    }
    final brandItems = catalog
        .where((c) => _truckSelectedBrand.isEmpty || c.brand.toUpperCase() == _truckSelectedBrand)
        .toList();
    if (_truckSelectedItem != null && !brandItems.any((c) => c.id == _truckSelectedItem!.id)) {
      _truckSelectedItem = brandItems.isNotEmpty ? brandItems.first : null;
    } else if (_truckSelectedItem == null && brandItems.isNotEmpty) {
      _truckSelectedItem = brandItems.first;
    }

    void stageCurrentItem() {
      final item = _truckSelectedItem;
      final qty = int.tryParse(_truckQtyCtrl.text.trim()) ?? 0;
      if (item == null || qty <= 0) return;
      setState(() {
        _stagedTruckItems.add(
          TruckDeliveryItemInput(
            catalogItem: item,
            barcode: item.barcode,
            name: item.name,
            brand: item.brand,
            quantity: qty,
            expiryDateIso: formatIsoDate(_truckItemDv),
          ),
        );
        _truckQtyCtrl.text = '10';
      });
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Esquerda: Formulário Modo Caminhão + Itens na Entrega Atual
        Expanded(
          flex: 5,
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const AppSectionHeader(
                    title: 'Receber Mercadoria (Caminhão CD)',
                    subtitle: 'A quantidade recebida é a base permanente de Venda e % Perda. O 1º recebimento define o Dia Zero do produto.',
                  ),
                  const SizedBox(height: 12),

                  // Data de Recebimento (Hoje / Ontem / Escolher Data)
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      const Text('Data do Caminhão:', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5)),
                      ChoiceChip(
                        visualDensity: VisualDensity.compact,
                        label: const Text('Hoje'),
                        selected: recIso == todayIso,
                        onSelected: (_) => setState(() => _truckReceiptDate = DateTime.now()),
                      ),
                      ChoiceChip(
                        visualDensity: VisualDensity.compact,
                        label: const Text('Ontem'),
                        selected: recIso == yesterdayIso,
                        onSelected: (_) => setState(
                          () => _truckReceiptDate = DateTime.now().subtract(const Duration(days: 1)),
                        ),
                      ),
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(visualDensity: VisualDensity.compact),
                        onPressed: () async {
                          final picked = await showDatePicker(
                            context: context,
                            initialDate: _truckReceiptDate,
                            firstDate: DateTime.now().subtract(const Duration(days: 30)),
                            lastDate: DateTime.now(),
                            locale: const Locale('pt', 'BR'),
                          );
                          if (picked != null && mounted) setState(() => _truckReceiptDate = picked);
                        },
                        icon: const Icon(Icons.calendar_today, size: 15),
                        label: Text(brFmt.format(_truckReceiptDate)),
                      ),
                    ],
                  ),
                  const Divider(height: 20),

                  if (catalog.isEmpty)
                    AppEmptyState(
                      icon: Icons.category_outlined,
                      title: 'Cadastre produtos no Catálogo primeiro',
                      actionLabel: '+ Novo Produto',
                      onAction: () => _showCatalogDialog(knownBrands: brands),
                    )
                  else ...[
                    Row(
                      children: [
                        Expanded(
                          flex: 2,
                          child: InputDecorator(
                            decoration: const InputDecoration(
                              labelText: 'Marca',
                              border: OutlineInputBorder(),
                              isDense: true,
                              contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            ),
                            child: DropdownButtonHideUnderline(
                              child: DropdownButton<String>(
                                value: brands.contains(_truckSelectedBrand) ? _truckSelectedBrand : brands.first,
                                isExpanded: true,
                                items: brands.map((b) => DropdownMenuItem(value: b, child: Text(b))).toList(),
                                onChanged: (v) {
                                  if (v == null) return;
                                  setState(() {
                                    _truckSelectedBrand = v;
                                    final matches = catalog.where((c) => c.brand.toUpperCase() == v).toList();
                                    _truckSelectedItem = matches.isNotEmpty ? matches.first : null;
                                  });
                                },
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          flex: 3,
                          child: InputDecorator(
                            decoration: const InputDecoration(
                              labelText: 'Produto *',
                              border: OutlineInputBorder(),
                              isDense: true,
                              contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            ),
                            child: DropdownButtonHideUnderline(
                              child: DropdownButton<String>(
                                value: _truckSelectedItem?.id,
                                isExpanded: true,
                                items: brandItems
                                    .map((c) => DropdownMenuItem(
                                        value: c.id, child: Text(c.name, overflow: TextOverflow.ellipsis)))
                                    .toList(),
                                onChanged: (id) {
                                  if (id == null) return;
                                  setState(() => _truckSelectedItem = brandItems.firstWhere((c) => c.id == id));
                                },
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        SizedBox(
                          width: 130,
                          child: TextField(
                            controller: _truckQtyCtrl,
                            keyboardType: TextInputType.number,
                            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                            onSubmitted: (_) => stageCurrentItem(),
                            decoration: const InputDecoration(
                              labelText: 'Qtd Recebida *',
                              border: OutlineInputBorder(),
                              isDense: true,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)),
                            onPressed: () async {
                              final picked = await showDatePicker(
                                context: context,
                                initialDate: _truckItemDv,
                                firstDate: DateTime.now(),
                                lastDate: DateTime.now().add(const Duration(days: 365)),
                                locale: const Locale('pt', 'BR'),
                              );
                              if (picked != null && mounted) setState(() => _truckItemDv = picked);
                            },
                            icon: const Icon(Icons.calendar_today, size: 16),
                            label: Text('DV: ${brFmt.format(_truckItemDv)}'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        AppTonalButton(
                          label: '+ Adicionar',
                          icon: Icons.add,
                          color: AppColors.diaRed,
                          backgroundColor: AppColors.diaRedSoft,
                          onPressed: stageCurrentItem,
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    // Lista de itens preparados para este caminhão
                    Text(
                      'ITENS NESTA ENTREGA (${_stagedTruckItems.length})',
                      style: AppTextStyles.microHeader,
                    ),
                    const SizedBox(height: 6),
                    Expanded(
                      child: _stagedTruckItems.isEmpty
                          ? const Center(
                              child: Text(
                                'Adicione os produtos recebidos no caminhão acima e confirme tudo de uma vez.',
                                style: AppTextStyles.bodySecondary,
                                textAlign: TextAlign.center,
                              ),
                            )
                          : ListView.separated(
                              itemCount: _stagedTruckItems.length,
                              separatorBuilder: (_, _) => const Divider(height: 1),
                              itemBuilder: (_, idx) {
                                final it = _stagedTruckItems[idx];
                                return ListTile(
                                  dense: true,
                                  contentPadding: EdgeInsets.zero,
                                  title: Text('${it.name} (${it.brand})', style: AppTextStyles.itemPrimary),
                                  subtitle: Text(
                                    'Recebido: ${it.quantity} un. • DV ${brFmt.format(parseIsoDate(it.expiryDateIso))}',
                                    style: AppTextStyles.bodySecondary,
                                  ),
                                  trailing: IconButton(
                                    icon: const Icon(Icons.close, size: 18, color: AppColors.danger),
                                    onPressed: () => setState(() => _stagedTruckItems.removeAt(idx)),
                                  ),
                                );
                              },
                            ),
                    ),
                    const Divider(height: 14),
                    SizedBox(
                      width: double.infinity,
                      height: 44,
                      child: FilledButton.icon(
                        onPressed: _stagedTruckItems.isEmpty
                            ? null
                            : () async {
                                final count = await ref.read(industrialBreadServiceProvider).receiveTruckDelivery(
                                      receivedDateIso: formatIsoDate(_truckReceiptDate),
                                      items: [..._stagedTruckItems],
                                    );
                                if (mounted) {
                                  setState(() => _stagedTruckItems.clear());
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        'Entrega de ${brFmt.format(_truckReceiptDate)} registrada ($count lote[s]).',
                                      ),
                                      backgroundColor: AppColors.success,
                                    ),
                                  );
                                }
                              },
                        icon: const Icon(Icons.local_shipping_outlined, size: 18),
                        label: Text(
                          'Confirmar Recebimento (${_stagedTruckItems.length} lote[s] • ${brFmt.format(_truckReceiptDate)})',
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: 14),

        // Direita: Histórico de Entregas (Caminhões) com Venda Normal, Resgate e % Perda Real
        Expanded(
          flex: 4,
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const AppSectionHeader(
                    title: 'Histórico de Entregas (Caminhões)',
                    subtitle: 'Desempenho real por entrega recebida do CD.',
                  ),
                  const Divider(height: 16),
                  Expanded(
                    child: deliveries.isEmpty
                        ? const AppEmptyState(
                            icon: Icons.local_shipping_outlined,
                            title: 'Nenhum caminhão registrado ainda',
                            subtitle: 'Registre a primeira entrega ao lado para acompanhar vendas e % Perda reais.',
                          )
                        : ListView.separated(
                            itemCount: deliveries.length,
                            separatorBuilder: (_, _) => const SizedBox(height: 10),
                            itemBuilder: (_, idx) {
                              final g = deliveries[idx];
                              final lossPctTxt = '${g.lossPercent.toStringAsFixed(1).replaceAll('.', ',')}%';
                              final lossColor = g.lossPercent == 0
                                  ? AppColors.metricVenda
                                  : g.lossPercent <= 10
                                      ? AppColors.warning
                                      : AppColors.metricPerda;
                              return Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: AppColors.surfaceSubtle,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(color: AppColors.border),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        const Icon(Icons.local_shipping_outlined, size: 16, color: AppColors.info),
                                        const SizedBox(width: 6),
                                        Text(
                                          'Entrega ${brFmt.format(parseIsoDate(g.receivedDateIso))}',
                                          style: AppTextStyles.itemPrimary,
                                        ),
                                        const Spacer(),
                                        AppStatusBadge(
                                          label: 'Perda $lossPctTxt',
                                          color: lossColor,
                                          backgroundColor: lossColor.withValues(alpha: 0.12),
                                          fontSize: 10.5,
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      'Recebido: ${g.totalReceivedUnits} un. • Vendido: ${g.totalSoldUnits} un. • Perda: ${g.totalLossUnits} un.',
                                      style: AppTextStyles.bodySecondary,
                                    ),
                                    const Divider(height: 12),
                                    ...g.batches.map((bm) {
                                      final b = bm.batch;
                                      final discTxt = bm.discountEntryQty != null
                                          ? ' • Cheio: ${bm.fullPriceSoldQty} | Desc.: ${bm.discountRescuedQty ?? 0}/${bm.discountEntryQty}'
                                          : '';
                                      return Padding(
                                        padding: const EdgeInsets.only(bottom: 4),
                                        child: Row(
                                          children: [
                                            Expanded(
                                              child: Text(
                                                '${b.name} (DV ${brFmt.format(parseIsoDate(b.expiryDate))})$discTxt',
                                                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ),
                                            Text(
                                              '${bm.impliedSoldToDate}/${bm.receivedQty} vend.',
                                              style: AppTextStyles.metricNumber(
                                                fontSize: 11.5,
                                                color: AppColors.metricVenda,
                                              ),
                                            ),
                                          ],
                                        ),
                                      );
                                    }),
                                  ],
                                ),
                              );
                            },
                          ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final breadsAsync = ref.watch(industrialBreadsStreamProvider);
    final catalogAsync = ref.watch(industrialCatalogStreamProvider);
    final perdaIndAsync = ref.watch(industrialPerdaStreamProvider);
    final metricsMap = ref.watch(industrialBatchMetricsMapProvider);
    final nearExpiryList = ref.watch(nearExpiryIndustrialBatchesProvider);
    final productDayZero = ref.watch(industrialProductDayZeroProvider);
    final brands = ref.watch(industrialBrandsProvider);
    final brFmt = DateFormat('dd/MM/yyyy');

    final catalog = catalogAsync.valueOrNull ?? [];
    final allBreads = breadsAsync.valueOrNull ?? [];
    final openBreadsCount = allBreads.where((b) => !isIndustrialBatchClosed(b.status)).length;
    final recCount = allBreads
        .where((b) => !isIndustrialBatchClosed(b.status) && b.batchOrigin == kIndustrialOriginRecebimento)
        .length;
    final preAppCount = allBreads
        .where((b) => !isIndustrialBatchClosed(b.status) && b.batchOrigin != kIndustrialOriginRecebimento)
        .length;
    final soldCount = allBreads.where((b) => b.status == kIndustrialStatusVendido).length;

    final perdaDateIso = formatIsoDate(_perdaDate);
    final todayIso = formatIsoDate(DateTime.now());
    final allPerdaList = perdaIndAsync.valueOrNull ?? [];
    final dayPerdaList = allPerdaList.where((e) => e.loggedDate == perdaDateIso).toList();
    final dayLossUnits = dayPerdaList.fold<int>(0, (s, e) => s + e.quantity);

    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.keyF, control: true): () {
          _searchFocus.requestFocus();
        },
      },
      child: Focus(
        autofocus: false,
        child: Column(
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                child: Row(
                  children: [
                    const Icon(Icons.bakery_dining_outlined, size: 20, color: AppColors.diaRed),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Text(
                        'Pães Industriais — Recebimento Caminhão CD • Avisos 10/7/5/3/1d • Fluxo App Interno → Carrinho → Etiqueta',
                        style: AppTextStyles.itemPrimary,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    OutlinedButton.icon(
                      onPressed: _exportingPdf ? null : _showNearExpiryReportDialog,
                      icon: _exportingPdf
                          ? const SizedBox(
                              width: 15, height: 15, child: CircularProgressIndicator(strokeWidth: 2))
                          : const Icon(Icons.picture_as_pdf_outlined, size: 17, color: AppColors.diaRed),
                      label: const Text('PDF Validades'),
                    ),
                    const SizedBox(width: 8),
                    OutlinedButton.icon(
                      onPressed: () => _showPreAppOrEditBatchDialog(catalog: catalog, brands: brands),
                      icon: const Icon(Icons.shelves, size: 17),
                      label: const Text('Estoque Pré-App'),
                    ),
                    const SizedBox(width: 8),
                    FilledButton.icon(
                      onPressed: () => _tabController.animateTo(1),
                      icon: const Icon(Icons.local_shipping_outlined, size: 18),
                      label: const Text('Receber Caminhão'),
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
                isScrollable: true,
                tabAlignment: TabAlignment.start,
                labelColor: AppColors.diaRed,
                unselectedLabelColor: AppColors.textSecondary,
                indicatorColor: AppColors.diaRed,
                tabs: [
                  Tab(text: 'Perto de Vencimento (${nearExpiryList.length})'),
                  const Tab(text: 'Receber Mercadoria (Caminhão)'),
                  Tab(text: 'Prateleira & Lotes ($openBreadsCount)'),
                  Tab(text: 'Perda Ind. (${dayPerdaList.length})'),
                  Tab(text: 'Catálogo (${catalog.length})'),
                ],
              ),
            ),
            const SizedBox(height: 12),

            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  // ABA 1: PERTO DE VENCIMENTO (10 / 7 / 5 / 3 / 1d + Vencido 48h)
                  nearExpiryList.isEmpty
                      ? const AppEmptyState(
                          icon: Icons.verified_outlined,
                          title: 'Nenhum lote em Perto de Vencimento (≤ 10d)',
                          subtitle:
                              'Avisos aparecem automaticamente em 10d (leve), 7d, 5d, 3d, 1d e vencidos (janela 48h).',
                        )
                      : ListView.separated(
                          itemCount: nearExpiryList.length,
                          separatorBuilder: (_, _) => const SizedBox(height: 8),
                          itemBuilder: (_, i) => _buildBatchCard(
                            nearExpiryList[i],
                            catalog: catalog,
                            brands: brands,
                            showCheckInProminent: true,
                          ),
                        ),

                  // ABA 2: RECEBER MERCADORIA (MODO CAMINHÃO) + HISTÓRICO DE ENTREGAS
                  _buildTruckReceivingTab(catalog, brands),

                  // ABA 3: PRATELEIRA & LOTES
                  breadsAsync.when(
                    loading: () => const Center(child: CircularProgressIndicator()),
                    error: (e, _) => Center(child: Text('Erro: $e')),
                    data: (all) {
                      final q = _searchCtrl.text.trim().toLowerCase();
                      final filtered = all.where((b) {
                        if (_statusFilter == 'ativos' && isIndustrialBatchClosed(b.status)) return false;
                        if (_statusFilter == 'caminhao' &&
                            (isIndustrialBatchClosed(b.status) ||
                                b.batchOrigin != kIndustrialOriginRecebimento)) {
                          return false;
                        }
                        if (_statusFilter == 'pre_app' &&
                            (isIndustrialBatchClosed(b.status) ||
                                b.batchOrigin == kIndustrialOriginRecebimento)) {
                          return false;
                        }
                        if (_statusFilter == 'vendidos' && b.status != kIndustrialStatusVendido) return false;
                        if (_statusFilter == 'retirados' && b.status != kIndustrialStatusRetirado) return false;
                        if (_brandFilter != 'Todas' && b.brand.toUpperCase() != _brandFilter) return false;
                        if (q.isNotEmpty && !'${b.barcode} ${b.name} ${b.brand}'.toLowerCase().contains(q)) {
                          return false;
                        }
                        return true;
                      }).toList();

                      if (_sortBy == 'brand') {
                        filtered.sort((a, b) {
                          final brandCmp = a.brand.compareTo(b.brand);
                          if (brandCmp != 0) return brandCmp;
                          return a.expiryDate.compareTo(b.expiryDate);
                        });
                      } else {
                        filtered.sort((a, b) => a.expiryDate.compareTo(b.expiryDate));
                      }

                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: AppSearchBar(
                                  controller: _searchCtrl,
                                  focusNode: _searchFocus,
                                  hintText: 'Buscar por EAN-13, nome ou marca (Ctrl+F)...',
                                  onChanged: (_) => setState(() {}),
                                ),
                              ),
                              const SizedBox(width: 12),
                              SegmentedButton<String>(
                                segments: const [
                                  ButtonSegment(value: 'dv', label: Text('Por DV')),
                                  ButtonSegment(value: 'brand', label: Text('Por Marca')),
                                ],
                                selected: {_sortBy},
                                onSelectionChanged: (sel) => setState(() => _sortBy = sel.first),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              ChoiceChip(
                                label: Text('Todos Ativos ($openBreadsCount)'),
                                selected: _statusFilter == 'ativos',
                                onSelected: (_) => setState(() => _statusFilter = 'ativos'),
                              ),
                              ChoiceChip(
                                label: Text('Caminhão CD ($recCount)'),
                                selected: _statusFilter == 'caminhao',
                                onSelected: (_) => setState(() => _statusFilter = 'caminhao'),
                              ),
                              ChoiceChip(
                                label: Text('Pré-App Vitrine ($preAppCount)'),
                                selected: _statusFilter == 'pre_app',
                                onSelected: (_) => setState(() => _statusFilter = 'pre_app'),
                              ),
                              ChoiceChip(
                                label: Text('Vendidos ($soldCount)'),
                                selected: _statusFilter == 'vendidos',
                                onSelected: (_) => setState(() => _statusFilter = 'vendidos'),
                              ),
                              ChoiceChip(
                                label: const Text('Retirados / Perda'),
                                selected: _statusFilter == 'retirados',
                                onSelected: (_) => setState(() => _statusFilter = 'retirados'),
                              ),
                            ],
                          ),
                          if (brands.isNotEmpty) ...[
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: ['Todas', ...brands].map((b) {
                                return FilterChip(
                                  visualDensity: VisualDensity.compact,
                                  label: Text(b, style: const TextStyle(fontSize: 12)),
                                  selected: _brandFilter == b,
                                  onSelected: (_) => setState(() => _brandFilter = b),
                                );
                              }).toList(),
                            ),
                          ],
                          const SizedBox(height: 10),
                          Expanded(
                            child: filtered.isEmpty
                                ? const AppEmptyState(
                                    icon: Icons.bakery_dining_outlined,
                                    title: 'Nenhum lote neste filtro',
                                    subtitle:
                                        'Use "Receber Caminhão" para novas entregas ou "Estoque Pré-App" para itens já na vitrine.',
                                  )
                                : ListView.separated(
                                    itemCount: filtered.length,
                                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                                    itemBuilder: (_, i) {
                                      final b = filtered[i];
                                      final m = metricsMap[b.id] ??
                                          computeBatchMetrics(b, linkedLossQty: 0);
                                      return _buildBatchCard(m, catalog: catalog, brands: brands);
                                    },
                                  ),
                          ),
                        ],
                      );
                    },
                  ),

                  // ABA 4: PERDA IND. (filtrada estritamente pela data)
                  Column(
                    children: [
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                          child: Row(
                            children: [
                              IconButton(
                                tooltip: 'Dia anterior',
                                onPressed: () => _shiftPerdaDate(-1),
                                icon: const Icon(Icons.chevron_left),
                              ),
                              const Icon(Icons.delete_outline, size: 19, color: AppColors.danger),
                              const SizedBox(width: 8),
                              Text(
                                'Perda Ind. de: ${DateFormat('dd/MM/yyyy (EEEE)', 'pt_BR').format(_perdaDate)}',
                                style: AppTextStyles.itemPrimary,
                              ),
                              IconButton(
                                tooltip: 'Próximo dia',
                                onPressed: perdaDateIso == todayIso ? null : () => _shiftPerdaDate(1),
                                icon: const Icon(Icons.chevron_right),
                              ),
                              const SizedBox(width: 6),
                              OutlinedButton(onPressed: _pickPerdaDate, child: const Text('Alterar Data')),
                              if (perdaDateIso != todayIso) ...[
                                const SizedBox(width: 6),
                                TextButton(
                                  onPressed: () => setState(() => _perdaDate = DateTime.now()),
                                  child: const Text('Hoje'),
                                ),
                              ],
                              const Spacer(),
                              AppStatusBadge(
                                label: '-$dayLossUnits un. (${dayPerdaList.length} reg.)',
                                color: dayLossUnits > 0 ? AppColors.metricPerda : AppColors.metricVenda,
                                backgroundColor:
                                    dayLossUnits > 0 ? AppColors.metricPerdaSoft : AppColors.metricVendaSoft,
                              ),
                              const SizedBox(width: 10),
                              AppTonalButton(
                                label: 'Lançar Perda Ind.',
                                icon: Icons.add,
                                color: AppColors.metricPerda,
                                backgroundColor: AppColors.metricPerdaSoft,
                                onPressed: () => _showLogIndustrialPerdaDialog(
                                  catalog: catalog,
                                  brands: brands,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Expanded(
                        child: dayPerdaList.isEmpty
                            ? AppEmptyState(
                                icon: Icons.check_circle_outline,
                                title: 'Nenhuma perda industrial em ${brFmt.format(_perdaDate)}',
                                subtitle: 'Altere a data acima (< >) para consultar outros dias.',
                              )
                            : ListView.separated(
                                itemCount: dayPerdaList.length,
                                separatorBuilder: (_, _) => const SizedBox(height: 8),
                                itemBuilder: (_, i) {
                                  final p = dayPerdaList[i];
                                  final dvStr = p.expiryDate != null
                                      ? ' • DV ${brFmt.format(parseIsoDate(p.expiryDate!))}'
                                      : '';
                                  final brandTitle = p.brand.isNotEmpty ? ' (${p.brand})' : '';
                                  final notesSuffix = p.notes != null ? ' • ${p.notes}' : '';

                                  return Card(
                                    child: ListTile(
                                      title: Text('${p.name}$brandTitle', style: AppTextStyles.itemPrimary),
                                      subtitle: Text('${p.cause}$dvStr$notesSuffix',
                                          style: AppTextStyles.bodySecondary),
                                      trailing: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Text(
                                            '-${p.quantity} un.',
                                            style: AppTextStyles.metricNumber(
                                              fontSize: 14,
                                              color: AppColors.metricPerda,
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          IconButton(
                                            tooltip: 'Remover Perda Ind.',
                                            onPressed: () async {
                                              final ok = await confirmDeleteDialog(
                                                context,
                                                title: 'Remover Perda Ind.?',
                                                message: 'Remover -${p.quantity} un. de ${p.name}?',
                                              );
                                              if (ok) {
                                                await ref
                                                    .read(industrialBreadServiceProvider)
                                                    .deleteIndustrialPerda(p.id);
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

                  // ABA 5: CATÁLOGO PERMANENTE POR MARCA (com Dia Zero CD individual por produto)
                  catalogAsync.when(
                    loading: () => const Center(child: CircularProgressIndicator()),
                    error: (e, _) => Center(child: Text('Erro: $e')),
                    data: (items) {
                      if (items.isEmpty) {
                        return AppEmptyState(
                          icon: Icons.category_outlined,
                          title: 'Catálogo industrial vazio',
                          subtitle: 'Cadastre produtos por marca para lançar entregas de caminhão em 1 clique.',
                          actionLabel: '+ Novo Produto',
                          onAction: () => _showCatalogDialog(knownBrands: brands),
                        );
                      }

                      final grouped = <String, List<IndustrialCatalogItem>>{};
                      for (final c in items) {
                        final k = c.brand.trim().isEmpty ? 'SEM MARCA' : c.brand.trim().toUpperCase();
                        grouped.putIfAbsent(k, () => []).add(c);
                      }
                      final sortedBrands = grouped.keys.toList()..sort();

                      return Column(
                        children: [
                          Align(
                            alignment: Alignment.centerRight,
                            child: Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: FilledButton.icon(
                                onPressed: () => _showCatalogDialog(knownBrands: brands),
                                icon: const Icon(Icons.add, size: 17),
                                label: const Text('Novo Produto no Catálogo'),
                              ),
                            ),
                          ),
                          Expanded(
                            child: ListView.separated(
                              itemCount: sortedBrands.length,
                              separatorBuilder: (_, _) => const SizedBox(height: 12),
                              itemBuilder: (_, idx) {
                                final brand = sortedBrands[idx];
                                final prods = grouped[brand]!;
                                return Card(
                                  child: Padding(
                                    padding: const EdgeInsets.all(14),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        AppStatusBadge(
                                          label: '$brand (${prods.length})',
                                          color: AppColors.diaRed,
                                          backgroundColor: AppColors.diaRedSoft,
                                        ),
                                        const Divider(height: 16),
                                        ...prods.map((c) {
                                          final dzIso = productDayZero[c.id];
                                          return ListTile(
                                            dense: true,
                                            contentPadding: EdgeInsets.zero,
                                            title: Text(c.name, style: AppTextStyles.itemPrimary),
                                            subtitle: Wrap(
                                              spacing: 8,
                                              crossAxisAlignment: WrapCrossAlignment.center,
                                              children: [
                                                Text(
                                                  c.barcode.isNotEmpty ? 'EAN: ${c.barcode}' : 'Sem EAN cadastrado',
                                                  style: AppTextStyles.bodySecondary,
                                                ),
                                                if (dzIso != null)
                                                  AppStatusBadge(
                                                    label: 'Dia Zero CD: ${brFmt.format(parseIsoDate(dzIso))}',
                                                    color: AppColors.info,
                                                    backgroundColor: AppColors.infoSoft,
                                                    fontSize: 10,
                                                  ),
                                              ],
                                            ),
                                            trailing: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                AppTonalButton(
                                                  label: 'Receber',
                                                  icon: Icons.local_shipping_outlined,
                                                  color: AppColors.diaRed,
                                                  backgroundColor: AppColors.diaRedSoft,
                                                  compact: true,
                                                  onPressed: () {
                                                    setState(() {
                                                      _truckSelectedBrand = c.brand.toUpperCase();
                                                      _truckSelectedItem = c;
                                                    });
                                                    _tabController.animateTo(1);
                                                  },
                                                ),
                                                const SizedBox(width: 6),
                                                IconButton(
                                                  tooltip: 'Editar produto',
                                                  onPressed: () =>
                                                      _showCatalogDialog(existing: c, knownBrands: brands),
                                                  icon: const Icon(Icons.edit_outlined, color: AppColors.info),
                                                ),
                                                IconButton(
                                                  tooltip: 'Arquivar do catálogo',
                                                  onPressed: () async {
                                                    final ok = await confirmDeleteDialog(
                                                      context,
                                                      title: 'Arquivar Produto?',
                                                      message:
                                                          'Arquivar "${c.name}" ($brand) do catálogo? Lotes já lançados serão preservados.',
                                                    );
                                                    if (ok) {
                                                      await ref
                                                          .read(industrialBreadServiceProvider)
                                                          .deleteCatalogItem(c.id);
                                                    }
                                                  },
                                                  icon: const Icon(Icons.archive_outlined,
                                                      color: AppColors.warning),
                                                ),
                                              ],
                                            ),
                                          );
                                        }),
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
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}