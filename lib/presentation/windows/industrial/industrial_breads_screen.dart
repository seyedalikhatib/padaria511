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
  final _catalogSearchCtrl = TextEditingController();

  String _statusFilter = 'ativos'; // ativos, reduzir, vencidos, retirados
  String _brandFilter = 'Todas';
  bool _sortByBrand = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchCtrl.dispose();
    _catalogSearchCtrl.dispose();
    super.dispose();
  }

  int _daysUntil(String iso) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return parseIsoDate(iso).difference(today).inDays;
  }

  /// Diálogo para criar ou editar um produto permanente no Catálogo Industrial
  Future<IndustrialCatalogItem?> _showCatalogItemDialog({
    IndustrialCatalogItem? existing,
    List<String> knownBrands = const [],
  }) async {
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final brandCtrl = TextEditingController(text: existing?.brand ?? '');
    final barcodeCtrl = TextEditingController(text: existing?.barcode ?? '');
    IndustrialCatalogItem? saved;

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          title: Text(existing == null ? 'Novo Produto Industrial (Catálogo)' : 'Editar Produto Industrial'),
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
                      runSpacing: 4,
                      children: knownBrands
                          .take(8)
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
                      labelText: 'Nome do Produto * (ex: Madeleine Tradicional)',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: barcodeCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Código de Barras EAN-13 (opcional)',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            OutlinedButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
            FilledButton(
              onPressed: (nameCtrl.text.trim().isNotEmpty && brandCtrl.text.trim().isNotEmpty)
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
          ],
        ),
      ),
    );
    return saved;
  }

  /// Diálogo para registrar um novo lote DV (seleção Marca -> Produto ou edição de lote existente)
  Future<void> _showBatchDialog({
    IndustrialBread? existingBatch,
    IndustrialCatalogItem? preselectedCatalog,
    required List<IndustrialCatalogItem> catalog,
    required List<String> brands,
  }) async {
    String selectedBrand = existingBatch?.brand.toUpperCase() ??
        preselectedCatalog?.brand.toUpperCase() ??
        (brands.isNotEmpty ? brands.first : '');
    IndustrialCatalogItem? selectedItem = preselectedCatalog;

    if (selectedItem == null && existingBatch != null) {
      for (final c in catalog) {
        if (c.id == existingBatch.catalogId ||
            (c.name.toLowerCase() == existingBatch.name.toLowerCase() &&
                c.brand.toUpperCase() == existingBatch.brand.toUpperCase())) {
          selectedItem = c;
          break;
        }
      }
    }

    final qtyCtrl = TextEditingController(text: '${existingBatch?.quantity ?? 1}');
    DateTime expiryDate = existingBatch != null
        ? parseIsoDate(existingBatch.expiryDate)
        : DateTime.now().add(const Duration(days: 7));
    String status = existingBatch?.status ?? kIndustrialStatusAtivo;
    final fmt = DateFormat('dd/MM/yyyy');

    // Lista mutável caso o usuário cadastre um produto novo inline
    final localCatalog = [...catalog];
    final localBrands = [...brands];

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
            title: Text(existingBatch == null ? 'Novo Lote na Prateleira (DV)' : 'Editar Lote DV'),
            content: SizedBox(
              width: 500,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // 1. Filtro de Marca + botão Novo Produto
                    Row(
                      children: [
                        const Expanded(
                          child: Text('1. Escolha a Marca e o Produto',
                              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                        ),
                        TextButton.icon(
                          onPressed: () async {
                            final created = await _showCatalogItemDialog(knownBrands: localBrands);
                            if (created != null) {
                              setD(() {
                                localCatalog.removeWhere((e) => e.id == created.id);
                                localCatalog.add(created);
                                if (created.brand.isNotEmpty && !localBrands.contains(created.brand)) {
                                  localBrands.add(created.brand);
                                  localBrands.sort();
                                }
                                selectedBrand = created.brand;
                                selectedItem = created;
                              });
                            }
                          },
                          icon: const Icon(Icons.add, size: 16),
                          label: const Text('Novo Produto'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    if (localBrands.isEmpty)
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.background,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: const Text(
                          'Nenhum produto no catálogo ainda. Clique em "+ Novo Produto" acima.',
                          style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
                        ),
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
                            items: localBrands
                                .map((b) => DropdownMenuItem(value: b, child: Text(b)))
                                .toList(),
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
                      const SizedBox(height: 10),
                      InputDecorator(
                        decoration: const InputDecoration(
                          labelText: 'Produto Cadastrado *',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            value: selectedItem?.id,
                            hint: const Text('Selecione um produto...'),
                            isExpanded: true,
                            items: brandItems
                                .map(
                                  (c) => DropdownMenuItem(
                                    value: c.id,
                                    child: Text(
                                      c.barcode.isNotEmpty ? '${c.name} (${c.barcode})' : c.name,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                )
                                .toList(),
                            onChanged: (id) {
                              if (id == null) return;
                              setD(() {
                                selectedItem = brandItems.firstWhere((c) => c.id == id);
                              });
                            },
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),

                    // 2. Data de Validade (DV) + Quantidade
                    const Text('2. Data de Validade (DV) e Quantidade',
                        style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                            decoration: BoxDecoration(
                              color: AppColors.background,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: AppColors.border),
                            ),
                            child: Text(
                              'DV: ${fmt.format(expiryDate)}',
                              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        OutlinedButton.icon(
                          onPressed: () async {
                            final picked = await showDatePicker(
                              context: ctx,
                              initialDate: expiryDate,
                              firstDate: DateTime.now().subtract(const Duration(days: 30)),
                              lastDate: DateTime.now().add(const Duration(days: 365)),
                              locale: const Locale('pt', 'BR'),
                            );
                            if (picked != null) setD(() => expiryDate = picked);
                          },
                          icon: const Icon(Icons.calendar_today, size: 16),
                          label: const Text('Escolher DV'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: qtyCtrl,
                      keyboardType: TextInputType.number,
                      onChanged: (_) => setD(() {}),
                      decoration: const InputDecoration(
                        labelText: 'Quantidade na Prateleira (unidades) *',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    if (existingBatch != null) ...[
                      const SizedBox(height: 12),
                      InputDecorator(
                        decoration: const InputDecoration(
                          labelText: 'Status do Lote',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            value: status,
                            isExpanded: true,
                            items: const [
                              DropdownMenuItem(value: kIndustrialStatusAtivo, child: Text('Ativo na Prateleira')),
                              DropdownMenuItem(value: kIndustrialStatusReduzido, child: Text('Preço Reduzido')),
                              DropdownMenuItem(value: kIndustrialStatusRetirado, child: Text('Retirado')),
                            ],
                            onChanged: (v) {
                              if (v != null) setD(() => status = v);
                            },
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            actions: [
              OutlinedButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
              FilledButton(
                onPressed: (selectedItem != null && qty > 0)
                    ? () async {
                        final service = ref.read(industrialBreadServiceProvider);
                        final dvIso = formatIsoDate(expiryDate);
                        bool mergeDuplicate = false;

                        if (existingBatch == null) {
                          final dup = await service.findDuplicateActiveBatch(
                            catalogId: selectedItem!.id,
                            name: selectedItem!.name,
                            brand: selectedItem!.brand,
                            expiryDateIso: dvIso,
                          );
                          if (dup != null && ctx.mounted) {
                            final choice = await showDialog<String>(
                              context: ctx,
                              builder: (dCtx) => AlertDialog(
                                title: const Text('Lote com mesma DV já existe'),
                                content: Text(
                                  'Já existe um lote ativo de ${selectedItem!.name} (${selectedItem!.brand}) '
                                  'com DV ${fmt.format(expiryDate)} (${dup.quantity} un).\n\n'
                                  'Deseja somar +$qty un no lote existente (total ${dup.quantity + qty} un) ou criar uma linha separada?',
                                ),
                                actions: [
                                  TextButton(
                                    onPressed: () => Navigator.pop(dCtx, 'cancel'),
                                    child: const Text('Cancelar'),
                                  ),
                                  OutlinedButton(
                                    onPressed: () => Navigator.pop(dCtx, 'separate'),
                                    child: const Text('Criar Separado'),
                                  ),
                                  FilledButton(
                                    onPressed: () => Navigator.pop(dCtx, 'merge'),
                                    child: const Text('Somar ao Existente'),
                                  ),
                                ],
                              ),
                            );
                            if (choice == null || choice == 'cancel') return;
                            mergeDuplicate = choice == 'merge';
                          }
                        }

                        await service.saveBatch(
                          existingBatchId: existingBatch?.id,
                          catalogItem: selectedItem,
                          barcode: selectedItem!.barcode,
                          name: selectedItem!.name,
                          brand: selectedItem!.brand,
                          quantity: qty,
                          expiryDateIso: dvIso,
                          status: status,
                          mergeIntoExistingSameDv: mergeDuplicate,
                        );
                        if (ctx.mounted) Navigator.pop(ctx);
                      }
                    : null,
                child: Text(existingBatch == null ? 'Registrar Lote' : 'Salvar Alterações'),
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
    final brands = ref.watch(industrialBrandsProvider);

    return Column(
      children: [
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
                icon: const Icon(Icons.shelves, size: 18),
                text: 'Prateleira & Lotes (${breadsAsync.valueOrNull?.where((b) => b.status != kIndustrialStatusRetirado).length ?? 0})',
              ),
              Tab(
                icon: const Icon(Icons.category_outlined, size: 18),
                text: 'Catálogo por Marca (${catalogAsync.valueOrNull?.length ?? 0})',
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Expanded(
          child: TabBarView(
            controller: _tabController,
            children: [
              _buildShelfTab(breadsAsync, catalogAsync.valueOrNull ?? [], brands),
              _buildCatalogTab(catalogAsync, breadsAsync.valueOrNull ?? [], brands),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildShelfTab(
    AsyncValue<List<IndustrialBread>> breadsAsync,
    List<IndustrialCatalogItem> catalog,
    List<String> brands,
  ) {
    final brFmt = DateFormat('dd/MM/yyyy');

    return breadsAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Erro: $e')),
      data: (all) {
        final ativosCount = all.where((b) => b.status != kIndustrialStatusRetirado).length;
        final reduzirCount =
            all.where((b) => b.status != kIndustrialStatusRetirado && _daysUntil(b.expiryDate) <= 2 && _daysUntil(b.expiryDate) >= 0).length;
        final vencidosCount =
            all.where((b) => b.status != kIndustrialStatusRetirado && _daysUntil(b.expiryDate) < 0).length;
        final retiradosCount = all.where((b) => b.status == kIndustrialStatusRetirado).length;

        final q = _searchCtrl.text.trim().toLowerCase();
        final filtered = all.where((b) {
          final days = _daysUntil(b.expiryDate);
          if (_statusFilter == 'ativos' && b.status == kIndustrialStatusRetirado) return false;
          if (_statusFilter == 'reduzir' && (b.status == kIndustrialStatusRetirado || days < 0 || days > 2)) {
            return false;
          }
          if (_statusFilter == 'vencidos' && (b.status == kIndustrialStatusRetirado || days >= 0)) return false;
          if (_statusFilter == 'retirados' && b.status != kIndustrialStatusRetirado) return false;
          if (_brandFilter != 'Todas' && b.brand.toUpperCase() != _brandFilter) return false;
          if (q.isNotEmpty && !'${b.barcode} ${b.name} ${b.brand}'.toLowerCase().contains(q)) return false;
          return true;
        }).toList();

        if (_sortByBrand) {
          filtered.sort((a, b) {
            final bc = a.brand.compareTo(b.brand);
            if (bc != 0) return bc;
            final nc = a.name.compareTo(b.name);
            if (nc != 0) return nc;
            return a.expiryDate.compareTo(b.expiryDate);
          });
        } else {
          filtered.sort((a, b) => a.expiryDate.compareTo(b.expiryDate));
        }

        return Column(
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              ChoiceChip(
                                label: Text('Prateleira ($ativosCount)'),
                                selected: _statusFilter == 'ativos',
                                onSelected: (_) => setState(() => _statusFilter = 'ativos'),
                              ),
                              ChoiceChip(
                                label: Text('Reduzir Preço ≤2d ($reduzirCount)'),
                                selected: _statusFilter == 'reduzir',
                                onSelected: (_) => setState(() => _statusFilter = 'reduzir'),
                              ),
                              ChoiceChip(
                                label: Text('Vencidos ($vencidosCount)'),
                                selected: _statusFilter == 'vencidos',
                                onSelected: (_) => setState(() => _statusFilter = 'vencidos'),
                              ),
                              ChoiceChip(
                                label: Text('Retirados ($retiradosCount)'),
                                selected: _statusFilter == 'retirados',
                                onSelected: (_) => setState(() => _statusFilter = 'retirados'),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        SizedBox(
                          width: 240,
                          child: AppSearchBar(
                            controller: _searchCtrl,
                            hintText: 'Buscar EAN, nome ou marca...',
                            onChanged: (_) => setState(() {}),
                          ),
                        ),
                        const SizedBox(width: 10),
                        FilledButton.icon(
                          onPressed: () => _showBatchDialog(catalog: catalog, brands: brands),
                          icon: const Icon(Icons.add, size: 18),
                          label: const Text('Novo Lote DV'),
                        ),
                      ],
                    ),
                    if (brands.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          const Text('Marca:', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                          const SizedBox(width: 8),
                          Expanded(
                            child: SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              child: Row(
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
                          ),
                          const SizedBox(width: 10),
                          OutlinedButton.icon(
                            onPressed: () => setState(() => _sortByBrand = !_sortByBrand),
                            icon: Icon(_sortByBrand ? Icons.sort_by_alpha : Icons.schedule, size: 16),
                            label: Text(_sortByBrand ? 'Ordem: Marca' : 'Ordem: Validade'),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: filtered.isEmpty
                  ? AppEmptyState(
                      icon: Icons.bakery_dining_outlined,
                      title: 'Nenhum lote encontrado neste filtro',
                      subtitle: 'Registre novos lotes selecionando a marca e o produto cadastrado.',
                      actionLabel: '+ Novo Lote DV',
                      onAction: () => _showBatchDialog(catalog: catalog, brands: brands),
                    )
                  : ListView.separated(
                      itemCount: filtered.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemBuilder: (_, i) {
                        final item = filtered[i];
                        final days = _daysUntil(item.expiryDate);
                        final Color dvColor = days < 0
                            ? AppColors.danger
                            : days <= 2
                                ? AppColors.warning
                                : AppColors.success;
                        final Color dvBg = days < 0
                            ? AppColors.dangerSoft
                            : days <= 2
                                ? AppColors.warningSoft
                                : AppColors.successSoft;
                        final dvLabel = days < 0
                            ? 'Vencido há ${days.abs()}d'
                            : days == 0
                                ? 'Vence HOJE'
                                : 'Vence em ${days}d';

                        return Card(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                            child: Row(
                              children: [
                                Container(
                                  width: 118,
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                                  decoration: BoxDecoration(
                                    color: dvBg,
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(color: dvColor.withValues(alpha: 0.4)),
                                  ),
                                  child: Column(
                                    children: [
                                      Text(
                                        brFmt.format(parseIsoDate(item.expiryDate)),
                                        style: TextStyle(
                                          fontWeight: FontWeight.w800,
                                          fontSize: 12.5,
                                          color: dvColor,
                                        ),
                                      ),
                                      Text(
                                        dvLabel,
                                        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: dvColor),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Flexible(
                                            child: Text(
                                              item.name,
                                              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5),
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                          if (item.status == kIndustrialStatusReduzido) ...[
                                            const SizedBox(width: 8),
                                            const AppStatusBadge(
                                              label: 'PREÇO REDUZIDO',
                                              color: AppColors.warning,
                                              backgroundColor: AppColors.warningSoft,
                                            ),
                                          ],
                                        ],
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        '${item.brand}${item.barcode.isNotEmpty ? " • EAN ${item.barcode}" : ""}',
                                        style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                                      ),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  visualDensity: VisualDensity.compact,
                                  onPressed: item.quantity > 0
                                      ? () => ref.read(industrialBreadServiceProvider).adjustQuantity(item, -1)
                                      : null,
                                  icon: const Icon(Icons.remove_circle_outline, size: 20),
                                ),
                                SizedBox(
                                  width: 48,
                                  child: Text(
                                    '${item.quantity} un',
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5),
                                  ),
                                ),
                                IconButton(
                                  visualDensity: VisualDensity.compact,
                                  onPressed: () => ref.read(industrialBreadServiceProvider).adjustQuantity(item, 1),
                                  icon: const Icon(Icons.add_circle_outline, size: 20),
                                ),
                                const SizedBox(width: 8),
                                if (item.status == kIndustrialStatusAtivo)
                                  OutlinedButton(
                                    onPressed: () => ref
                                        .read(industrialBreadServiceProvider)
                                        .updateStatus(item, kIndustrialStatusReduzido),
                                    child: const Text('Reduzir Preço'),
                                  ),
                                if (item.status != kIndustrialStatusRetirado) ...[
                                  const SizedBox(width: 6),
                                  FilledButton(
                                    onPressed: () => ref
                                        .read(industrialBreadServiceProvider)
                                        .updateStatus(item, kIndustrialStatusRetirado),
                                    child: const Text('Retirar'),
                                  ),
                                ] else
                                  OutlinedButton(
                                    onPressed: () => ref
                                        .read(industrialBreadServiceProvider)
                                        .updateStatus(item, kIndustrialStatusAtivo),
                                    child: const Text('Reativar'),
                                  ),
                                const SizedBox(width: 4),
                                IconButton(
                                  tooltip: 'Editar lote',
                                  onPressed: () => _showBatchDialog(
                                    existingBatch: item,
                                    catalog: catalog,
                                    brands: brands,
                                  ),
                                  icon: const Icon(Icons.edit_outlined, size: 18, color: AppColors.info),
                                ),
                                IconButton(
                                  tooltip: 'Excluir lote',
                                  onPressed: () async {
                                    final ok = await confirmDeleteDialog(
                                      context,
                                      title: 'Remover Lote?',
                                      message: 'Deseja remover o lote de ${item.name} (DV ${brFmt.format(parseIsoDate(item.expiryDate))})?',
                                    );
                                    if (ok) {
                                      await ref.read(industrialBreadServiceProvider).deleteBread(item.id);
                                    }
                                  },
                                  icon: const Icon(Icons.delete_outline, size: 18, color: AppColors.danger),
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

  Widget _buildCatalogTab(
    AsyncValue<List<IndustrialCatalogItem>> catalogAsync,
    List<IndustrialBread> allBreads,
    List<String> brands,
  ) {
    return catalogAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Erro: $e')),
      data: (items) {
        final q = _catalogSearchCtrl.text.trim().toLowerCase();
        final filtered = items.where((c) {
          if (q.isEmpty) return true;
          return '${c.brand} ${c.name} ${c.barcode}'.toLowerCase().contains(q);
        }).toList();

        // Agrupa por Marca
        final grouped = <String, List<IndustrialCatalogItem>>{};
        for (final c in filtered) {
          final key = c.brand.trim().isEmpty ? 'SEM MARCA' : c.brand.trim().toUpperCase();
          grouped.putIfAbsent(key, () => []).add(c);
        }
        final sortedBrands = grouped.keys.toList()..sort();

        return Column(
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    Expanded(
                      child: AppSearchBar(
                        controller: _catalogSearchCtrl,
                        hintText: 'Buscar produto ou marca no catálogo permanente...',
                        onChanged: (_) => setState(() {}),
                      ),
                    ),
                    const SizedBox(width: 12),
                    FilledButton.icon(
                      onPressed: () => _showCatalogItemDialog(knownBrands: brands),
                      icon: const Icon(Icons.add, size: 18),
                      label: const Text('Novo Produto no Catálogo'),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: sortedBrands.isEmpty
                  ? AppEmptyState(
                      icon: Icons.category_outlined,
                      title: 'Catálogo Industrial vazio',
                      subtitle: 'Cadastre marcas e produtos permanentes para registrar múltiplos lotes DV com rapidez.',
                      actionLabel: '+ Novo Produto no Catálogo',
                      onAction: () => _showCatalogItemDialog(knownBrands: brands),
                    )
                  : ListView.separated(
                      itemCount: sortedBrands.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 12),
                      itemBuilder: (_, idx) {
                        final brandName = sortedBrands[idx];
                        final brandProducts = grouped[brandName]!;
                        return Card(
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    AppStatusBadge(
                                      label: brandName,
                                      color: AppColors.diaRed,
                                      backgroundColor: AppColors.diaRedSoft,
                                      fontSize: 12,
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      '${brandProducts.length} produto(s)',
                                      style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                                    ),
                                  ],
                                ),
                                const Divider(height: 16),
                                ...brandProducts.map((cat) {
                                  final activeLots = allBreads
                                      .where((b) =>
                                          b.status != kIndustrialStatusRetirado &&
                                          (b.catalogId == cat.id ||
                                              (b.name.toLowerCase() == cat.name.toLowerCase() &&
                                                  b.brand.toUpperCase() == cat.brand.toUpperCase())))
                                      .toList();
                                  final totalUnits = activeLots.fold<int>(0, (s, b) => s + b.quantity);

                                  return ListTile(
                                    dense: true,
                                    contentPadding: EdgeInsets.zero,
                                    title: Text(cat.name, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5)),
                                    subtitle: Text(
                                      '${cat.barcode.isNotEmpty ? "EAN: ${cat.barcode}" : "Sem código de barras"} • '
                                      '${activeLots.length} lote(s) na prateleira ($totalUnits un)',
                                      style: const TextStyle(fontSize: 12),
                                    ),
                                    trailing: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        OutlinedButton.icon(
                                          onPressed: () => _showBatchDialog(
                                            preselectedCatalog: cat,
                                            catalog: items,
                                            brands: brands,
                                          ),
                                          icon: const Icon(Icons.add, size: 16),
                                          label: const Text('Lote DV'),
                                        ),
                                        const SizedBox(width: 6),
                                        IconButton(
                                          tooltip: 'Editar produto',
                                          onPressed: () =>
                                              _showCatalogItemDialog(existing: cat, knownBrands: brands),
                                          icon: const Icon(Icons.edit_outlined, size: 18, color: AppColors.info),
                                        ),
                                        IconButton(
                                          tooltip: 'Arquivar do catálogo',
                                          onPressed: () async {
                                            final ok = await confirmDeleteDialog(
                                              context,
                                              title: 'Arquivar Produto do Catálogo?',
                                              message: 'Deseja remover "${cat.name} (${cat.brand})" do catálogo ativo? Os lotes já registrados serão preservados.',
                                              confirmLabel: 'Arquivar',
                                            );
                                            if (ok) {
                                              await ref.read(industrialBreadServiceProvider).deleteCatalogItem(cat.id);
                                            }
                                          },
                                          icon: const Icon(Icons.delete_outline, size: 18, color: AppColors.danger),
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
    );
  }
}