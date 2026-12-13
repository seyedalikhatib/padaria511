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
  final int initialTab; // 0 = Prateleira, 1 = Perda Ind., 2 = Catálogo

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
  String _filter = 'ativos'; // ativos, urgentes, carrinho, reduzidos, vendidos, retirados
  String _brandFilter = 'Todas';
  DateTime _perdaDate = DateTime.now();
  bool _exportingPdf = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: 3,
      vsync: this,
      initialIndex: widget.initialTab.clamp(0, 2),
    );
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  int _daysUntil(String iso) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return parseIsoDate(iso).difference(today).inDays;
  }

  void _shiftPerdaDate(int deltaDays) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final next = DateTime(_perdaDate.year, _perdaDate.month, _perdaDate.day)
        .add(Duration(days: deltaDays));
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
    int selectedDays = 5;
    await showModalBottomSheet(
      context: context,
      useSafeArea: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Relatório PDF — Próximos do Vencimento',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
              ),
              const SizedBox(height: 6),
              const Text(
                'Inclui todos os lotes ativos vencidos e os que vencem dentro da janela escolhida:',
                style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                children: [3, 5, 7, 15].map((d) {
                  return ChoiceChip(
                    label: Text('Vencidos + até ${d}d'),
                    selected: selectedDays == d,
                    onSelected: (_) => setS(() => selectedDays = d),
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 46,
                child: FilledButton.icon(
                  onPressed: () async {
                    Navigator.pop(ctx);
                    await _runNearExpiryPdf(selectedDays);
                  },
                  icon: const Icon(Icons.picture_as_pdf_outlined),
                  label: const Text('Gerar Relatório PDF'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _runNearExpiryPdf(int maxDaysAhead) async {
    if (_exportingPdf) return;
    setState(() => _exportingPdf = true);
    try {
      final path =
          await ref.read(industrialBreadServiceProvider).exportNearExpiryPdfReport(maxDaysAhead: maxDaysAhead);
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

  /// Atalho 1-toque para encerrar como Vendido (0 perda)
  Future<void> _markBatchSoldZeroLoss(IndustrialBread batch) async {
    HapticFeedback.mediumImpact();
    await ref.read(industrialBreadServiceProvider).finalizeBatchOutcome(
          batch: batch,
          soldQty: batch.quantity,
          lossQty: 0,
        );
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${batch.name} encerrado como Vendido (0 perda)!'),
          backgroundColor: AppColors.success,
        ),
      );
    }
  }

  /// Encerramento explícito no celular: Vendido (0 perda), Perda Total ou Parcial (Vendido + Perda Ind.)
  Future<void> _showFinalizeBatchSheet(IndustrialBread batch, {int initialMode = 1}) async {
    int mode = initialMode; // 0 = Vendido (0 perda), 1 = Perda Total, 2 = Parcial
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

          return Padding(
            padding: EdgeInsets.fromLTRB(16, 16, 16, MediaQuery.of(ctx).viewInsets.bottom + 16),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Encerrar — ${batch.name}',
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                  Text(
                    '${batch.brand} • $maxQ un. • DV ${fmt.format(parseIsoDate(batch.expiryDate))}',
                    style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                  ),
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
                        Text(
                          'Perdidas (Vendidas: $effSold):',
                          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                        ),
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
                    const SizedBox(height: 8),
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
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    height: 46,
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: mode == 0 ? AppColors.success : AppColors.diaRed,
                      ),
                      onPressed: !needsNote
                          ? () async {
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
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(msg),
                                    backgroundColor: effLoss == 0 ? AppColors.success : AppColors.warning,
                                  ),
                                );
                              }
                            }
                          : null,
                      icon: Icon(mode == 0 ? Icons.check_circle_outline : Icons.delete_outline),
                      label: Text(mode == 0 ? 'Confirmar Vendido (0 perda)' : 'Confirmar Encerramento'),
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
        builder: (ctx, setS) => Padding(
          padding: EdgeInsets.fromLTRB(16, 16, 16, MediaQuery.of(ctx).viewInsets.bottom + 16),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  existing == null ? 'Novo Produto Industrial' : 'Editar Produto Industrial',
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
                ),
                const SizedBox(height: 12),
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
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  height: 46,
                  child: FilledButton(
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
                    child: const Text('Salvar no Catálogo'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    return saved;
  }

  /// Criar ou Editar um lote DV na prateleira com scanner direto + auditoria contínua
  Future<void> _showBatchSheet({
    IndustrialBread? existingBatch,
    IndustrialCatalogItem? preselected,
    required List<IndustrialCatalogItem> catalog,
    required List<String> brands,
    bool autoScanOnOpen = false,
  }) async {
    final localCatalog = [...catalog];
    final localBrands = [...brands];
    IndustrialBread? editingBatch = existingBatch;

    IndustrialCatalogItem? initialItem = preselected;
    if (initialItem == null && editingBatch != null) {
      for (final c in localCatalog) {
        if ((editingBatch.catalogId != null && c.id == editingBatch.catalogId) ||
            (c.brand.toUpperCase() == editingBatch.brand.toUpperCase() &&
                c.name.toLowerCase() == editingBatch.name.toLowerCase())) {
          initialItem = c;
          break;
        }
      }
    }

    String selectedBrand = initialItem?.brand.toUpperCase() ??
        editingBatch?.brand.toUpperCase() ??
        (localBrands.isNotEmpty ? localBrands.first : '');
    IndustrialCatalogItem? selectedItem = initialItem;
    int qty = editingBatch?.quantity ?? 1;
    DateTime dv = editingBatch != null
        ? parseIsoDate(editingBatch.expiryDate)
        : DateTime.now().add(const Duration(days: 7));
    String status = editingBatch?.status ?? kIndustrialStatusAtivo;
    String? lastScannedEan;
    bool scanNextAfterClose = false;
    bool autoScanTriggered = false;
    final fmt = DateFormat('dd/MM/yyyy');

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) {
          Future<void> triggerBarcodeScan() async {
            final code = await Navigator.of(ctx).push<String>(
              MaterialPageRoute(
                builder: (_) => const AndroidSmartScannerScreen(pickerOnly: true),
              ),
            );
            if (code == null || code.trim().isEmpty || !ctx.mounted) return;
            final clean = code.trim();

            IndustrialCatalogItem? found;
            for (final c in localCatalog) {
              if (c.barcode.trim() == clean) {
                found = c;
                break;
              }
            }
            found ??= await ref.read(industrialBreadServiceProvider).findCatalogByBarcode(clean);
            if (!ctx.mounted) return;

            if (found != null) {
              final matched = found;
              setS(() {
                if (!localCatalog.any((c) => c.id == matched.id)) {
                  localCatalog.add(matched);
                }
                if (matched.brand.isNotEmpty && !localBrands.contains(matched.brand)) {
                  localBrands.add(matched.brand);
                  localBrands.sort();
                }
                selectedBrand = matched.brand;
                selectedItem = matched;
                editingBatch = null;
                qty = 1;
                dv = DateTime.now().add(const Duration(days: 7));
                status = kIndustrialStatusAtivo;
                lastScannedEan = clean;
              });
              return;
            }

            final action = await showDialog<String>(
              context: ctx,
              builder: (dCtx) => AlertDialog(
                title: const Text('EAN não cadastrado'),
                content: Text(
                  'O código "$clean" não foi encontrado no catálogo industrial.\n'
                  'Deseja cadastrar um novo produto ou vincular ao produto selecionado?',
                ),
                actions: [
                  TextButton(onPressed: () => Navigator.pop(dCtx, 'cancel'), child: const Text('Cancelar')),
                  if (selectedItem != null)
                    OutlinedButton(
                      onPressed: () => Navigator.pop(dCtx, 'link'),
                      child: Text('Vincular a ${selectedItem!.name}'),
                    ),
                  FilledButton(
                    onPressed: () => Navigator.pop(dCtx, 'create'),
                    child: const Text('Novo Produto'),
                  ),
                ],
              ),
            );
            if (!ctx.mounted) return;

            if (action == 'link' && selectedItem != null) {
              await ref
                  .read(industrialBreadServiceProvider)
                  .linkBarcodeToCatalogItem(selectedItem!.id, clean);
              if (!ctx.mounted) return;
              setS(() {
                final updated = selectedItem!.copyWith(barcode: clean);
                localCatalog.removeWhere((c) => c.id == updated.id);
                localCatalog.add(updated);
                selectedItem = updated;
                lastScannedEan = clean;
              });
            } else if (action == 'create') {
              final created = await _showCatalogSheet(
                prefillBarcode: clean,
                knownBrands: localBrands,
              );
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
                  editingBatch = null;
                  lastScannedEan = clean;
                });
              }
            }
          }

          if (autoScanOnOpen && !autoScanTriggered) {
            autoScanTriggered = true;
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (ctx.mounted) triggerBarcodeScan();
            });
          }

          final brandItems = localCatalog
              .where((c) => selectedBrand.isEmpty || c.brand.toUpperCase() == selectedBrand)
              .toList();
          if (selectedItem != null && !brandItems.any((c) => c.id == selectedItem!.id)) {
            selectedItem = brandItems.isNotEmpty ? brandItems.first : null;
          }

          final allBreads = ref.read(industrialBreadsStreamProvider).valueOrNull ?? [];
          final existingShelfLots = selectedItem == null
              ? const <IndustrialBread>[]
              : allBreads.where((b) {
                  if (isIndustrialBatchClosed(b.status)) return false;
                  final sameCat = b.catalogId != null && b.catalogId == selectedItem!.id;
                  final sameName = b.brand.toUpperCase() == selectedItem!.brand.toUpperCase() &&
                      b.name.toLowerCase() == selectedItem!.name.toLowerCase();
                  return sameCat || sameName;
                }).toList();

          Future<bool> saveCurrentBatch() async {
            if (selectedItem == null && editingBatch == null) return false;
            final service = ref.read(industrialBreadServiceProvider);
            final dvIso = formatIsoDate(dv);
            final targetName = selectedItem?.name ?? editingBatch!.name;
            final targetBrand = selectedItem?.brand ?? editingBatch!.brand;
            final targetBarcode = selectedItem?.barcode ?? editingBatch!.barcode;
            bool merge = false;

            if (editingBatch == null && selectedItem != null) {
              final dup = await service.findDuplicateActiveBatch(
                catalogId: selectedItem!.id,
                name: targetName,
                brand: targetBrand,
                expiryDateIso: dvIso,
              );
              if (dup != null && ctx.mounted) {
                final choice = await showDialog<String>(
                  context: ctx,
                  builder: (dCtx) => AlertDialog(
                    title: const Text('Lote com mesma DV já existe'),
                    content: Text(
                      'Já existe um lote de $targetName com DV ${fmt.format(dv)} (${dup.quantity} un).\nSomar +$qty un no lote existente?',
                    ),
                    actions: [
                      TextButton(onPressed: () => Navigator.pop(dCtx, 'cancel'), child: const Text('Cancelar')),
                      OutlinedButton(
                          onPressed: () => Navigator.pop(dCtx, 'separate'), child: const Text('Separado')),
                      FilledButton(onPressed: () => Navigator.pop(dCtx, 'merge'), child: const Text('Somar')),
                    ],
                  ),
                );
                if (choice == null || choice == 'cancel') return false;
                merge = choice == 'merge';
              }
            }

            await service.saveBatch(
              existingBatchId: editingBatch?.id,
              catalogItem: selectedItem,
              barcode: targetBarcode,
              name: targetName,
              brand: targetBrand,
              quantity: qty,
              expiryDateIso: dvIso,
              status: status,
              mergeIntoExistingSameDv: merge,
            );
            return true;
          }

          return Padding(
            padding: EdgeInsets.fromLTRB(16, 16, 16, MediaQuery.of(ctx).viewInsets.bottom + 16),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          editingBatch == null ? 'Novo Lote DV' : 'Editar Lote DV',
                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
                        ),
                      ),
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(visualDensity: VisualDensity.compact),
                        onPressed: triggerBarcodeScan,
                        icon: const Icon(Icons.qr_code_scanner, size: 17, color: AppColors.diaRed),
                        label: const Text('Escanear', style: TextStyle(fontSize: 12)),
                      ),
                      const SizedBox(width: 4),
                      TextButton.icon(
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
                              editingBatch = null;
                            });
                          }
                        },
                        icon: const Icon(Icons.add, size: 17),
                        label: const Text('Novo', style: TextStyle(fontSize: 12)),
                      ),
                    ],
                  ),
                  if (lastScannedEan != null) ...[
                    const SizedBox(height: 6),
                    AppStatusBadge(
                      label: 'EAN lido: $lastScannedEan',
                      color: AppColors.success,
                      backgroundColor: AppColors.successSoft,
                      fontSize: 11,
                    ),
                  ],
                  const SizedBox(height: 8),
                  if (localBrands.isEmpty)
                    const Text(
                      'Escaneie um código de barras ou toque em "+ Novo" para cadastrar o primeiro produto.',
                      style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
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
                              editingBatch = null;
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
                            setS(() {
                              selectedItem = brandItems.firstWhere((c) => c.id == id);
                              editingBatch = null;
                            });
                          },
                        ),
                      ),
                    ),
                  ],
                  if (existingShelfLots.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppColors.background,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                'Lotes ativos (${existingShelfLots.length})',
                                style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800),
                              ),
                              const Spacer(),
                              if (editingBatch != null)
                                InkWell(
                                  onTap: () => setS(() {
                                    editingBatch = null;
                                    qty = 1;
                                    dv = DateTime.now().add(const Duration(days: 7));
                                    status = kIndustrialStatusAtivo;
                                  }),
                                  child: const Text(
                                    '+ Novo Lote (outra DV)',
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.diaRed,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: existingShelfLots.map((lot) {
                              final isSelected = editingBatch?.id == lot.id;
                              final lotDv = fmt.format(parseIsoDate(lot.expiryDate));
                              return ChoiceChip(
                                visualDensity: VisualDensity.compact,
                                label: Text(
                                  'DV $lotDv (${lot.quantity} un.)${isSelected ? " • Editando" : ""}',
                                  style: const TextStyle(fontSize: 11.5),
                                ),
                                selected: isSelected,
                                onSelected: (_) => setS(() {
                                  if (isSelected) {
                                    editingBatch = null;
                                    qty = 1;
                                    dv = DateTime.now().add(const Duration(days: 7));
                                    status = kIndustrialStatusAtivo;
                                  } else {
                                    editingBatch = lot;
                                    qty = lot.quantity;
                                    dv = parseIsoDate(lot.expiryDate);
                                    status = lot.status;
                                  }
                                }),
                              );
                            }).toList(),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: Text('DV: ${fmt.format(dv)}',
                            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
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
                        child: Text('Quantidade:', style: TextStyle(fontWeight: FontWeight.w600)),
                      ),
                      AppThumbStepper(
                        value: qty,
                        min: 1,
                        label: selectedItem?.name ?? editingBatch?.name,
                        showQuickChips: true,
                        onChanged: (v) => setS(() => qty = v),
                      ),
                    ],
                  ),
                  if (editingBatch != null) ...[
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        ChoiceChip(
                          visualDensity: VisualDensity.compact,
                          label: const Text('Prateleira', style: TextStyle(fontSize: 12)),
                          selected: status == kIndustrialStatusAtivo,
                          onSelected: (_) => setS(() => status = kIndustrialStatusAtivo),
                        ),
                        ChoiceChip(
                          visualDensity: VisualDensity.compact,
                          label: const Text('Carrinho Desc.', style: TextStyle(fontSize: 12)),
                          selected: status == kIndustrialStatusCarrinho,
                          onSelected: (_) => setS(() => status = kIndustrialStatusCarrinho),
                        ),
                        ChoiceChip(
                          visualDensity: VisualDensity.compact,
                          label: const Text('Preço Reduzido', style: TextStyle(fontSize: 12)),
                          selected: status == kIndustrialStatusReduzido,
                          onSelected: (_) => setS(() => status = kIndustrialStatusReduzido),
                        ),
                        ChoiceChip(
                          visualDensity: VisualDensity.compact,
                          label: const Text('Vendido', style: TextStyle(fontSize: 12)),
                          selected: status == kIndustrialStatusVendido,
                          onSelected: (_) => setS(() => status = kIndustrialStatusVendido),
                        ),
                        ChoiceChip(
                          visualDensity: VisualDensity.compact,
                          label: const Text('Retirado', style: TextStyle(fontSize: 12)),
                          selected: status == kIndustrialStatusRetirado,
                          onSelected: (_) => setS(() => status = kIndustrialStatusRetirado),
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: SizedBox(
                          height: 46,
                          child: OutlinedButton.icon(
                            onPressed: (selectedItem != null || editingBatch != null)
                                ? () async {
                                    final ok = await saveCurrentBatch();
                                    if (ok && ctx.mounted) {
                                      scanNextAfterClose = true;
                                      Navigator.pop(ctx);
                                    }
                                  }
                                : null,
                            icon: const Icon(Icons.qr_code_scanner, size: 17),
                            label: const Text('Salvar e Próx.', style: TextStyle(fontSize: 12.5)),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: SizedBox(
                          height: 46,
                          child: FilledButton(
                            onPressed: (selectedItem != null || editingBatch != null)
                                ? () async {
                                    final ok = await saveCurrentBatch();
                                    if (ok && ctx.mounted) Navigator.pop(ctx);
                                  }
                                : null,
                            child: Text(editingBatch == null ? 'Salvar Lote' : 'Atualizar Lote'),
                          ),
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
    );

    if (scanNextAfterClose && mounted) {
      await _showBatchSheet(
        catalog: ref.read(industrialCatalogStreamProvider).valueOrNull ?? localCatalog,
        brands: ref.read(industrialBrandsProvider),
        autoScanOnOpen: true,
      );
    }
  }

  /// Registra uma perda exclusiva da seção de Pães Industriais
  Future<void> _showLogIndustrialPerdaSheet({
    IndustrialBread? fromBatch,
    required List<IndustrialCatalogItem> catalog,
    required List<String> brands,
  }) async {
    String selectedBrand = fromBatch?.brand.toUpperCase() ?? (brands.isNotEmpty ? brands.first : '');
    IndustrialCatalogItem? selectedItem;
    if (fromBatch == null && catalog.isNotEmpty) {
      final matches = catalog.where((c) => selectedBrand.isEmpty || c.brand.toUpperCase() == selectedBrand).toList();
      selectedItem = matches.isNotEmpty ? matches.first : catalog.first;
    }

    int qty = fromBatch?.quantity ?? 1;
    if (qty < 1) qty = 1;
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

          final hasName = fromBatch != null ||
              selectedItem != null ||
              customNameCtrl.text.trim().isNotEmpty;
          final needsNote = cause == 'Outro' && notesCtrl.text.trim().isEmpty;

          return Padding(
            padding: EdgeInsets.fromLTRB(16, 16, 16, MediaQuery.of(ctx).viewInsets.bottom + 16),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Registrar Perda — Pão Industrial',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
                  ),
                  const SizedBox(height: 10),
                  if (fromBatch != null) ...[
                    Text(
                      '${fromBatch.name} (${fromBatch.brand})',
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                    ),
                    Text(
                      'DV ${fmt.format(parseIsoDate(fromBatch.expiryDate))}',
                      style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                    ),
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
                        child: Text('Quantidade perdida:', style: TextStyle(fontWeight: FontWeight.w600)),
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
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    height: 46,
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
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget? _buildStageBadge(String status) {
    return switch (status) {
      kIndustrialStatusCarrinho => const AppStatusBadge(
          label: 'CARRINHO DESCONTO',
          color: AppColors.info,
          backgroundColor: AppColors.infoSoft,
          fontSize: 10.5,
        ),
      kIndustrialStatusReduzido => const AppStatusBadge(
          label: 'PREÇO REDUZIDO',
          color: AppColors.warning,
          backgroundColor: AppColors.warningSoft,
          fontSize: 10.5,
        ),
      kIndustrialStatusVendido => const AppStatusBadge(
          label: 'VENDIDO (0 PERDA)',
          color: AppColors.success,
          backgroundColor: AppColors.successSoft,
          fontSize: 10.5,
        ),
      kIndustrialStatusRetirado => const AppStatusBadge(
          label: 'RETIRADO / PERDA',
          color: AppColors.danger,
          backgroundColor: AppColors.dangerSoft,
          fontSize: 10.5,
        ),
      _ => null,
    };
  }

  @override
  Widget build(BuildContext context) {
    final breadsAsync = ref.watch(industrialBreadsStreamProvider);
    final catalogAsync = ref.watch(industrialCatalogStreamProvider);
    final perdaIndAsync = ref.watch(industrialPerdaStreamProvider);
    final brands = ref.watch(industrialBrandsProvider);
    final brFmt = DateFormat('dd/MM/yyyy');

    final allBreads = breadsAsync.valueOrNull ?? [];
    final cartCount = allBreads.where((b) => b.status == kIndustrialStatusCarrinho).length;
    final reducedCount = allBreads.where((b) => b.status == kIndustrialStatusReduzido).length;
    final soldCount = allBreads.where((b) => b.status == kIndustrialStatusVendido).length;

    final perdaDateIso = formatIsoDate(_perdaDate);
    final todayIso = formatIsoDate(DateTime.now());
    final allPerdaList = perdaIndAsync.valueOrNull ?? [];
    final dayPerdaList = allPerdaList.where((e) => e.loggedDate == perdaDateIso).toList();
    final dayLossUnits = dayPerdaList.fold<int>(0, (s, e) => s + e.quantity);

    final tabsWidget = TabBar(
      controller: _tabController,
      labelColor: widget.embedded ? AppColors.diaRed : Colors.white,
      unselectedLabelColor: widget.embedded ? AppColors.textSecondary : Colors.white70,
      indicatorColor: widget.embedded ? AppColors.diaRed : Colors.white,
      tabs: [
        const Tab(text: 'Prateleira'),
        Tab(text: 'Perda Ind. (${dayPerdaList.length})'),
        const Tab(text: 'Catálogo'),
      ],
    );

    final bodyContent = Column(
      children: [
        if (widget.embedded) ...[
          Container(
            color: AppColors.surface,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _exportingPdf ? null : _showNearExpiryReportSheet,
                    style: OutlinedButton.styleFrom(visualDensity: VisualDensity.compact),
                    icon: _exportingPdf
                        ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2))
                        : const Icon(Icons.picture_as_pdf_outlined, size: 16, color: AppColors.diaRed),
                    label: const Text('PDF Vencimento', style: TextStyle(fontSize: 12)),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () {
                      if (_tabController.index == 0) {
                        _showBatchSheet(catalog: catalogAsync.valueOrNull ?? [], brands: brands);
                      } else if (_tabController.index == 1) {
                        _showLogIndustrialPerdaSheet(
                          catalog: catalogAsync.valueOrNull ?? [],
                          brands: brands,
                        );
                      } else {
                        _showCatalogSheet(knownBrands: brands);
                      }
                    },
                    style: FilledButton.styleFrom(visualDensity: VisualDensity.compact),
                    icon: const Icon(Icons.add, size: 16),
                    label: const Text('Novo Registro', style: TextStyle(fontSize: 12)),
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
              // ABA 1: Prateleira & Fluxo de Desconto (4 etapas)
              breadsAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, _) => Center(child: Text('Erro: $e')),
                data: (all) {
                  final q = _searchCtrl.text.trim().toLowerCase();
                  final filtered = all.where((b) {
                    final days = _daysUntil(b.expiryDate);
                    if (_filter == 'ativos' && isIndustrialBatchClosed(b.status)) return false;
                    if (_filter == 'urgentes' && (isIndustrialBatchClosed(b.status) || days > 2)) return false;
                    if (_filter == 'carrinho' && b.status != kIndustrialStatusCarrinho) return false;
                    if (_filter == 'reduzidos' && b.status != kIndustrialStatusReduzido) return false;
                    if (_filter == 'vendidos' && b.status != kIndustrialStatusVendido) return false;
                    if (_filter == 'retirados' && b.status != kIndustrialStatusRetirado) return false;
                    if (_brandFilter != 'Todas' && b.brand.toUpperCase() != _brandFilter) return false;
                    if (q.isNotEmpty && !'${b.barcode} ${b.name} ${b.brand}'.toLowerCase().contains(q)) return false;
                    return true;
                  }).toList();

                  return Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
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
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          children: [
                            ChoiceChip(
                              visualDensity: VisualDensity.compact,
                              label: const Text('Prateleira', style: TextStyle(fontSize: 12)),
                              selected: _filter == 'ativos',
                              onSelected: (_) => setState(() => _filter = 'ativos'),
                            ),
                            const SizedBox(width: 6),
                            ChoiceChip(
                              visualDensity: VisualDensity.compact,
                              label: const Text('Urgentes ≤2d', style: TextStyle(fontSize: 12)),
                              selected: _filter == 'urgentes',
                              onSelected: (_) => setState(() => _filter = 'urgentes'),
                            ),
                            const SizedBox(width: 6),
                            ChoiceChip(
                              visualDensity: VisualDensity.compact,
                              label: Text('Carrinho ($cartCount)', style: const TextStyle(fontSize: 12)),
                              selected: _filter == 'carrinho',
                              onSelected: (_) => setState(() => _filter = 'carrinho'),
                            ),
                            const SizedBox(width: 6),
                            ChoiceChip(
                              visualDensity: VisualDensity.compact,
                              label: Text('Reduzido ($reducedCount)', style: const TextStyle(fontSize: 12)),
                              selected: _filter == 'reduzidos',
                              onSelected: (_) => setState(() => _filter = 'reduzidos'),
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
                            padding: const EdgeInsets.symmetric(horizontal: 12),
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
                                subtitle: 'Toque no scanner no topo ou em "+ Novo Registro" para cadastrar.',
                              )
                            : ListView.separated(
                                padding: const EdgeInsets.fromLTRB(12, 0, 12, 24),
                                itemCount: filtered.length,
                                separatorBuilder: (_, _) => const SizedBox(height: 8),
                                itemBuilder: (_, i) {
                                  final b = filtered[i];
                                  final days = _daysUntil(b.expiryDate);
                                  final isClosed = isIndustrialBatchClosed(b.status);
                                  final color = b.status == kIndustrialStatusVendido
                                      ? AppColors.success
                                      : days < 0
                                          ? AppColors.danger
                                          : days <= 2
                                              ? AppColors.warning
                                              : AppColors.success;
                                  final bg = b.status == kIndustrialStatusVendido
                                      ? AppColors.successSoft
                                      : days < 0
                                          ? AppColors.dangerSoft
                                          : days <= 2
                                              ? AppColors.warningSoft
                                              : AppColors.successSoft;
                                  final stageBadge = _buildStageBadge(b.status);

                                  return Card(
                                    child: Padding(
                                      padding: const EdgeInsets.all(12),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              Expanded(
                                                child: Text(b.name,
                                                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                                              ),
                                              AppStatusBadge(
                                                label: 'DV ${brFmt.format(parseIsoDate(b.expiryDate))}',
                                                color: color,
                                                backgroundColor: bg,
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 4),
                                          Wrap(
                                            spacing: 6,
                                            runSpacing: 4,
                                            crossAxisAlignment: WrapCrossAlignment.center,
                                            children: [
                                              Text(
                                                '${b.brand} • ${b.quantity} un.',
                                                style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                                              ),
                                              if (stageBadge != null) stageBadge,
                                            ],
                                          ),
                                          const SizedBox(height: 8),

                                          // Controles de quantidade + editar/excluir
                                          Row(
                                            children: [
                                              if (!isClosed) ...[
                                                IconButton(
                                                  visualDensity: VisualDensity.compact,
                                                  onPressed: b.quantity > 0
                                                      ? () {
                                                          HapticFeedback.lightImpact();
                                                          ref.read(industrialBreadServiceProvider).adjustQuantity(b, -1);
                                                        }
                                                      : null,
                                                  icon: const Icon(Icons.remove_circle_outline, size: 22),
                                                ),
                                                IconButton(
                                                  visualDensity: VisualDensity.compact,
                                                  onPressed: () {
                                                    HapticFeedback.lightImpact();
                                                    ref.read(industrialBreadServiceProvider).adjustQuantity(b, 1);
                                                  },
                                                  icon: const Icon(Icons.add_circle_outline, size: 22),
                                                ),
                                              ],
                                              IconButton(
                                                tooltip: 'Editar lote DV',
                                                visualDensity: VisualDensity.compact,
                                                onPressed: () => _showBatchSheet(
                                                  existingBatch: b,
                                                  catalog: catalogAsync.valueOrNull ?? [],
                                                  brands: brands,
                                                ),
                                                icon: const Icon(Icons.edit_outlined, size: 20, color: AppColors.info),
                                              ),
                                              IconButton(
                                                visualDensity: VisualDensity.compact,
                                                onPressed: () async {
                                                  final ok = await confirmDeleteDialog(
                                                    context,
                                                    title: 'Remover Lote?',
                                                    message:
                                                        'Remover ${b.name} (DV ${brFmt.format(parseIsoDate(b.expiryDate))})?',
                                                  );
                                                  if (ok) {
                                                    await ref.read(industrialBreadServiceProvider).deleteBread(b.id);
                                                  }
                                                },
                                                icon: const Icon(Icons.delete_outline,
                                                    size: 20, color: AppColors.danger),
                                              ),
                                            ],
                                          ),

                                          // Botões do fluxo de 4 etapas
                                          Wrap(
                                            spacing: 6,
                                            runSpacing: 6,
                                            children: [
                                              if (b.status == kIndustrialStatusAtivo) ...[
                                                OutlinedButton.icon(
                                                  style: OutlinedButton.styleFrom(
                                                    visualDensity: VisualDensity.compact,
                                                    padding: const EdgeInsets.symmetric(horizontal: 10),
                                                  ),
                                                  onPressed: () {
                                                    HapticFeedback.selectionClick();
                                                    ref
                                                        .read(industrialBreadServiceProvider)
                                                        .updateStatus(b, kIndustrialStatusCarrinho);
                                                  },
                                                  icon: const Icon(Icons.shopping_cart_outlined, size: 15),
                                                  label: const Text('Carrinho Desc.', style: TextStyle(fontSize: 12)),
                                                ),
                                                OutlinedButton(
                                                  style: OutlinedButton.styleFrom(
                                                    visualDensity: VisualDensity.compact,
                                                    padding: const EdgeInsets.symmetric(horizontal: 10),
                                                  ),
                                                  onPressed: () => ref
                                                      .read(industrialBreadServiceProvider)
                                                      .updateStatus(b, kIndustrialStatusReduzido),
                                                  child: const Text('Reduzir', style: TextStyle(fontSize: 12)),
                                                ),
                                                FilledButton(
                                                  style: FilledButton.styleFrom(
                                                    visualDensity: VisualDensity.compact,
                                                    padding: const EdgeInsets.symmetric(horizontal: 10),
                                                  ),
                                                  onPressed: () => _showFinalizeBatchSheet(b, initialMode: 1),
                                                  child: const Text('Perda', style: TextStyle(fontSize: 12)),
                                                ),
                                              ] else if (b.status == kIndustrialStatusCarrinho) ...[
                                                FilledButton(
                                                  style: FilledButton.styleFrom(
                                                    backgroundColor: AppColors.warning,
                                                    visualDensity: VisualDensity.compact,
                                                    padding: const EdgeInsets.symmetric(horizontal: 10),
                                                  ),
                                                  onPressed: () => ref
                                                      .read(industrialBreadServiceProvider)
                                                      .updateStatus(b, kIndustrialStatusReduzido),
                                                  child: const Text('Aplicar Desconto', style: TextStyle(fontSize: 12)),
                                                ),
                                                FilledButton(
                                                  style: FilledButton.styleFrom(
                                                    backgroundColor: AppColors.success,
                                                    visualDensity: VisualDensity.compact,
                                                    padding: const EdgeInsets.symmetric(horizontal: 10),
                                                  ),
                                                  onPressed: () => _markBatchSoldZeroLoss(b),
                                                  child: const Text('Vendido', style: TextStyle(fontSize: 12)),
                                                ),
                                                OutlinedButton(
                                                  style: OutlinedButton.styleFrom(
                                                    visualDensity: VisualDensity.compact,
                                                    padding: const EdgeInsets.symmetric(horizontal: 10),
                                                  ),
                                                  onPressed: () => _showFinalizeBatchSheet(b, initialMode: 1),
                                                  child: const Text('Perda', style: TextStyle(fontSize: 12)),
                                                ),
                                              ] else if (b.status == kIndustrialStatusReduzido) ...[
                                                FilledButton.icon(
                                                  style: FilledButton.styleFrom(
                                                    backgroundColor: AppColors.success,
                                                    visualDensity: VisualDensity.compact,
                                                    padding: const EdgeInsets.symmetric(horizontal: 10),
                                                  ),
                                                  onPressed: () => _markBatchSoldZeroLoss(b),
                                                  icon: const Icon(Icons.check, size: 15),
                                                  label: const Text('Vendido (0 perda)', style: TextStyle(fontSize: 12)),
                                                ),
                                                FilledButton(
                                                  style: FilledButton.styleFrom(
                                                    visualDensity: VisualDensity.compact,
                                                    padding: const EdgeInsets.symmetric(horizontal: 10),
                                                  ),
                                                  onPressed: () => _showFinalizeBatchSheet(
                                                    b,
                                                    initialMode: b.quantity > 1 ? 2 : 1,
                                                  ),
                                                  child: const Text('Encerrar / Perda', style: TextStyle(fontSize: 12)),
                                                ),
                                              ] else
                                                OutlinedButton.icon(
                                                  style: OutlinedButton.styleFrom(
                                                    visualDensity: VisualDensity.compact,
                                                    padding: const EdgeInsets.symmetric(horizontal: 10),
                                                  ),
                                                  onPressed: () => ref
                                                      .read(industrialBreadServiceProvider)
                                                      .updateStatus(b, kIndustrialStatusAtivo),
                                                  icon: const Icon(Icons.replay, size: 15),
                                                  label: const Text('Reativar', style: TextStyle(fontSize: 12)),
                                                ),
                                            ],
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
              ),

              // ABA 2: Perda Ind. — ESTRITAMENTE filtrada pela data selecionada no topo
              Column(
                children: [
                  Container(
                    color: AppColors.surface,
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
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
                        FilledButton.icon(
                          style: FilledButton.styleFrom(visualDensity: VisualDensity.compact),
                          onPressed: () => _showLogIndustrialPerdaSheet(
                            catalog: catalogAsync.valueOrNull ?? [],
                            brands: brands,
                          ),
                          icon: const Icon(Icons.delete_outline, size: 16),
                          label: const Text('Lançar', style: TextStyle(fontSize: 12)),
                        ),
                      ],
                    ),
                  ),
                  if (dayPerdaList.isNotEmpty)
                    Container(
                      width: double.infinity,
                      color: AppColors.dangerSoft,
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                      child: Text(
                        'Perdas Ind. em ${brFmt.format(_perdaDate)}: -$dayLossUnits un. (${dayPerdaList.length} reg.)',
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 12,
                          color: AppColors.danger,
                        ),
                      ),
                    ),
                  Expanded(
                    child: dayPerdaList.isEmpty
                        ? AppEmptyState(
                            icon: Icons.check_circle_outline,
                            title: 'Nenhuma perda industrial em ${brFmt.format(_perdaDate)}',
                            subtitle: 'Use as setas < > acima para consultar outros dias ou toque em "Lançar".',
                          )
                        : ListView.separated(
                            padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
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
                                  title: Text(
                                    p.name,
                                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
                                  ),
                                  subtitle: Text(
                                    subtitleText,
                                    style: const TextStyle(fontSize: 12),
                                  ),
                                  isThreeLine: metaParts.isNotEmpty,
                                  trailing: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        '-${p.quantity} un.',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w800,
                                          color: AppColors.danger,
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

              // ABA 3: Catálogo Permanente por Marca
              catalogAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, _) => Center(child: Text('Erro: $e')),
                data: (items) {
                  if (items.isEmpty) {
                    return AppEmptyState(
                      icon: Icons.category_outlined,
                      title: 'Catálogo vazio',
                      subtitle: 'Cadastre produtos industriais por marca para agilizar o controle de DV.',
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
                    padding: const EdgeInsets.fromLTRB(12, 12, 12, 24),
                    itemCount: sortedBrands.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (_, idx) {
                      final brand = sortedBrands[idx];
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
                              ...prods.map(
                                (c) => ListTile(
                                  dense: true,
                                  contentPadding: EdgeInsets.zero,
                                  title: Text(c.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                                  subtitle: Text(c.barcode.isNotEmpty ? 'EAN: ${c.barcode}' : 'Sem EAN cadastrado'),
                                  trailing: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      IconButton(
                                        tooltip: 'Novo Lote DV',
                                        visualDensity: VisualDensity.compact,
                                        onPressed: () => _showBatchSheet(
                                          preselected: c,
                                          catalog: items,
                                          brands: brands,
                                        ),
                                        icon: const Icon(Icons.add_circle_outline, color: AppColors.diaRed),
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
                                            await ref.read(industrialBreadServiceProvider).deleteCatalogItem(c.id);
                                          }
                                        },
                                        icon: const Icon(Icons.archive_outlined, color: AppColors.warning),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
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
            tooltip: 'Relatório PDF (Próximos do Vencimento)',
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
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.diaRed,
        foregroundColor: Colors.white,
        onPressed: () {
          if (_tabController.index == 0) {
            _showBatchSheet(catalog: catalogAsync.valueOrNull ?? [], brands: brands);
          } else if (_tabController.index == 1) {
            _showLogIndustrialPerdaSheet(
              catalog: catalogAsync.valueOrNull ?? [],
              brands: brands,
            );
          } else {
            _showCatalogSheet(knownBrands: brands);
          }
        },
        icon: const Icon(Icons.add),
        label: const Text('Novo'),
      ),
      body: bodyContent,
    );
  }
}