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
  const AndroidIndustrialScreen({super.key});

  @override
  ConsumerState<AndroidIndustrialScreen> createState() => _AndroidIndustrialScreenState();
}

class _AndroidIndustrialScreenState extends ConsumerState<AndroidIndustrialScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  final _searchCtrl = TextEditingController();
  String _filter = 'ativos'; // ativos, urgentes, retirados
  String _brandFilter = 'Todas';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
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

  Future<IndustrialCatalogItem?> _showCatalogSheet({
    IndustrialCatalogItem? existing,
    required List<String> knownBrands,
  }) async {
    final brandCtrl = TextEditingController(text: existing?.brand ?? '');
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final barcodeCtrl = TextEditingController(text: existing?.barcode ?? '');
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

  Future<void> _showAddBatchSheet({
    IndustrialCatalogItem? preselected,
    required List<IndustrialCatalogItem> catalog,
    required List<String> brands,
  }) async {
    final localCatalog = [...catalog];
    final localBrands = [...brands];
    String selectedBrand = preselected?.brand.toUpperCase() ?? (localBrands.isNotEmpty ? localBrands.first : '');
    IndustrialCatalogItem? selectedItem = preselected;
    int qty = 1;
    DateTime dv = DateTime.now().add(const Duration(days: 7));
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

          return Padding(
            padding: EdgeInsets.fromLTRB(16, 16, 16, MediaQuery.of(ctx).viewInsets.bottom + 16),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: Text('Novo Lote DV', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                      ),
                      TextButton.icon(
                        onPressed: () async {
                          final created = await _showCatalogSheet(knownBrands: localBrands);
                          if (created != null) {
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
                        icon: const Icon(Icons.add, size: 17),
                        label: const Text('Novo Produto'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (localBrands.isEmpty)
                    const Text(
                      'Cadastre o primeiro produto tocando em "+ Novo Produto" acima.',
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
                              .map((c) => DropdownMenuItem(value: c.id, child: Text(c.name, overflow: TextOverflow.ellipsis)))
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
                        child: Text('DV: ${fmt.format(dv)}', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                      ),
                      OutlinedButton.icon(
                        onPressed: () async {
                          final picked = await showDatePicker(
                            context: ctx,
                            initialDate: dv,
                            firstDate: DateTime.now().subtract(const Duration(days: 15)),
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
                        label: selectedItem?.name,
                        showQuickChips: true,
                        onChanged: (v) => setS(() => qty = v),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    height: 46,
                    child: FilledButton(
                      onPressed: selectedItem != null
                          ? () async {
                              final service = ref.read(industrialBreadServiceProvider);
                              final dvIso = formatIsoDate(dv);
                              final dup = await service.findDuplicateActiveBatch(
                                catalogId: selectedItem!.id,
                                name: selectedItem!.name,
                                brand: selectedItem!.brand,
                                expiryDateIso: dvIso,
                              );
                              bool merge = false;
                              if (dup != null && ctx.mounted) {
                                final choice = await showDialog<String>(
                                  context: ctx,
                                  builder: (dCtx) => AlertDialog(
                                    title: const Text('Lote com mesma DV já existe'),
                                    content: Text(
                                      'Já existe um lote de ${selectedItem!.name} com DV ${fmt.format(dv)} (${dup.quantity} un).\nSomar +$qty un no lote existente?',
                                    ),
                                    actions: [
                                      TextButton(onPressed: () => Navigator.pop(dCtx, 'cancel'), child: const Text('Cancelar')),
                                      OutlinedButton(onPressed: () => Navigator.pop(dCtx, 'separate'), child: const Text('Separado')),
                                      FilledButton(onPressed: () => Navigator.pop(dCtx, 'merge'), child: const Text('Somar')),
                                    ],
                                  ),
                                );
                                if (choice == null || choice == 'cancel') return;
                                merge = choice == 'merge';
                              }

                              await service.saveBatch(
                                catalogItem: selectedItem,
                                barcode: selectedItem!.barcode,
                                name: selectedItem!.name,
                                brand: selectedItem!.brand,
                                quantity: qty,
                                expiryDateIso: dvIso,
                                mergeIntoExistingSameDv: merge,
                              );
                              if (ctx.mounted) Navigator.pop(ctx);
                            }
                          : null,
                      child: const Text('Salvar Lote'),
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
    final breadsAsync = ref.watch(industrialBreadsStreamProvider);
    final catalogAsync = ref.watch(industrialCatalogStreamProvider);
    final brands = ref.watch(industrialBrandsProvider);
    final brFmt = DateFormat('dd/MM/yyyy');

    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.diaRed,
        foregroundColor: Colors.white,
        title: const Text('Pães Industriais (DV)'),
        actions: [
          IconButton(
            tooltip: 'Escanear código de barras',
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const AndroidSmartScannerScreen()),
            ),
            icon: const Icon(Icons.qr_code_scanner),
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          indicatorColor: Colors.white,
          tabs: const [
            Tab(text: 'Prateleira (DV)'),
            Tab(text: 'Catálogo (Marcas)'),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.diaRed,
        foregroundColor: Colors.white,
        onPressed: () {
          if (_tabController.index == 0) {
            _showAddBatchSheet(catalog: catalogAsync.valueOrNull ?? [], brands: brands);
          } else {
            _showCatalogSheet(knownBrands: brands);
          }
        },
        icon: const Icon(Icons.add),
        label: const Text('Novo'),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          // Aba 1: Prateleira (DV)
          breadsAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => Center(child: Text('Erro: $e')),
            data: (all) {
              final q = _searchCtrl.text.trim().toLowerCase();
              final filtered = all.where((b) {
                final days = _daysUntil(b.expiryDate);
                if (_filter == 'ativos' && b.status == kIndustrialStatusRetirado) return false;
                if (_filter == 'urgentes' && (b.status == kIndustrialStatusRetirado || days > 2)) return false;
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
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Row(
                      children: [
                        ChoiceChip(
                          label: const Text('Prateleira'),
                          selected: _filter == 'ativos',
                          onSelected: (_) => setState(() => _filter = 'ativos'),
                        ),
                        const SizedBox(width: 6),
                        ChoiceChip(
                          label: const Text('Urgentes ≤2d'),
                          selected: _filter == 'urgentes',
                          onSelected: (_) => setState(() => _filter = 'urgentes'),
                        ),
                        const SizedBox(width: 6),
                        ChoiceChip(
                          label: const Text('Retirados'),
                          selected: _filter == 'retirados',
                          onSelected: (_) => setState(() => _filter = 'retirados'),
                        ),
                      ],
                    ),
                  ),
                  if (brands.isNotEmpty)
                    SizedBox(
                      height: 40,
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
                            subtitle: 'Toque no scanner no topo ou em "+ Novo" para registrar um lote.',
                          )
                        : ListView.separated(
                            padding: const EdgeInsets.fromLTRB(12, 0, 12, 84),
                            itemCount: filtered.length,
                            separatorBuilder: (_, _) => const SizedBox(height: 8),
                            itemBuilder: (_, i) {
                              final b = filtered[i];
                              final days = _daysUntil(b.expiryDate);
                              final color = days < 0
                                  ? AppColors.danger
                                  : days <= 2
                                      ? AppColors.warning
                                      : AppColors.success;
                              final bg = days < 0
                                  ? AppColors.dangerSoft
                                  : days <= 2
                                      ? AppColors.warningSoft
                                      : AppColors.successSoft;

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
                                      Text(
                                        '${b.brand} • ${b.quantity} un.${b.status == kIndustrialStatusReduzido ? " • PREÇO REDUZIDO" : ""}',
                                        style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                                      ),
                                      const SizedBox(height: 8),
                                      Row(
                                        children: [
                                          IconButton(
                                            onPressed: b.quantity > 0
                                                ? () {
                                                    HapticFeedback.lightImpact();
                                                    ref.read(industrialBreadServiceProvider).adjustQuantity(b, -1);
                                                  }
                                                : null,
                                            icon: const Icon(Icons.remove_circle_outline, size: 22),
                                          ),
                                          IconButton(
                                            onPressed: () {
                                              HapticFeedback.lightImpact();
                                              ref.read(industrialBreadServiceProvider).adjustQuantity(b, 1);
                                            },
                                            icon: const Icon(Icons.add_circle_outline, size: 22),
                                          ),
                                          const Spacer(),
                                          if (b.status == kIndustrialStatusAtivo)
                                            OutlinedButton(
                                              onPressed: () => ref
                                                  .read(industrialBreadServiceProvider)
                                                  .updateStatus(b, kIndustrialStatusReduzido),
                                              child: const Text('Reduzir'),
                                            ),
                                          const SizedBox(width: 6),
                                          if (b.status != kIndustrialStatusRetirado)
                                            FilledButton(
                                              onPressed: () => ref
                                                  .read(industrialBreadServiceProvider)
                                                  .updateStatus(b, kIndustrialStatusRetirado),
                                              child: const Text('Retirar'),
                                            )
                                          else
                                            OutlinedButton(
                                              onPressed: () => ref
                                                  .read(industrialBreadServiceProvider)
                                                  .updateStatus(b, kIndustrialStatusAtivo),
                                              child: const Text('Reativar'),
                                            ),
                                          IconButton(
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
                                            icon: const Icon(Icons.delete_outline, size: 20, color: AppColors.danger),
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

          // Aba 2: Catálogo Permanente por Marca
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
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 84),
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
                                    onPressed: () => _showAddBatchSheet(
                                      preselected: c,
                                      catalog: items,
                                      brands: brands,
                                    ),
                                    icon: const Icon(Icons.add_circle_outline, color: AppColors.diaRed),
                                  ),
                                  IconButton(
                                    tooltip: 'Editar / Escanear EAN',
                                    onPressed: () => _showCatalogSheet(existing: c, knownBrands: brands),
                                    icon: const Icon(Icons.edit_outlined, color: AppColors.info),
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
    );
  }
}