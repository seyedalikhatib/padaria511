import 'package:flutter/material.dart';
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
  String _statusFilter = 'ativos'; // ativos, urgentes, reduzidos, retirados
  String _brandFilter = 'Todas';
  String _sortBy = 'dv'; // dv, brand
  DateTime _perdaDate = DateTime.now();
  bool _exportingPdf = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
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

  Future<void> _showNearExpiryReportDialog() async {
    int selectedDays = 5;
    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          title: const Text('Relatório PDF — Próximos do Vencimento'),
          content: SizedBox(
            width: 440,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Gera um PDF pronto para impressão/compartilhamento com todos os lotes ativos vencidos e os que vencem dentro da janela selecionada:',
                  style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [3, 5, 7, 15].map((d) {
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
      final path =
          await ref.read(industrialBreadServiceProvider).exportNearExpiryPdfReport(maxDaysAhead: maxDaysAhead);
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

  Future<void> _retireAndPromptPerda(IndustrialBread batch) async {
    await ref.read(industrialBreadServiceProvider).updateStatus(batch, kIndustrialStatusRetirado);
    if (!mounted) return;

    final wantLog = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Registrar em Perda Ind.?'),
        content: Text(
          'Lote "${batch.name}" (${batch.quantity} un.) marcado como Retirado.\nDeseja lançar também na aba Perda Ind.?',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Agora não')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Registrar Perda Ind.')),
        ],
      ),
    );

    if (wantLog == true && mounted) {
      await _showLogIndustrialPerdaDialog(
        fromBatch: batch,
        catalog: ref.read(industrialCatalogStreamProvider).valueOrNull ?? [],
        brands: ref.read(industrialBrandsProvider),
      );
    }
  }

  Future<void> _showLogIndustrialPerdaDialog({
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
                      Text(
                        '${fromBatch.name} (${fromBatch.brand})',
                        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                      ),
                      Text(
                        'DV: ${fmt.format(parseIsoDate(fromBatch.expiryDate))}',
                        style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
                      ),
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

  Future<void> _showBatchDialog({
    IndustrialBread? existingBatch,
    IndustrialCatalogItem? preselectedCatalog,
    required List<IndustrialCatalogItem> catalog,
    required List<String> brands,
  }) async {
    final localCatalog = [...catalog];
    final localBrands = [...brands];
    IndustrialBread? editingBatch = existingBatch;

    IndustrialCatalogItem? initialItem = preselectedCatalog;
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
    final qtyCtrl = TextEditingController(text: '${editingBatch?.quantity ?? 1}');
    DateTime dv = editingBatch != null
        ? parseIsoDate(editingBatch.expiryDate)
        : DateTime.now().add(const Duration(days: 7));
    String status = editingBatch?.status ?? kIndustrialStatusAtivo;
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

          final allBreads = ref.read(industrialBreadsStreamProvider).valueOrNull ?? [];
          final existingShelfLots = selectedItem == null
              ? const <IndustrialBread>[]
              : allBreads.where((b) {
                  if (b.status == kIndustrialStatusRetirado) return false;
                  final sameCat = b.catalogId != null && b.catalogId == selectedItem!.id;
                  final sameName = b.brand.toUpperCase() == selectedItem!.brand.toUpperCase() &&
                      b.name.toLowerCase() == selectedItem!.name.toLowerCase();
                  return sameCat || sameName;
                }).toList();

          return AlertDialog(
            title: Text(editingBatch == null ? 'Novo Lote — Pão Industrial (DV)' : 'Editar Lote DV'),
            content: SizedBox(
              width: 500,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Selecione do Catálogo por Marca:',
                            style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                          ),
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
                                editingBatch = null;
                              });
                            }
                          },
                          icon: const Icon(Icons.add, size: 17),
                          label: const Text('Novo Produto'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    if (localBrands.isEmpty)
                      const Text(
                        'Cadastre o primeiro produto clicando em "+ Novo Produto" acima.',
                        style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
                      )
                    else ...[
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
                                editingBatch = null;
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
                              setD(() {
                                selectedItem = brandItems.firstWhere((c) => c.id == id);
                                editingBatch = null;
                              });
                            },
                          ),
                        ),
                      ),
                    ],
                    if (existingShelfLots.isNotEmpty) ...[
                      const SizedBox(height: 12),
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
                                  'Lotes na prateleira (${existingShelfLots.length})',
                                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                                ),
                                const Spacer(),
                                if (editingBatch != null)
                                  TextButton(
                                    style: TextButton.styleFrom(visualDensity: VisualDensity.compact),
                                    onPressed: () => setD(() {
                                      editingBatch = null;
                                      qtyCtrl.text = '1';
                                      dv = DateTime.now().add(const Duration(days: 7));
                                      status = kIndustrialStatusAtivo;
                                    }),
                                    child: const Text('+ Novo Lote (outra DV)'),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: existingShelfLots.map((lot) {
                                final isSelected = editingBatch?.id == lot.id;
                                return ChoiceChip(
                                  visualDensity: VisualDensity.compact,
                                  label: Text(
                                    'DV ${fmt.format(parseIsoDate(lot.expiryDate))} (${lot.quantity} un.)',
                                    style: const TextStyle(fontSize: 11.5),
                                  ),
                                  selected: isSelected,
                                  onSelected: (_) => setD(() {
                                    if (isSelected) {
                                      editingBatch = null;
                                      qtyCtrl.text = '1';
                                      dv = DateTime.now().add(const Duration(days: 7));
                                      status = kIndustrialStatusAtivo;
                                    } else {
                                      editingBatch = lot;
                                      qtyCtrl.text = '${lot.quantity}';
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
                          child: TextField(
                            controller: qtyCtrl,
                            keyboardType: TextInputType.number,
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
                    if (editingBatch != null) ...[
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        children: [
                          ChoiceChip(
                            label: const Text('Ativo'),
                            selected: status == kIndustrialStatusAtivo,
                            onSelected: (_) => setD(() => status = kIndustrialStatusAtivo),
                          ),
                          ChoiceChip(
                            label: const Text('Preço Reduzido'),
                            selected: status == kIndustrialStatusReduzido,
                            onSelected: (_) => setD(() => status = kIndustrialStatusReduzido),
                          ),
                          ChoiceChip(
                            label: const Text('Retirado'),
                            selected: status == kIndustrialStatusRetirado,
                            onSelected: (_) => setD(() => status = kIndustrialStatusRetirado),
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
                onPressed: ((selectedItem != null || editingBatch != null) && qty > 0)
                    ? () async {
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
                                  'Já existe um lote de $targetName com DV ${fmt.format(dv)} (${dup.quantity} un).\nDeseja somar +$qty un no lote existente?',
                                ),
                                actions: [
                                  TextButton(
                                      onPressed: () => Navigator.pop(dCtx, 'cancel'), child: const Text('Cancelar')),
                                  OutlinedButton(
                                      onPressed: () => Navigator.pop(dCtx, 'separate'),
                                      child: const Text('Criar Separado')),
                                  FilledButton(
                                      onPressed: () => Navigator.pop(dCtx, 'merge'),
                                      child: const Text('Somar no Lote')),
                                ],
                              ),
                            );
                            if (choice == null || choice == 'cancel') return;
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
                        if (ctx.mounted) Navigator.pop(ctx);
                      }
                    : null,
                icon: const Icon(Icons.save_outlined, size: 18),
                label: Text(editingBatch == null ? 'Salvar Lote' : 'Atualizar Lote'),
              ),
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final breadsAsync = ref.watch(industrialBreadsStreamProvider);
    final catalogAsync = ref.watch(industrialCatalogStreamProvider);
    final perdaIndAsync = ref.watch(industrialPerdaStreamProvider);
    final brands = ref.watch(industrialBrandsProvider);
    final brFmt = DateFormat('dd/MM/yyyy');

    final perdaDateIso = formatIsoDate(_perdaDate);
    final todayIso = formatIsoDate(DateTime.now());
    final allPerdaList = perdaIndAsync.valueOrNull ?? [];
    final dayPerdaList = allPerdaList.where((e) => e.loggedDate == perdaDateIso).toList();
    final dayLossUnits = dayPerdaList.fold<int>(0, (s, e) => s + e.quantity);

    return Column(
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
                    'Pães Industriais — Prateleira (DV), Perda Ind. & Catálogo',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: _exportingPdf ? null : _showNearExpiryReportDialog,
                  icon: _exportingPdf
                      ? const SizedBox(width: 15, height: 15, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.picture_as_pdf_outlined, size: 17, color: AppColors.diaRed),
                  label: const Text('Relatório PDF (Vencimento)'),
                ),
                const SizedBox(width: 8),
                OutlinedButton.icon(
                  onPressed: () => _showLogIndustrialPerdaDialog(
                    catalog: catalogAsync.valueOrNull ?? [],
                    brands: brands,
                  ),
                  icon: const Icon(Icons.delete_outline, size: 17, color: AppColors.danger),
                  label: const Text('Lançar Perda Ind.'),
                ),
                const SizedBox(width: 8),
                OutlinedButton.icon(
                  onPressed: () => _showCatalogDialog(knownBrands: brands),
                  icon: const Icon(Icons.category_outlined, size: 17),
                  label: const Text('Novo Produto'),
                ),
                const SizedBox(width: 8),
                FilledButton.icon(
                  onPressed: () => _showBatchDialog(
                    catalog: catalogAsync.valueOrNull ?? [],
                    brands: brands,
                  ),
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('Novo Lote DV'),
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
              Tab(
                text:
                    'Prateleira & Lotes (${breadsAsync.valueOrNull?.where((b) => b.status != kIndustrialStatusRetirado).length ?? 0})',
              ),
              Tab(text: 'Perda Ind. (${dayPerdaList.length})'),
              Tab(text: 'Catálogo por Marca (${catalogAsync.valueOrNull?.length ?? 0})'),
            ],
          ),
        ),
        const SizedBox(height: 12),

        Expanded(
          child: TabBarView(
            controller: _tabController,
            children: [
              // ABA 1: Prateleira & Lotes (DV)
              breadsAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, _) => Center(child: Text('Erro: $e')),
                data: (all) {
                  final q = _searchCtrl.text.trim().toLowerCase();
                  final filtered = all.where((b) {
                    final days = _daysUntil(b.expiryDate);
                    if (_statusFilter == 'ativos' && b.status == kIndustrialStatusRetirado) return false;
                    if (_statusFilter == 'urgentes' && (b.status == kIndustrialStatusRetirado || days > 2)) {
                      return false;
                    }
                    if (_statusFilter == 'reduzidos' && b.status != kIndustrialStatusReduzido) return false;
                    if (_statusFilter == 'retirados' && b.status != kIndustrialStatusRetirado) return false;
                    if (_brandFilter != 'Todas' && b.brand.toUpperCase() != _brandFilter) return false;
                    if (q.isNotEmpty && !'${b.barcode} ${b.name} ${b.brand}'.toLowerCase().contains(q)) return false;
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
                              hintText: 'Buscar por EAN-13, nome ou marca...',
                              onChanged: (_) => setState(() {}),
                            ),
                          ),
                          const SizedBox(width: 12),
                          SegmentedButton<String>(
                            segments: const [
                              ButtonSegment(value: 'dv', label: Text('Por Urgência (DV)')),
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
                            label: const Text('Prateleira'),
                            selected: _statusFilter == 'ativos',
                            onSelected: (_) => setState(() => _statusFilter = 'ativos'),
                          ),
                          ChoiceChip(
                            label: const Text('Urgentes (≤2d)'),
                            selected: _statusFilter == 'urgentes',
                            onSelected: (_) => setState(() => _statusFilter = 'urgentes'),
                          ),
                          ChoiceChip(
                            label: const Text('Preço Reduzido'),
                            selected: _statusFilter == 'reduzidos',
                            onSelected: (_) => setState(() => _statusFilter = 'reduzidos'),
                          ),
                          ChoiceChip(
                            label: const Text('Retirados'),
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
                                title: 'Nenhum lote encontrado neste filtro',
                                subtitle: 'Clique em "+ Novo Lote DV" para cadastrar.',
                              )
                            : ListView.separated(
                                itemCount: filtered.length,
                                separatorBuilder: (_, _) => const SizedBox(height: 8),
                                itemBuilder: (_, i) {
                                  final b = filtered[i];
                                  final days = _daysUntil(b.expiryDate);
                                  final (color, bg, label) = days < 0
                                      ? (AppColors.danger, AppColors.dangerSoft, 'VENCIDO (${days.abs()}d atrás)')
                                      : days == 0
                                          ? (AppColors.danger, AppColors.dangerSoft, 'VENCE HOJE')
                                          : days <= 2
                                              ? (AppColors.warning, AppColors.warningSoft, 'Vence em ${days}d')
                                              : (AppColors.success, AppColors.successSoft, 'OK (${days}d)');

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
                                                  runSpacing: 4,
                                                  crossAxisAlignment: WrapCrossAlignment.center,
                                                  children: [
                                                    AppStatusBadge(
                                                      label: 'DV ${brFmt.format(parseIsoDate(b.expiryDate))} • $label',
                                                      color: color,
                                                      backgroundColor: bg,
                                                    ),
                                                    if (b.brand.isNotEmpty)
                                                      AppStatusBadge(
                                                        label: b.brand,
                                                        color: AppColors.textSecondary,
                                                        backgroundColor: AppColors.background,
                                                      ),
                                                    if (b.status == kIndustrialStatusReduzido)
                                                      const AppStatusBadge(
                                                        label: 'PREÇO REDUZIDO',
                                                        color: AppColors.warning,
                                                        backgroundColor: AppColors.warningSoft,
                                                      ),
                                                  ],
                                                ),
                                                const SizedBox(height: 6),
                                                Text(
                                                  b.name,
                                                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                                                ),
                                                if (b.barcode.isNotEmpty)
                                                  Text(
                                                    'EAN: ${b.barcode}',
                                                    style: const TextStyle(
                                                      fontSize: 11.5,
                                                      fontFamily: 'Consolas',
                                                      color: AppColors.textSecondary,
                                                    ),
                                                  ),
                                              ],
                                            ),
                                          ),
                                          IconButton(
                                            tooltip: 'Diminuir 1',
                                            onPressed: b.quantity > 0
                                                ? () =>
                                                    ref.read(industrialBreadServiceProvider).adjustQuantity(b, -1)
                                                : null,
                                            icon: const Icon(Icons.remove_circle_outline),
                                          ),
                                          SizedBox(
                                            width: 44,
                                            child: Text(
                                              '${b.quantity} un',
                                              textAlign: TextAlign.center,
                                              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5),
                                            ),
                                          ),
                                          IconButton(
                                            tooltip: 'Adicionar 1',
                                            onPressed: () =>
                                                ref.read(industrialBreadServiceProvider).adjustQuantity(b, 1),
                                            icon: const Icon(Icons.add_circle_outline),
                                          ),
                                          const SizedBox(width: 8),
                                          if (b.status == kIndustrialStatusAtivo) ...[
                                            OutlinedButton(
                                              onPressed: () => ref
                                                  .read(industrialBreadServiceProvider)
                                                  .updateStatus(b, kIndustrialStatusReduzido),
                                              child: const Text('Preço Reduzido'),
                                            ),
                                            const SizedBox(width: 6),
                                          ],
                                          if (b.status != kIndustrialStatusRetirado)
                                            FilledButton(
                                              onPressed: () => _retireAndPromptPerda(b),
                                              child: const Text('Retirar'),
                                            )
                                          else
                                            OutlinedButton(
                                              onPressed: () => ref
                                                  .read(industrialBreadServiceProvider)
                                                  .updateStatus(b, kIndustrialStatusAtivo),
                                              child: const Text('Reativar'),
                                            ),
                                          const SizedBox(width: 4),
                                          IconButton(
                                            tooltip: 'Editar lote',
                                            onPressed: () => _showBatchDialog(
                                              existingBatch: b,
                                              catalog: catalogAsync.valueOrNull ?? [],
                                              brands: brands,
                                            ),
                                            icon: const Icon(Icons.edit_outlined, color: AppColors.info),
                                          ),
                                          IconButton(
                                            tooltip: 'Excluir lote',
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
                  );
                },
              ),

              // ABA 2: Perda Ind. — ESTRITAMENTE filtrada pela data selecionada acima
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
                            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                          ),
                          IconButton(
                            tooltip: 'Próximo dia',
                            onPressed: perdaDateIso == todayIso ? null : () => _shiftPerdaDate(1),
                            icon: const Icon(Icons.chevron_right),
                          ),
                          const SizedBox(width: 6),
                          OutlinedButton(
                            onPressed: _pickPerdaDate,
                            child: const Text('Alterar Data'),
                          ),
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
                            color: dayLossUnits > 0 ? AppColors.danger : AppColors.success,
                            backgroundColor:
                                dayLossUnits > 0 ? AppColors.dangerSoft : AppColors.successSoft,
                          ),
                          const SizedBox(width: 10),
                          FilledButton.icon(
                            onPressed: () => _showLogIndustrialPerdaDialog(
                              catalog: catalogAsync.valueOrNull ?? [],
                              brands: brands,
                            ),
                            icon: const Icon(Icons.add, size: 18),
                            label: const Text('Lançar Perda Ind.'),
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
                            subtitle: 'Altere a data acima (< >) para consultar outros dias ou lance uma perda.',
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
                                  title: Text(
                                    '${p.name}$brandTitle',
                                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
                                  ),
                                  subtitle: Text(
                                    '${p.cause}$dvStr$notesSuffix',
                                    style: const TextStyle(fontSize: 12),
                                  ),
                                  trailing: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        '-${p.quantity} un.',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w800,
                                          fontSize: 14,
                                          color: AppColors.danger,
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

              // ABA 3: Catálogo Permanente por Marca
              catalogAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, _) => Center(child: Text('Erro: $e')),
                data: (items) {
                  if (items.isEmpty) {
                    return AppEmptyState(
                      icon: Icons.category_outlined,
                      title: 'Catálogo industrial vazio',
                      subtitle: 'Cadastre produtos por marca para lançar lotes de DV com 1 clique.',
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

                  return ListView.separated(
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
                              ...prods.map(
                                (c) => ListTile(
                                  dense: true,
                                  contentPadding: EdgeInsets.zero,
                                  title: Text(c.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                                  subtitle: Text(
                                    c.barcode.isNotEmpty ? 'EAN: ${c.barcode}' : 'Sem EAN cadastrado',
                                    style: const TextStyle(fontSize: 12),
                                  ),
                                  trailing: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      FilledButton.icon(
                                        onPressed: () => _showBatchDialog(
                                          preselectedCatalog: c,
                                          catalog: items,
                                          brands: brands,
                                        ),
                                        icon: const Icon(Icons.add, size: 16),
                                        label: const Text('Lote DV'),
                                      ),
                                      const SizedBox(width: 6),
                                      IconButton(
                                        tooltip: 'Editar produto',
                                        onPressed: () => _showCatalogDialog(existing: c, knownBrands: brands),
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
  }
}