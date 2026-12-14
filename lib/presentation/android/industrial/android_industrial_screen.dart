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
import '../scanner/android_smart_scanner_screen.dart';

class AndroidIndustrialScreen extends ConsumerStatefulWidget {
  final bool embedded;
  final int initialTab; // 0 = Perto Venc., 1 = Receber Caminhão, 2 = Prateleira, 3 = Perda Ind., 4 = Catálogo

  const AndroidIndustrialScreen({
    super.key,
    this.embedded = false,
    this.initialTab = 0,
  });

  @override
  ConsumerState<AndroidIndustrialScreen> createState() => _AndroidIndustrialScreenState();
}

class _AndroidIndustrialScreenState extends ConsumerState<AndroidIndustrialScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  final _searchCtrl = TextEditingController();

  // Filtros da aba Prateleira
  String _filter = 'ativos'; // ativos, caminhao, pre_app, vendidos, retirados
  String _brandFilter = 'Todas';

  // Estado Modo Caminhão (Receber Mercadoria)
  DateTime _truckReceiptDate = DateTime.now();
  String _truckSelectedBrand = '';
  IndustrialCatalogItem? _truckSelectedItem;
  int _truckQty = 10;
  DateTime _truckItemDv = DateTime.now().add(const Duration(days: 20));
  String? _truckLastScannedEan;
  final List<TruckDeliveryItemInput> _stagedTruckItems = [];

  // Data Perda Ind.
  DateTime _perdaDate = DateTime.now();
  bool _exportingPdf = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: 5,
      vsync: this,
      initialIndex: widget.initialTab.clamp(0, 4),
    );
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchCtrl.dispose();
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

  Future<void> _showNearExpiryReportSheet() async {
    int selectedDays = 10;
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AppBottomSheetShell(
          title: 'Relatório PDF — Perto de Vencimento',
          subtitle: 'Inclui todos os lotes ativos vencidos e os que vencem dentro da janela escolhida.',
          footer: SizedBox(
            width: double.infinity,
            height: 48,
            child: FilledButton.icon(
              onPressed: () async {
                Navigator.pop(ctx);
                await _runNearExpiryPdf(selectedDays);
              },
              icon: const Icon(Icons.picture_as_pdf_outlined),
              label: const Text('Gerar Relatório PDF'),
            ),
          ),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [3, 5, 7, 10, 15].map((d) {
              return ChoiceChip(
                label: Text('Vencidos + até ${d}d'),
                selected: selectedDays == d,
                onSelected: (_) => setS(() => selectedDays = d),
              );
            }).toList(),
          ),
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
          SnackBar(content: Text('Relatório PDF salvo: $path'), backgroundColor: AppColors.success),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erro ao gerar relatório: $e'), backgroundColor: AppColors.danger),
        );
      }
    } finally {
      if (mounted) setState(() => _exportingPdf = false);
    }
  }

  /// Avança exatamente 1 etapa do pipeline com Undo de 30 segundos
  Future<void> _advanceStepWithUndo(IndustrialBread batch) async {
    HapticFeedback.selectionClick();
    final prev = batch;
    final next = await ref.read(industrialBreadServiceProvider).advancePipelineStep(batch);
    if (next == null || !mounted) return;
    final nextLabel = kIndustrialPipelineLabels[next] ?? next;
    showUndoSnackBar(
      context,
      message: '${batch.name} → $nextLabel.',
      undoConfirmedMessage: 'Etapa de ${batch.name} restaurada.',
      onUndo: () => ref.read(industrialBreadServiceProvider).restoreBatchSnapshot(prev),
    );
  }

  /// Encerra como Vendido (0 perda) em 1 toque com Undo de 30 segundos
  Future<void> _markBatchSoldZeroLoss(IndustrialBread batch) async {
    HapticFeedback.mediumImpact();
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
      undoConfirmedMessage: '${batch.name} reaberto.',
      backgroundColor: AppColors.success,
      onUndo: () => ref.read(industrialBreadServiceProvider).restoreBatchSnapshot(prev),
    );
  }

  /// Check-in não-destrutivo na prateleira (Perto de Vencimento):
  /// atualiza lastCountedQty sem alterar receivedQty e exibe "Vendido até hoje" em tempo real
  Future<void> _showShelfCheckInSheet(IndustrialBatchMetrics metrics) async {
    final batch = metrics.batch;
    final isRec = metrics.isRecebimento;
    final maxAllowed = isRec ? (metrics.receivedQty ?? batch.quantity) : 9999;
    int counted = metrics.currentShelfQty.clamp(0, maxAllowed);
    final suggestedNext = nextIndustrialPipelineStatus(batch.status);
    bool advancePipeline = suggestedNext != null;
    final fmt = DateFormat('dd/MM/yyyy');

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) {
          final impliedSold = isRec ? (maxAllowed - counted).clamp(0, maxAllowed) : null;

          return AppBottomSheetShell(
            title: 'Contar Prateleira — ${batch.name}',
            subtitle: '${batch.brand} • DV ${fmt.format(parseIsoDate(batch.expiryDate))}'
                '${isRec ? " • Recebido: $maxAllowed un." : " • Pré-App"}',
            footer: SizedBox(
              width: double.infinity,
              height: 48,
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: counted == 0 ? AppColors.success : AppColors.diaRed,
                ),
                onPressed: () async {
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
                },
                icon: const Icon(Icons.check),
                label: Text(counted == 0 ? 'Encerrar (100% Vendido)' : 'Salvar Contagem'),
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Restantes na prateleira:', style: AppTextStyles.itemPrimary),
                          if (isRec)
                            Text('Máx. recebido: $maxAllowed un.', style: AppTextStyles.bodySecondary),
                        ],
                      ),
                    ),
                    AppThumbStepper(
                      value: counted,
                      min: 0,
                      max: maxAllowed,
                      label: batch.name,
                      onChanged: (v) => setS(() => counted = v),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: counted == 0 ? AppColors.successSoft : AppColors.surfaceSubtle,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: counted == 0 ? AppColors.success.withValues(alpha: 0.35) : AppColors.border,
                    ),
                  ),
                  child: Text(
                    isRec
                        ? (counted == 0
                            ? 'Vendido até hoje: $maxAllowed / $maxAllowed un. (100% — encerrará com 0 perda!)'
                            : 'Vendido até hoje: $impliedSold de $maxAllowed un. • Restam $counted un.')
                        : (counted == 0
                            ? '0 restantes — lote Pré-App será encerrado como Vendido (0 perda).'
                            : 'Restam $counted un. (lote Pré-App não entra no % Perda de caminhões).'),
                    style: AppTextStyles.metricNumber(
                      fontSize: 13,
                      color: counted == 0 ? AppColors.success : AppColors.metricVenda,
                    ),
                  ),
                ),
                if (suggestedNext != null && counted > 0) ...[
                  const SizedBox(height: 10),
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    value: advancePipeline,
                    onChanged: (v) => setS(() => advancePipeline = v ?? false),
                    title: Text(
                      'Avançar etapa para "${kIndustrialPipelineLabels[suggestedNext]}"',
                      style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                    ),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }

  /// Encerramento explícito: Vendido (0 perda), Perda Total ou Parcial (Undo 30s)
  Future<void> _showFinalizeBatchSheet(IndustrialBread batch, {int initialMode = 1}) async {
    int mode = initialMode; // 0 = Vendido, 1 = Perda Total, 2 = Parcial
    final maxQ = batch.quantity.clamp(1, 9999);
    int lossQty = mode == 2 ? 1 : maxQ;
    String cause = kIndustrialCauseVencido;
    DateTime loggedDate = DateTime.now();
    final notesCtrl = TextEditingController();
    final fmt = DateFormat('dd/MM/yyyy');

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) {
          final effLoss = mode == 0
              ? 0
              : mode == 1
                  ? maxQ
                  : lossQty.clamp(1, maxQ);
          final effSold = mode == 0
              ? maxQ
              : mode == 1
                  ? 0
                  : (maxQ - effLoss).clamp(0, maxQ);
          final needsNote = mode != 0 && cause == 'Outro' && notesCtrl.text.trim().isEmpty;

          return AppBottomSheetShell(
            title: 'Encerrar — ${batch.name}',
            subtitle: '${batch.brand} • $maxQ un. • DV ${fmt.format(parseIsoDate(batch.expiryDate))}',
            footer: SizedBox(
              width: double.infinity,
              height: 48,
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: mode == 0 ? AppColors.success : AppColors.diaRed,
                ),
                onPressed: !needsNote
                    ? () async {
                        final prev = batch;
                        final createdPerdaId =
                            await ref.read(industrialBreadServiceProvider).finalizeBatchOutcome(
                                  batch: batch,
                                  soldQty: effSold,
                                  lossQty: effLoss,
                                  lossCause: cause,
                                  loggedDateIso: formatIsoDate(loggedDate),
                                  notes: notesCtrl.text,
                                );
                        if (ctx.mounted) Navigator.pop(ctx);
                        if (mounted) {
                          final msg = effLoss == 0
                              ? '${batch.name} encerrado como Vendido (0 perda)!'
                              : effSold > 0
                                  ? 'Parcial: $effSold vend. + $effLoss perda em Perda Ind.'
                                  : 'Perda Ind. registrada: -$effLoss un. de ${batch.name}.';
                          showUndoSnackBar(
                            context,
                            message: msg,
                            undoConfirmedMessage: 'Encerramento de ${batch.name} desfeito.',
                            backgroundColor: effLoss == 0 ? AppColors.success : AppColors.sidebarBg,
                            onUndo: () => ref.read(industrialBreadServiceProvider).restoreBatchSnapshot(
                                  prev,
                                  deletePerdaEntryId: createdPerdaId,
                                ),
                          );
                        }
                      }
                    : null,
                icon: Icon(mode == 0 ? Icons.check_circle_outline : Icons.delete_outline),
                label: Text(mode == 0 ? 'Confirmar Vendido (0 perda)' : 'Confirmar Encerramento'),
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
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
                      label: Text('Perda Total ($maxQ)'),
                      selected: mode == 1,
                      onSelected: (_) => setS(() => mode = 1),
                    ),
                    if (maxQ > 1)
                      ChoiceChip(
                        label: const Text('Parcial'),
                        selected: mode == 2,
                        onSelected: (_) => setS(() {
                          mode = 2;
                          lossQty = 1;
                        }),
                      ),
                  ],
                ),
                if (mode == 2) ...[
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Perdidas (Vendidas: $effSold):', style: AppTextStyles.itemPrimary),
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
                  const SizedBox(height: 12),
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
                          if (picked != null) setS(() => loggedDate = picked);
                        },
                        icon: const Icon(Icons.calendar_today, size: 15),
                        label: const Text('Data'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: notesCtrl,
                    onChanged: (_) => setS(() {}),
                    decoration: InputDecoration(
                      labelText: cause == 'Outro' ? 'Descreva o motivo *' : 'Observação (opcional)',
                      border: const OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }

  /// Criar / Editar Produto no Catálogo Industrial
  Future<IndustrialCatalogItem?> _showCatalogSheet({
    IndustrialCatalogItem? existing,
    String? prefillBarcode,
    required List<String> knownBrands,
  }) async {
    final brandCtrl = TextEditingController(text: existing?.brand ?? '');
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final barcodeCtrl = TextEditingController(text: existing?.barcode ?? prefillBarcode ?? '');
    IndustrialCatalogItem? saved;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) {
          final canSave = brandCtrl.text.trim().isNotEmpty && nameCtrl.text.trim().isNotEmpty;
          return AppBottomSheetShell(
            title: existing == null ? 'Novo Produto Industrial' : 'Editar Produto Industrial',
            footer: SizedBox(
              width: double.infinity,
              height: 48,
              child: FilledButton(
                onPressed: canSave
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
                child: const Text('Salvar no Catálogo'),
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: brandCtrl,
                  textCapitalization: TextCapitalization.characters,
                  onChanged: (_) => setS(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Marca * (ex: PADERRI, WICKBOLD)',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
                if (knownBrands.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: knownBrands
                        .take(8)
                        .map(
                          (b) => ActionChip(
                            visualDensity: VisualDensity.compact,
                            label: Text(b, style: const TextStyle(fontSize: 11.5)),
                            onPressed: () {
                              brandCtrl.text = b;
                              setS(() {});
                            },
                          ),
                        )
                        .toList(),
                  ),
                ],
                const SizedBox(height: 10),
                TextField(
                  controller: nameCtrl,
                  onChanged: (_) => setS(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Nome do Produto *',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: barcodeCtrl,
                  decoration: InputDecoration(
                    labelText: 'Código de Barras (EAN-13)',
                    border: const OutlineInputBorder(),
                    isDense: true,
                    suffixIcon: IconButton(
                      tooltip: 'Ler com câmera',
                      icon: const Icon(Icons.qr_code_scanner, color: AppColors.diaRed),
                      onPressed: () async {
                        final code = await Navigator.of(ctx).push<String>(
                          MaterialPageRoute(
                            builder: (_) => const AndroidSmartScannerScreen(pickerOnly: true),
                          ),
                        );
                        if (code != null && code.isNotEmpty) {
                          barcodeCtrl.text = code;
                          setS(() {});
                        }
                      },
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
    return saved;
  }

  /// Registrar Estoque Pré-App na Vitrine ou Editar Lote existente
  Future<void> _showPreAppOrEditBatchSheet({
    IndustrialBread? existingBatch,
    IndustrialCatalogItem? preselected,
    required List<IndustrialCatalogItem> catalog,
    required List<String> brands,
  }) async {
    final localCatalog = [...catalog];
    final localBrands = [...brands];
    IndustrialCatalogItem? initialItem = preselected;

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
    int qty = existingBatch?.quantity ?? 1;
    DateTime dv = existingBatch != null
        ? parseIsoDate(existingBatch.expiryDate)
        : DateTime.now().add(const Duration(days: 7));
    String status = existingBatch?.status ?? kIndustrialStatusAtivo;
    final fmt = DateFormat('dd/MM/yyyy');

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) {
          final brandItems = localCatalog
              .where((c) => selectedBrand.isEmpty || c.brand.toUpperCase() == selectedBrand)
              .toList();
          if (selectedItem != null && !brandItems.any((c) => c.id == selectedItem!.id)) {
            selectedItem = brandItems.isNotEmpty ? brandItems.first : null;
          }

          return AppBottomSheetShell(
            title: existingBatch == null ? 'Estoque Atual na Vitrine (Pré-App)' : 'Editar Lote DV',
            subtitle: existingBatch == null
                ? 'Entra nos 5 avisos e Perda Ind., sem distorcer o % Perda dos caminhões.'
                : null,
            trailing: TextButton.icon(
              style: TextButton.styleFrom(visualDensity: VisualDensity.compact),
              onPressed: () async {
                final created = await _showCatalogSheet(knownBrands: localBrands);
                if (created != null && ctx.mounted) {
                  setS(() {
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
              icon: const Icon(Icons.add, size: 16),
              label: const Text('Novo', style: TextStyle(fontSize: 12)),
            ),
            footer: SizedBox(
              width: double.infinity,
              height: 48,
              child: FilledButton(
                onPressed: (selectedItem != null || existingBatch != null)
                    ? () async {
                        final service = ref.read(industrialBreadServiceProvider);
                        await service.saveBatch(
                          existingBatchId: existingBatch?.id,
                          catalogItem: selectedItem,
                          barcode: selectedItem?.barcode ?? existingBatch!.barcode,
                          name: selectedItem?.name ?? existingBatch!.name,
                          brand: selectedItem?.brand ?? existingBatch!.brand,
                          quantity: qty,
                          expiryDateIso: formatIsoDate(dv),
                          status: status,
                          batchOrigin: existingBatch?.batchOrigin ?? kIndustrialOriginPrateleiraInicial,
                          mergeIntoExistingSameDv: existingBatch == null,
                        );
                        if (ctx.mounted) Navigator.pop(ctx);
                      }
                    : null,
                child: Text(existingBatch == null ? 'Salvar Estoque Pré-App' : 'Atualizar Lote'),
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (localBrands.isEmpty)
                  const Text(
                    'Toque em "+ Novo" acima para cadastrar o primeiro produto industrial.',
                    style: AppTextStyles.bodySecondary,
                  )
                else ...[
                  InputDecorator(
                    decoration: const InputDecoration(
                      labelText: 'Marca',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: localBrands.contains(selectedBrand) ? selectedBrand : localBrands.first,
                        isExpanded: true,
                        items: localBrands.map((b) => DropdownMenuItem(value: b, child: Text(b))).toList(),
                        onChanged: (v) {
                          if (v == null) return;
                          setS(() {
                            selectedBrand = v;
                            final matches = localCatalog.where((c) => c.brand == v).toList();
                            selectedItem = matches.isNotEmpty ? matches.first : null;
                          });
                        },
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  InputDecorator(
                    decoration: const InputDecoration(
                      labelText: 'Produto *',
                      border: OutlineInputBorder(),
                      isDense: true,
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
                          setS(() => selectedItem = brandItems.firstWhere((c) => c.id == id));
                        },
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: Text('DV: ${fmt.format(dv)}', style: AppTextStyles.itemPrimary),
                    ),
                    OutlinedButton.icon(
                      onPressed: () async {
                        final picked = await showDatePicker(
                          context: ctx,
                          initialDate: dv,
                          firstDate: DateTime.now().subtract(const Duration(days: 30)),
                          lastDate: DateTime.now().add(const Duration(days: 365)),
                          locale: const Locale('pt', 'BR'),
                        );
                        if (picked != null) setS(() => dv = picked);
                      },
                      icon: const Icon(Icons.calendar_today, size: 16),
                      label: const Text('Escolher DV'),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(top: 10),
                      child: Text('Quantidade:', style: AppTextStyles.itemPrimary),
                    ),
                    AppThumbStepper(
                      value: qty,
                      min: 1,
                      label: selectedItem?.name ?? existingBatch?.name,
                      showQuickChips: true,
                      onChanged: (v) => setS(() => qty = v),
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
                          visualDensity: VisualDensity.compact,
                          label: Text(kIndustrialPipelineLabels[st] ?? st, style: const TextStyle(fontSize: 12)),
                          selected: status == st,
                          onSelected: (_) => setS(() => status = st),
                        ),
                    ],
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }

  /// Lança perda avulsa na aba Perda Ind.
  Future<void> _showLogIndustrialPerdaSheet({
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

    int qty = (fromBatch?.quantity ?? 1).clamp(1, 9999);
    String cause = kIndustrialCauseVencido;
    DateTime loggedDate = _perdaDate;
    final notesCtrl = TextEditingController();
    final customNameCtrl = TextEditingController();
    final fmt = DateFormat('dd/MM/yyyy');

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) {
          final brandItems = catalog
              .where((c) => selectedBrand.isEmpty || c.brand.toUpperCase() == selectedBrand)
              .toList();
          if (fromBatch == null &&
              selectedItem != null &&
              !brandItems.any((c) => c.id == selectedItem!.id)) {
            selectedItem = brandItems.isNotEmpty ? brandItems.first : null;
          }

          final hasName =
              fromBatch != null || selectedItem != null || customNameCtrl.text.trim().isNotEmpty;
          final needsNote = cause == 'Outro' && notesCtrl.text.trim().isEmpty;

          return AppBottomSheetShell(
            title: 'Registrar Perda — Pão Industrial',
            footer: SizedBox(
              width: double.infinity,
              height: 48,
              child: FilledButton.icon(
                onPressed: (hasName && !needsNote)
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
                icon: const Icon(Icons.delete_outline),
                label: const Text('Confirmar Perda Ind.'),
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (fromBatch != null) ...[
                  Text('${fromBatch.name} (${fromBatch.brand})', style: AppTextStyles.itemPrimary),
                  Text('DV ${fmt.format(parseIsoDate(fromBatch.expiryDate))}',
                      style: AppTextStyles.bodySecondary),
                ] else if (catalog.isNotEmpty) ...[
                  if (brands.isNotEmpty) ...[
                    InputDecorator(
                      decoration: const InputDecoration(
                        labelText: 'Marca',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: brands.contains(selectedBrand) ? selectedBrand : brands.first,
                          isExpanded: true,
                          items: brands.map((b) => DropdownMenuItem(value: b, child: Text(b))).toList(),
                          onChanged: (v) {
                            if (v == null) return;
                            setS(() {
                              selectedBrand = v;
                              final matches = catalog.where((c) => c.brand.toUpperCase() == v).toList();
                              selectedItem = matches.isNotEmpty ? matches.first : null;
                            });
                          },
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                  ],
                  InputDecorator(
                    decoration: const InputDecoration(
                      labelText: 'Produto Industrial *',
                      border: OutlineInputBorder(),
                      isDense: true,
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
                          setS(() => selectedItem = brandItems.firstWhere((c) => c.id == id));
                        },
                      ),
                    ),
                  ),
                ] else
                  TextField(
                    controller: customNameCtrl,
                    onChanged: (_) => setS(() {}),
                    decoration: const InputDecoration(
                      labelText: 'Nome do Pão Industrial *',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                const SizedBox(height: 12),
                InputDecorator(
                  decoration: const InputDecoration(
                    labelText: 'Causa da Perda',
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
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: Text('Data da Perda: ${fmt.format(loggedDate)}',
                          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                    ),
                    OutlinedButton(
                      onPressed: () async {
                        final picked = await showDatePicker(
                          context: ctx,
                          initialDate: loggedDate,
                          firstDate: DateTime.now().subtract(const Duration(days: 60)),
                          lastDate: DateTime.now(),
                          locale: const Locale('pt', 'BR'),
                        );
                        if (picked != null) setS(() => loggedDate = picked);
                      },
                      child: const Text('Data'),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(top: 10),
                      child: Text('Quantidade perdida:', style: AppTextStyles.itemPrimary),
                    ),
                    AppThumbStepper(
                      value: qty,
                      min: 1,
                      label: fromBatch?.name ?? selectedItem?.name,
                      onChanged: (v) => setS(() => qty = v),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: notesCtrl,
                  onChanged: (_) => setS(() {}),
                  decoration: InputDecoration(
                    labelText: cause == 'Outro' ? 'Descreva o motivo *' : 'Observação (opcional)',
                    border: const OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  /// Scanner de câmera dentro do Modo Caminhão (EAN -> identifica ou cadastra produto)
  Future<void> _scanForTruckReceiving(List<IndustrialCatalogItem> catalog, List<String> brands) async {
    final code = await Navigator.of(context).push<String>(
      MaterialPageRoute(builder: (_) => const AndroidSmartScannerScreen(pickerOnly: true)),
    );
    if (code == null || code.trim().isEmpty || !mounted) return;
    final clean = code.trim();

    IndustrialCatalogItem? found;
    for (final c in catalog) {
      if (c.barcode.trim() == clean) {
        found = c;
        break;
      }
    }
    found ??= await ref.read(industrialBreadServiceProvider).findCatalogByBarcode(clean);
    if (!mounted) return;

    if (found != null) {
      final matched = found;
      setState(() {
        _truckSelectedBrand = matched.brand.toUpperCase();
        _truckSelectedItem = matched;
        _truckLastScannedEan = clean;
      });
      return;
    }

    final action = await showDialog<String>(
      context: context,
      builder: (dCtx) => AlertDialog(
        title: const Text('EAN não cadastrado'),
        content: Text(
          'O código "$clean" não está no catálogo industrial.\nDeseja cadastrar um novo produto agora?',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dCtx, 'cancel'), child: const Text('Cancelar')),
          if (_truckSelectedItem != null)
            OutlinedButton(
              onPressed: () => Navigator.pop(dCtx, 'link'),
              child: Text('Vincular a ${_truckSelectedItem!.name}'),
            ),
          FilledButton(onPressed: () => Navigator.pop(dCtx, 'create'), child: const Text('Novo Produto')),
        ],
      ),
    );
    if (!mounted) return;

    if (action == 'link' && _truckSelectedItem != null) {
      await ref.read(industrialBreadServiceProvider).linkBarcodeToCatalogItem(_truckSelectedItem!.id, clean);
      if (mounted) {
        setState(() => _truckLastScannedEan = clean);
      }
    } else if (action == 'create') {
      final created = await _showCatalogSheet(prefillBarcode: clean, knownBrands: brands);
      if (created != null && mounted) {
        setState(() {
          _truckSelectedBrand = created.brand.toUpperCase();
          _truckSelectedItem = created;
          _truckLastScannedEan = clean;
        });
      }
    }
  }

  /// Card mobile de lote com barra de 4 etapas + botão contextual "Próxima Etapa" + Undo 30s
  Widget _buildMobileBatchCard(
    IndustrialBatchMetrics m, {
    required List<IndustrialCatalogItem> catalog,
    required List<String> brands,
    bool highlightCheckIn = false,
  }) {
    final b = m.batch;
    final brFmt = DateFormat('dd/MM/yyyy');
    final isClosed = isIndustrialBatchClosed(b.status);
    final (wFg, wBg) = _warningStageColors(m.warningStage);
    final nextStep = nextIndustrialPipelineStatus(b.status);
    final stepIdx = industrialPipelineStepIndex(b.status);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Wrap(
                    spacing: 5,
                    runSpacing: 4,
                    children: [
                      if (!isClosed && m.warningStage.isVisibleInNearExpiry)
                        AppStatusBadge(
                          label: m.warningStage.shortLabel,
                          color: wFg,
                          backgroundColor: wBg,
                          fontSize: 10,
                        )
                      else if (isClosed)
                        AppStatusBadge(
                          label: b.status == kIndustrialStatusVendido
                              ? (b.autoClosed ? 'VENDIDO (48h)' : 'VENDIDO')
                              : 'PERDA / RETIRADO',
                          color: b.status == kIndustrialStatusVendido ? AppColors.success : AppColors.danger,
                          backgroundColor:
                              b.status == kIndustrialStatusVendido ? AppColors.successSoft : AppColors.dangerSoft,
                          fontSize: 10,
                        ),
                      AppStatusBadge(
                        label: m.isRecebimento ? 'Caminhão' : 'Pré-App',
                        color: m.isRecebimento ? AppColors.info : AppColors.textMuted,
                        backgroundColor: m.isRecebimento ? AppColors.infoSoft : AppColors.surfaceSubtle,
                        fontSize: 10,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                AppStatusBadge(
                  label: 'DV ${brFmt.format(parseIsoDate(b.expiryDate))}',
                  color: m.daysUntilExpiry < 0 ? AppColors.danger : AppColors.textPrimary,
                  backgroundColor: m.daysUntilExpiry < 0 ? AppColors.dangerSoft : AppColors.surfaceSubtle,
                  fontSize: 10.5,
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(b.name, style: AppTextStyles.itemPrimary),
            if (b.brand.isNotEmpty)
              Text(b.brand, style: AppTextStyles.bodySecondary.copyWith(fontSize: 11.5)),
            const SizedBox(height: 6),

            // Barra visual de 4 etapas
            if (!isClosed) ...[
              AppPipelineProgress(
                currentStep: stepIdx,
                activeColor: _pipelineColor(b.status),
              ),
              const SizedBox(height: 6),
            ],

            // Métricas (Recebido, Vendido até hoje, Prateleira, Perda %)
            if (m.isRecebimento)
              Text(
                'Rec: ${m.receivedQty} • Vendido: ${m.impliedSoldToDate} • Prat.: ${m.currentShelfQty}'
                '${m.lossQty > 0 ? " • Perda: ${m.lossQty} (${m.lossPercent!.toStringAsFixed(0)}%)" : ""}'
                '${m.graceHoursLeft != null ? " • Auto 48h: ${m.graceHoursLeft}h" : ""}',
                style: AppTextStyles.bodySecondary.copyWith(fontSize: 11.5),
              )
            else
              Text(
                'Prateleira (Pré-App): ${m.currentShelfQty} un.'
                '${m.lossQty > 0 ? " • Perda Ind.: ${m.lossQty} un." : ""}'
                '${m.graceHoursLeft != null ? " • Auto 48h: ${m.graceHoursLeft}h" : ""}',
                style: AppTextStyles.bodySecondary.copyWith(fontSize: 11.5),
              ),
            const SizedBox(height: 8),

            // Ações limpas (Contar + 1 botão Próxima Etapa + Encerrar + editar/excluir)
            Row(
              children: [
                Expanded(
                  child: Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      if (!isClosed) ...[
                        AppTonalButton(
                          label: highlightCheckIn ? 'Contar Prateleira' : 'Contar',
                          icon: Icons.inventory_outlined,
                          color: AppColors.metricFornada,
                          backgroundColor: AppColors.metricFornadaSoft,
                          compact: true,
                          onPressed: () => _showShelfCheckInSheet(m),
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
                            label: 'Vendido',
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
                          onPressed: () => _showFinalizeBatchSheet(
                            b,
                            initialMode: b.quantity > 1 ? 2 : 1,
                          ),
                        ),
                      ] else
                        AppTonalButton(
                          label: 'Reabrir',
                          icon: Icons.replay,
                          color: AppColors.info,
                          backgroundColor: AppColors.infoSoft,
                          compact: true,
                          onPressed: () => ref.read(industrialBreadServiceProvider).reopenClosedBatch(b),
                        ),
                    ],
                  ),
                ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  tooltip: 'Editar lote',
                  onPressed: () => _showPreAppOrEditBatchSheet(
                    existingBatch: b,
                    catalog: catalog,
                    brands: brands,
                  ),
                  icon: const Icon(Icons.edit_outlined, size: 19, color: AppColors.info),
                ),
                IconButton(
                  visualDensity: VisualDensity.compact,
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
          ],
        ),
      ),
    );
  }

  /// ABA 2: Modo Caminhão (Receber Mercadoria com Scanner contínuo + Histórico de Entregas)
  Widget _buildTruckReceivingMobileTab(List<IndustrialCatalogItem> catalog, List<String> brands) {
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

    void stageItem() {
      final item = _truckSelectedItem;
      if (item == null || _truckQty <= 0) return;
      HapticFeedback.lightImpact();
      setState(() {
        _stagedTruckItems.add(
          TruckDeliveryItemInput(
            catalogItem: item,
            barcode: item.barcode,
            name: item.name,
            brand: item.brand,
            quantity: _truckQty,
            expiryDateIso: formatIsoDate(_truckItemDv),
          ),
        );
        _truckQty = 10;
      });
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppLayout.mobileHorizontalPadding,
        12,
        AppLayout.mobileHorizontalPadding,
        28,
      ),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text('Receber Caminhão CD', style: AppTextStyles.sectionTitle),
                    ),
                    AppTonalButton(
                      label: 'Escanear EAN',
                      icon: Icons.qr_code_scanner,
                      color: AppColors.diaRed,
                      backgroundColor: AppColors.diaRedSoft,
                      compact: true,
                      onPressed: () => _scanForTruckReceiving(catalog, brands),
                    ),
                  ],
                ),
                const SizedBox(height: 8),

                // Data de recebimento (Hoje / Ontem / Data)
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    const Text('Chegada:', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                    ChoiceChip(
                      visualDensity: VisualDensity.compact,
                      label: const Text('Hoje', style: TextStyle(fontSize: 12)),
                      selected: recIso == todayIso,
                      onSelected: (_) => setState(() => _truckReceiptDate = DateTime.now()),
                    ),
                    ChoiceChip(
                      visualDensity: VisualDensity.compact,
                      label: const Text('Ontem', style: TextStyle(fontSize: 12)),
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
                      icon: const Icon(Icons.calendar_today, size: 14),
                      label: Text(brFmt.format(_truckReceiptDate), style: const TextStyle(fontSize: 12)),
                    ),
                  ],
                ),
                if (_truckLastScannedEan != null) ...[
                  const SizedBox(height: 6),
                  AppStatusBadge(
                    label: 'EAN lido: $_truckLastScannedEan',
                    color: AppColors.success,
                    backgroundColor: AppColors.successSoft,
                    fontSize: 10.5,
                  ),
                ],
                const Divider(height: 18),

                if (catalog.isEmpty)
                  AppEmptyState(
                    icon: Icons.category_outlined,
                    title: 'Catálogo vazio',
                    actionLabel: '+ Novo Produto',
                    onAction: () => _showCatalogSheet(knownBrands: brands),
                  )
                else ...[
                  InputDecorator(
                    decoration: const InputDecoration(
                      labelText: 'Marca',
                      border: OutlineInputBorder(),
                      isDense: true,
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
                  const SizedBox(height: 10),
                  InputDecorator(
                    decoration: const InputDecoration(
                      labelText: 'Produto *',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: _truckSelectedItem?.id,
                        isExpanded: true,
                        items: brandItems
                            .map((c) =>
                                DropdownMenuItem(value: c.id, child: Text(c.name, overflow: TextOverflow.ellipsis)))
                            .toList(),
                        onChanged: (id) {
                          if (id == null) return;
                          setState(() => _truckSelectedItem = brandItems.firstWhere((c) => c.id == id));
                        },
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: Text('DV: ${brFmt.format(_truckItemDv)}', style: AppTextStyles.itemPrimary),
                      ),
                      OutlinedButton.icon(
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
                        icon: const Icon(Icons.calendar_today, size: 15),
                        label: const Text('Escolher DV'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Padding(
                        padding: EdgeInsets.only(top: 10),
                        child: Text('Qtd Recebida:', style: AppTextStyles.itemPrimary),
                      ),
                      AppThumbStepper(
                        value: _truckQty,
                        min: 1,
                        label: _truckSelectedItem?.name,
                        showQuickChips: true,
                        onChanged: (v) => setState(() => _truckQty = v),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _truckSelectedItem != null
                              ? () async {
                                  stageItem();
                                  await _scanForTruckReceiving(catalog, brands);
                                }
                              : null,
                          icon: const Icon(Icons.qr_code_scanner, size: 16),
                          label: const Text('+ Próx. (Scan)', style: TextStyle(fontSize: 12)),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: AppTonalButton(
                          label: '+ Adicionar à Lista',
                          icon: Icons.add,
                          color: AppColors.diaRed,
                          backgroundColor: AppColors.diaRedSoft,
                          onPressed: _truckSelectedItem != null ? stageItem : null,
                        ),
                      ),
                    ],
                  ),
                ],

                if (_stagedTruckItems.isNotEmpty) ...[
                  const Divider(height: 20),
                  Text('ITENS NA ENTREGA (${_stagedTruckItems.length})', style: AppTextStyles.microHeader),
                  const SizedBox(height: 6),
                  ...List.generate(_stagedTruckItems.length, (idx) {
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
                  }),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: FilledButton.icon(
                      onPressed: () async {
                        final count = await ref.read(industrialBreadServiceProvider).receiveTruckDelivery(
                              receivedDateIso: formatIsoDate(_truckReceiptDate),
                              items: [..._stagedTruckItems],
                            );
                        if (mounted) {
                          setState(() {
                            _stagedTruckItems.clear();
                            _truckLastScannedEan = null;
                          });
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                'Caminhão ${brFmt.format(_truckReceiptDate)} confirmado ($count lote[s]).',
                              ),
                              backgroundColor: AppColors.success,
                            ),
                          );
                        }
                      },
                      icon: const Icon(Icons.local_shipping_outlined),
                      label: Text('Confirmar Caminhão (${_stagedTruckItems.length})'),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),

        // Histórico de Entregas (Caminhões)
        const Text('HISTÓRICO DE ENTREGAS (CAMINHÕES)', style: AppTextStyles.microHeader),
        const SizedBox(height: 8),
        if (deliveries.isEmpty)
          const AppEmptyState(
            icon: Icons.local_shipping_outlined,
            title: 'Nenhum caminhão registrado ainda',
            subtitle: 'Adicione os lotes recebidos acima e confirme a entrega.',
          )
        else
          ...deliveries.take(10).map((g) {
            final lossTxt = '${g.lossPercent.toStringAsFixed(1).replaceAll('.', ',')}%';
            final lossColor = g.lossPercent == 0
                ? AppColors.metricVenda
                : g.lossPercent <= 10
                    ? AppColors.warning
                    : AppColors.metricPerda;
            return Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: Padding(
                padding: const EdgeInsets.all(12),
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
                          label: 'Perda $lossTxt',
                          color: lossColor,
                          backgroundColor: lossColor.withValues(alpha: 0.12),
                          fontSize: 10.5,
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Rec: ${g.totalReceivedUnits} un. • Vend: ${g.totalSoldUnits} un. • Perda: ${g.totalLossUnits} un.',
                      style: AppTextStyles.bodySecondary,
                    ),
                    const Divider(height: 12),
                    ...g.batches.map((bm) {
                      final b = bm.batch;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 3),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                '${b.name} (DV ${brFmt.format(parseIsoDate(b.expiryDate))})',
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
              ),
            );
          }),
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
    final openCount = allBreads.where((b) => !isIndustrialBatchClosed(b.status)).length;
    final soldCount = allBreads.where((b) => b.status == kIndustrialStatusVendido).length;

    final perdaDateIso = formatIsoDate(_perdaDate);
    final todayIso = formatIsoDate(DateTime.now());
    final allPerdaList = perdaIndAsync.valueOrNull ?? [];
    final dayPerdaList = allPerdaList.where((e) => e.loggedDate == perdaDateIso).toList();
    final dayLossUnits = dayPerdaList.fold<int>(0, (s, e) => s + e.quantity);

    final tabsWidget = TabBar(
      controller: _tabController,
      isScrollable: true,
      tabAlignment: TabAlignment.start,
      labelColor: widget.embedded ? AppColors.diaRed : Colors.white,
      unselectedLabelColor: widget.embedded ? AppColors.textSecondary : Colors.white70,
      indicatorColor: widget.embedded ? AppColors.diaRed : Colors.white,
      tabs: [
        Tab(text: 'Perto Venc. (${nearExpiryList.length})'),
        const Tab(text: 'Receber Caminhão'),
        Tab(text: 'Prateleira ($openCount)'),
        Tab(text: 'Perda Ind. (${dayPerdaList.length})'),
        const Tab(text: 'Catálogo'),
      ],
    );

    final bodyContent = Column(
      children: [
        if (widget.embedded) ...[
          Container(
            color: AppColors.surface,
            padding: const EdgeInsets.symmetric(
              horizontal: AppLayout.mobileHorizontalPadding,
              vertical: 6,
            ),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _exportingPdf ? null : _showNearExpiryReportSheet,
                    style: OutlinedButton.styleFrom(visualDensity: VisualDensity.compact),
                    icon: _exportingPdf
                        ? const SizedBox(
                            width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2))
                        : const Icon(Icons.picture_as_pdf_outlined, size: 16, color: AppColors.diaRed),
                    label: const Text('PDF Val.', style: TextStyle(fontSize: 12)),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _showPreAppOrEditBatchSheet(catalog: catalog, brands: brands),
                    style: OutlinedButton.styleFrom(visualDensity: VisualDensity.compact),
                    icon: const Icon(Icons.shelves, size: 16),
                    label: const Text('Pré-App', style: TextStyle(fontSize: 12)),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () => _tabController.animateTo(1),
                    style: FilledButton.styleFrom(visualDensity: VisualDensity.compact),
                    icon: const Icon(Icons.local_shipping_outlined, size: 16),
                    label: const Text('Caminhão', style: TextStyle(fontSize: 12)),
                  ),
                ),
              ],
            ),
          ),
          Container(color: AppColors.surface, child: tabsWidget),
        ],
        Expanded(
          child: TabBarView(
            controller: _tabController,
            children: [
              // ABA 1: PERTO DE VENCIMENTO (10 / 7 / 5 / 3 / 1d + Vencido 48h)
              nearExpiryList.isEmpty
                  ? const AppEmptyState(
                      icon: Icons.verified_outlined,
                      title: 'Nenhum lote em Perto de Vencimento (≤ 10d)',
                      subtitle: 'Avisos em 10d, 7d, 5d, 3d, 1d e vencidos (48h) aparecem aqui.',
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(
                        AppLayout.mobileHorizontalPadding,
                        10,
                        AppLayout.mobileHorizontalPadding,
                        28,
                      ),
                      itemCount: nearExpiryList.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemBuilder: (_, i) => _buildMobileBatchCard(
                        nearExpiryList[i],
                        catalog: catalog,
                        brands: brands,
                        highlightCheckIn: true,
                      ),
                    ),

              // ABA 2: RECEBER MERCADORIA (MODO CAMINHÃO)
              _buildTruckReceivingMobileTab(catalog, brands),

              // ABA 3: PRATELEIRA & LOTES
              breadsAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, _) => Center(child: Text('Erro: $e')),
                data: (all) {
                  final q = _searchCtrl.text.trim().toLowerCase();
                  final filtered = all.where((b) {
                    if (_filter == 'ativos' && isIndustrialBatchClosed(b.status)) return false;
                    if (_filter == 'caminhao' &&
                        (isIndustrialBatchClosed(b.status) ||
                            b.batchOrigin != kIndustrialOriginRecebimento)) {
                      return false;
                    }
                    if (_filter == 'pre_app' &&
                        (isIndustrialBatchClosed(b.status) ||
                            b.batchOrigin == kIndustrialOriginRecebimento)) {
                      return false;
                    }
                    if (_filter == 'vendidos' && b.status != kIndustrialStatusVendido) return false;
                    if (_filter == 'retirados' && b.status != kIndustrialStatusRetirado) return false;
                    if (_brandFilter != 'Todas' && b.brand.toUpperCase() != _brandFilter) return false;
                    if (q.isNotEmpty && !'${b.barcode} ${b.name} ${b.brand}'.toLowerCase().contains(q)) {
                      return false;
                    }
                    return true;
                  }).toList();

                  return Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(
                          AppLayout.mobileHorizontalPadding,
                          10,
                          AppLayout.mobileHorizontalPadding,
                          6,
                        ),
                        child: AppSearchBar(
                          controller: _searchCtrl,
                          hintText: 'Buscar EAN, nome ou marca...',
                          onChanged: (_) => setState(() {}),
                        ),
                      ),
                      SizedBox(
                        height: 38,
                        child: ListView(
                          scrollDirection: Axis.horizontal,
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppLayout.mobileHorizontalPadding,
                          ),
                          children: [
                            ChoiceChip(
                              visualDensity: VisualDensity.compact,
                              label: const Text('Ativos', style: TextStyle(fontSize: 12)),
                              selected: _filter == 'ativos',
                              onSelected: (_) => setState(() => _filter = 'ativos'),
                            ),
                            const SizedBox(width: 6),
                            ChoiceChip(
                              visualDensity: VisualDensity.compact,
                              label: const Text('Caminhão CD', style: TextStyle(fontSize: 12)),
                              selected: _filter == 'caminhao',
                              onSelected: (_) => setState(() => _filter = 'caminhao'),
                            ),
                            const SizedBox(width: 6),
                            ChoiceChip(
                              visualDensity: VisualDensity.compact,
                              label: const Text('Pré-App', style: TextStyle(fontSize: 12)),
                              selected: _filter == 'pre_app',
                              onSelected: (_) => setState(() => _filter = 'pre_app'),
                            ),
                            const SizedBox(width: 6),
                            ChoiceChip(
                              visualDensity: VisualDensity.compact,
                              label: Text('Vendidos ($soldCount)', style: const TextStyle(fontSize: 12)),
                              selected: _filter == 'vendidos',
                              onSelected: (_) => setState(() => _filter = 'vendidos'),
                            ),
                            const SizedBox(width: 6),
                            ChoiceChip(
                              visualDensity: VisualDensity.compact,
                              label: const Text('Retirados', style: TextStyle(fontSize: 12)),
                              selected: _filter == 'retirados',
                              onSelected: (_) => setState(() => _filter = 'retirados'),
                            ),
                          ],
                        ),
                      ),
                      if (brands.isNotEmpty)
                        SizedBox(
                          height: 38,
                          child: ListView(
                            scrollDirection: Axis.horizontal,
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppLayout.mobileHorizontalPadding,
                            ),
                            children: ['Todas', ...brands]
                                .map(
                                  (b) => Padding(
                                    padding: const EdgeInsets.only(right: 6),
                                    child: FilterChip(
                                      visualDensity: VisualDensity.compact,
                                      label: Text(b, style: const TextStyle(fontSize: 11.5)),
                                      selected: _brandFilter == b,
                                      onSelected: (_) => setState(() => _brandFilter = b),
                                    ),
                                  ),
                                )
                                .toList(),
                          ),
                        ),
                      const SizedBox(height: 6),
                      Expanded(
                        child: filtered.isEmpty
                            ? const AppEmptyState(
                                icon: Icons.bakery_dining_outlined,
                                title: 'Nenhum lote neste filtro',
                                subtitle: 'Use "Receber Caminhão" para novas entregas ou "Pré-App" para vitrine atual.',
                              )
                            : ListView.separated(
                                padding: const EdgeInsets.fromLTRB(
                                  AppLayout.mobileHorizontalPadding,
                                  0,
                                  AppLayout.mobileHorizontalPadding,
                                  28,
                                ),
                                itemCount: filtered.length,
                                separatorBuilder: (_, _) => const SizedBox(height: 8),
                                itemBuilder: (_, i) {
                                  final b = filtered[i];
                                  final m = metricsMap[b.id] ??
                                      computeBatchMetrics(b, linkedLossQty: 0);
                                  return _buildMobileBatchCard(m, catalog: catalog, brands: brands);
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
                  Container(
                    color: AppColors.surface,
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                    child: Row(
                      children: [
                        IconButton(
                          tooltip: 'Dia anterior',
                          visualDensity: VisualDensity.compact,
                          onPressed: () => _shiftPerdaDate(-1),
                          icon: const Icon(Icons.chevron_left),
                        ),
                        InkWell(
                          onTap: _pickPerdaDate,
                          borderRadius: BorderRadius.circular(8),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                            child: Text(
                              DateFormat('dd/MM/yyyy (EEE)', 'pt_BR').format(_perdaDate),
                              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: 'Próximo dia',
                          visualDensity: VisualDensity.compact,
                          onPressed: perdaDateIso == todayIso ? null : () => _shiftPerdaDate(1),
                          icon: const Icon(Icons.chevron_right),
                        ),
                        const Spacer(),
                        AppTonalButton(
                          label: 'Lançar',
                          icon: Icons.delete_outline,
                          color: AppColors.metricPerda,
                          backgroundColor: AppColors.metricPerdaSoft,
                          compact: true,
                          onPressed: () => _showLogIndustrialPerdaSheet(
                            catalog: catalog,
                            brands: brands,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (dayPerdaList.isNotEmpty)
                    Container(
                      width: double.infinity,
                      color: AppColors.metricPerdaSoft,
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppLayout.mobileHorizontalPadding,
                        vertical: 7,
                      ),
                      child: Text(
                        'Perdas Ind. em ${brFmt.format(_perdaDate)}: -$dayLossUnits un. (${dayPerdaList.length} reg.)',
                        style: AppTextStyles.metricNumber(fontSize: 12, color: AppColors.metricPerda),
                      ),
                    ),
                  Expanded(
                    child: dayPerdaList.isEmpty
                        ? AppEmptyState(
                            icon: Icons.check_circle_outline,
                            title: 'Nenhuma perda industrial em ${brFmt.format(_perdaDate)}',
                            subtitle: 'Use as setas < > acima para consultar outros dias.',
                          )
                        : ListView.separated(
                            padding: const EdgeInsets.fromLTRB(
                              AppLayout.mobileHorizontalPadding,
                              8,
                              AppLayout.mobileHorizontalPadding,
                              28,
                            ),
                            itemCount: dayPerdaList.length,
                            separatorBuilder: (_, _) => const SizedBox(height: 6),
                            itemBuilder: (_, i) {
                              final p = dayPerdaList[i];
                              final metaParts = <String>[
                                if (p.brand.isNotEmpty) p.brand,
                                if (p.expiryDate != null) 'DV ${brFmt.format(parseIsoDate(p.expiryDate!))}',
                              ].join(' • ');
                              final noteStr = p.notes != null ? ' (${p.notes})' : '';
                              final subtitleText =
                                  metaParts.isNotEmpty ? '$metaParts\n${p.cause}$noteStr' : '${p.cause}$noteStr';

                              return Card(
                                child: ListTile(
                                  dense: true,
                                  title: Text(p.name, style: AppTextStyles.itemPrimary.copyWith(fontSize: 13.5)),
                                  subtitle: Text(subtitleText, style: AppTextStyles.bodySecondary),
                                  isThreeLine: metaParts.isNotEmpty,
                                  trailing: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        '-${p.quantity} un.',
                                        style: AppTextStyles.metricNumber(
                                          fontSize: 13,
                                          color: AppColors.metricPerda,
                                        ),
                                      ),
                                      IconButton(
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
                                        icon: const Icon(Icons.delete_outline,
                                            size: 19, color: AppColors.danger),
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

              // ABA 5: CATÁLOGO PERMANENTE (com Dia Zero CD individual)
              catalogAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, _) => Center(child: Text('Erro: $e')),
                data: (items) {
                  if (items.isEmpty) {
                    return AppEmptyState(
                      icon: Icons.category_outlined,
                      title: 'Catálogo vazio',
                      subtitle: 'Cadastre produtos industriais por marca para agilizar o recebimento.',
                      actionLabel: '+ Novo Produto',
                      onAction: () => _showCatalogSheet(knownBrands: brands),
                    );
                  }

                  final grouped = <String, List<IndustrialCatalogItem>>{};
                  for (final c in items) {
                    final k = c.brand.trim().isEmpty ? 'SEM MARCA' : c.brand.trim().toUpperCase();
                    grouped.putIfAbsent(k, () => []).add(c);
                  }
                  final sortedBrands = grouped.keys.toList()..sort();

                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(
                      AppLayout.mobileHorizontalPadding,
                      12,
                      AppLayout.mobileHorizontalPadding,
                      28,
                    ),
                    itemCount: sortedBrands.length + 1,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (_, idx) {
                      if (idx == 0) {
                        return SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            onPressed: () => _showCatalogSheet(knownBrands: brands),
                            icon: const Icon(Icons.add, size: 17),
                            label: const Text('Novo Produto no Catálogo'),
                          ),
                        );
                      }
                      final brand = sortedBrands[idx - 1];
                      final prods = grouped[brand]!;
                      return Card(
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              AppStatusBadge(
                                label: brand,
                                color: AppColors.diaRed,
                                backgroundColor: AppColors.diaRedSoft,
                              ),
                              const Divider(height: 14),
                              ...prods.map((c) {
                                final dzIso = productDayZero[c.id];
                                return ListTile(
                                  dense: true,
                                  contentPadding: EdgeInsets.zero,
                                  title: Text(c.name, style: AppTextStyles.itemPrimary.copyWith(fontSize: 13.5)),
                                  subtitle: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        c.barcode.isNotEmpty ? 'EAN: ${c.barcode}' : 'Sem EAN cadastrado',
                                        style: AppTextStyles.bodySecondary,
                                      ),
                                      if (dzIso != null)
                                        Padding(
                                          padding: const EdgeInsets.only(top: 3),
                                          child: AppStatusBadge(
                                            label: 'Dia Zero CD: ${brFmt.format(parseIsoDate(dzIso))}',
                                            color: AppColors.info,
                                            backgroundColor: AppColors.infoSoft,
                                            fontSize: 9.5,
                                          ),
                                        ),
                                    ],
                                  ),
                                  trailing: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      IconButton(
                                        tooltip: 'Receber no Caminhão',
                                        visualDensity: VisualDensity.compact,
                                        onPressed: () {
                                          setState(() {
                                            _truckSelectedBrand = c.brand.toUpperCase();
                                            _truckSelectedItem = c;
                                          });
                                          _tabController.animateTo(1);
                                        },
                                        icon: const Icon(Icons.local_shipping_outlined, color: AppColors.diaRed),
                                      ),
                                      IconButton(
                                        tooltip: 'Editar / Escanear EAN',
                                        visualDensity: VisualDensity.compact,
                                        onPressed: () => _showCatalogSheet(existing: c, knownBrands: brands),
                                        icon: const Icon(Icons.edit_outlined, color: AppColors.info),
                                      ),
                                      IconButton(
                                        tooltip: 'Arquivar',
                                        visualDensity: VisualDensity.compact,
                                        onPressed: () async {
                                          final ok = await confirmDeleteDialog(
                                            context,
                                            title: 'Arquivar Produto?',
                                            message: 'Arquivar "${c.name}" do catálogo industrial?',
                                          );
                                          if (ok) {
                                            await ref
                                                .read(industrialBreadServiceProvider)
                                                .deleteCatalogItem(c.id);
                                          }
                                        },
                                        icon: const Icon(Icons.archive_outlined, color: AppColors.warning),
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
                  );
                },
              ),
            ],
          ),
        ),
      ],
    );

    if (widget.embedded) return bodyContent;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.diaRed,
        foregroundColor: Colors.white,
        title: const Text('Pães Industriais (DV)'),
        actions: [
          IconButton(
            tooltip: 'Relatório PDF (Perto de Vencimento)',
            onPressed: _exportingPdf ? null : _showNearExpiryReportSheet,
            icon: _exportingPdf
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                  )
                : const Icon(Icons.picture_as_pdf_outlined),
          ),
          IconButton(
            tooltip: 'Escanear código de barras',
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const AndroidSmartScannerScreen()),
            ),
            icon: const Icon(Icons.qr_code_scanner),
          ),
        ],
        bottom: tabsWidget,
      ),
      body: SafeArea(top: false, child: bodyContent),
    );
  }
}