import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/database/app_database.dart';
import '../../../domain/services/inventory_service.dart';
import '../../../domain/services/production_service.dart';
import '../../shared/confirm_delete_dialog.dart';

class AndroidFornadaScreen extends ConsumerStatefulWidget {
  const AndroidFornadaScreen({super.key});

  @override
  ConsumerState<AndroidFornadaScreen> createState() => _AndroidFornadaScreenState();
}

class _AndroidFornadaScreenState extends ConsumerState<AndroidFornadaScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  DateTime _selectedDate = DateTime.now();
  String _selectedCategory = kProductCategories.first;
  String? _selectedSubCategory;
  final _searchCtrl = TextEditingController();

  bool _isPaoFrances(Product? p) => p?.category == 'Pães Franceses';

  String _fmtNum(double v) =>
      v == v.roundToDouble() ? v.toInt().toString() : v.toStringAsFixed(1).replaceAll('.', ',');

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

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: now.subtract(const Duration(days: 7)),
      lastDate: now,
      locale: const Locale('pt', 'BR'),
    );
    if (picked != null && mounted) setState(() => _selectedDate = picked);
  }

  Future<void> _showLogSheet(Product product, List<BakingSession> sessions) async {
    final isPF = _isPaoFrances(product);
    int packs = 1;
    int bandejas = isPF ? 1 : 0;
    String sessionMode = 'auto';
    final dateIso = formatIsoDate(_selectedDate);
    final timeFmt = DateFormat('HH:mm');

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final embUsed = packs * product.packagingFraction;
          return Padding(
            padding: EdgeInsets.fromLTRB(16, 16, 16, MediaQuery.of(ctx).viewInsets.bottom + 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${product.scaleCode} | ${product.name}',
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
                ),
                Text(
                  '${product.brand} • ${product.unitsPerPack} unid./pct',
                  style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Pacotes na Vitrine', style: TextStyle(fontWeight: FontWeight.w600)),
                    Row(
                      children: [
                        IconButton.outlined(
                          onPressed: packs > 1 ? () => setSheetState(() => packs--) : null,
                          icon: const Icon(Icons.remove),
                        ),
                        SizedBox(
                          width: 48,
                          child: Text(
                            '$packs',
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                          ),
                        ),
                        IconButton.outlined(
                          onPressed: () => setSheetState(() => packs++),
                          icon: const Icon(Icons.add),
                        ),
                      ],
                    ),
                  ],
                ),
                if (isPF) ...[
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Bandejas (máx. 4)', style: TextStyle(fontWeight: FontWeight.w600)),
                      Row(
                        children: [
                          IconButton.outlined(
                            onPressed: bandejas > 0 ? () => setSheetState(() => bandejas--) : null,
                            icon: const Icon(Icons.remove),
                          ),
                          SizedBox(
                            width: 48,
                            child: Text(
                              '$bandejas',
                              textAlign: TextAlign.center,
                              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                            ),
                          ),
                          IconButton.outlined(
                            onPressed: () => setSheetState(() => bandejas++),
                            icon: const Icon(Icons.add),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 12),
                InputDecorator(
                  decoration: const InputDecoration(
                    labelText: 'Sessão de Assamento (2h)',
                    border: OutlineInputBorder(),
                    isDense: true,
                    contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: sessionMode,
                      isExpanded: true,
                      items: [
                        const DropdownMenuItem(value: 'auto', child: Text('Automático (agrupa em 2h)')),
                        const DropdownMenuItem(value: 'new', child: Text('Iniciar nova fornada')),
                        ...sessions.map(
                          (s) => DropdownMenuItem(
                            value: s.id,
                            child: Text('Fornada #${s.sessionNumber} (${timeFmt.format(s.startedAt)})'),
                          ),
                        ),
                      ],
                      onChanged: (v) {
                        if (v != null) setSheetState(() => sessionMode = v);
                      },
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'Baixa automática: -${_fmtNum(embUsed)} ${kPackagingLabels[product.packagingType] ?? product.packagingType}',
                  style: const TextStyle(fontSize: 12, color: AppColors.info, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  height: 46,
                  child: FilledButton.icon(
                    onPressed: () async {
                      await ref.read(productionServiceProvider).logFornada(
                            product: product,
                            retailPacksQty: packs,
                            bandejasQty: isPF ? bandejas : 0,
                            entryDateIso: dateIso,
                            explicitSessionId:
                                (sessionMode != 'auto' && sessionMode != 'new') ? sessionMode : null,
                            forceNewSession: sessionMode == 'new',
                          );
                      if (ctx.mounted) Navigator.pop(ctx);
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Fornada: $packs pct de ${product.name}.'),
                            backgroundColor: AppColors.success,
                          ),
                        );
                      }
                    },
                    icon: const Icon(Icons.local_fire_department),
                    label: const Text('Registrar Fornada'),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _showEditSheet(FornadaEntry entry, Product? product) async {
    final isPF = _isPaoFrances(product);
    int packs = entry.retailPacksQty;
    int bandejas = entry.bandejasQty;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Padding(
          padding: EdgeInsets.fromLTRB(16, 16, 16, MediaQuery.of(ctx).viewInsets.bottom + 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Editar — ${product?.name ?? "Produto"}',
                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Pacotes', style: TextStyle(fontWeight: FontWeight.w600)),
                  Row(
                    children: [
                      IconButton.outlined(
                        onPressed: packs > 1 ? () => setSheetState(() => packs--) : null,
                        icon: const Icon(Icons.remove),
                      ),
                      SizedBox(
                        width: 48,
                        child: Text(
                          '$packs',
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                        ),
                      ),
                      IconButton.outlined(
                        onPressed: () => setSheetState(() => packs++),
                        icon: const Icon(Icons.add),
                      ),
                    ],
                  ),
                ],
              ),
              if (isPF) ...[
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Bandejas', style: TextStyle(fontWeight: FontWeight.w600)),
                    Row(
                      children: [
                        IconButton.outlined(
                          onPressed: bandejas > 0 ? () => setSheetState(() => bandejas--) : null,
                          icon: const Icon(Icons.remove),
                        ),
                        SizedBox(
                          width: 48,
                          child: Text(
                            '$bandejas',
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                          ),
                        ),
                        IconButton.outlined(
                          onPressed: () => setSheetState(() => bandejas++),
                          icon: const Icon(Icons.add),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                height: 46,
                child: FilledButton(
                  onPressed: () async {
                    await ref.read(productionServiceProvider).updateFornadaEntry(
                          entry: entry,
                          product: product,
                          newRetailPacksQty: packs,
                          newBandejasQty: isPF ? bandejas : 0,
                        );
                    if (ctx.mounted) Navigator.pop(ctx);
                  },
                  child: const Text('Salvar Alteração'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final dateIso = formatIsoDate(_selectedDate);
    final productsAsync = ref.watch(productsStreamProvider);
    final sessionsAsync = ref.watch(sessionsByDateProvider(dateIso));
    final entriesAsync = ref.watch(fornadaByDateProvider(dateIso));
    final entries = entriesAsync.valueOrNull ?? [];
    final totalPacks = entries.fold<int>(0, (s, e) => s + e.retailPacksQty);

    return Column(
      children: [
        Container(
          color: AppColors.surface,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            children: [
              const Icon(Icons.calendar_today_outlined, size: 17, color: AppColors.diaRed),
              const SizedBox(width: 8),
              Text(
                DateFormat('dd/MM/yyyy (EEE)', 'pt_BR').format(_selectedDate),
                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
              ),
              const SizedBox(width: 8),
              OutlinedButton(
                onPressed: _pickDate,
                style: OutlinedButton.styleFrom(visualDensity: VisualDensity.compact),
                child: const Text('Data'),
              ),
              const Spacer(),
              Text(
                '$totalPacks pct',
                style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.diaRed),
              ),
            ],
          ),
        ),
        Container(
          color: AppColors.surface,
          child: TabBar(
            controller: _tabController,
            labelColor: AppColors.diaRed,
            indicatorColor: AppColors.diaRed,
            tabs: [
              const Tab(text: 'Lançar Fornada'),
              Tab(text: 'Sessões (${entries.length})'),
            ],
          ),
        ),
        Expanded(
          child: TabBarView(
            controller: _tabController,
            children: [
              productsAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, _) => Center(child: Text('Erro: $e')),
                data: (allProducts) {
                  final active = allProducts.where((p) => p.isActive).toList();
                  final query = _searchCtrl.text.trim().toLowerCase();
                  final subCats = active
                      .where((p) => p.category == _selectedCategory && p.subCategory.isNotEmpty)
                      .map((p) => p.subCategory)
                      .toSet()
                      .toList()
                    ..sort();
                  if (_selectedSubCategory != null && !subCats.contains(_selectedSubCategory)) {
                    _selectedSubCategory = null;
                  }
                  final filtered = active.where((p) {
                    if (query.isNotEmpty) {
                      return '${p.scaleCode} ${p.name} ${p.brand}'.toLowerCase().contains(query);
                    }
                    if (p.category != _selectedCategory) return false;
                    if (_selectedSubCategory != null && p.subCategory != _selectedSubCategory) return false;
                    return true;
                  }).toList();
                  final sessions = sessionsAsync.valueOrNull ?? [];

                  return Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
                        child: TextField(
                          controller: _searchCtrl,
                          onChanged: (_) => setState(() {}),
                          decoration: const InputDecoration(
                            hintText: 'Buscar código, nome ou marca...',
                            prefixIcon: Icon(Icons.search, size: 20),
                            border: OutlineInputBorder(),
                            isDense: true,
                          ),
                        ),
                      ),
                      if (query.isEmpty) ...[
                        SizedBox(
                          height: 40,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            itemCount: kProductCategories.length,
                            separatorBuilder: (context, index) => const SizedBox(width: 6),
                            itemBuilder: (context, index) {
                              final cat = kProductCategories[index];
                              return ChoiceChip(
                                label: Text(cat, style: const TextStyle(fontSize: 12)),
                                selected: _selectedCategory == cat,
                                onSelected: (_) => setState(() {
                                  _selectedCategory = cat;
                                  _selectedSubCategory = null;
                                }),
                              );
                            },
                          ),
                        ),
                        if (subCats.length > 1)
                          SizedBox(
                            height: 38,
                            child: ListView(
                              scrollDirection: Axis.horizontal,
                              padding: const EdgeInsets.symmetric(horizontal: 12),
                              children: [
                                FilterChip(
                                  label: const Text('Todas', style: TextStyle(fontSize: 11.5)),
                                  selected: _selectedSubCategory == null,
                                  onSelected: (_) => setState(() => _selectedSubCategory = null),
                                ),
                                ...subCats.map(
                                  (sub) => Padding(
                                    padding: const EdgeInsets.only(left: 6),
                                    child: FilterChip(
                                      label: Text(sub, style: const TextStyle(fontSize: 11.5)),
                                      selected: _selectedSubCategory == sub,
                                      onSelected: (_) => setState(() => _selectedSubCategory = sub),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                      const Divider(height: 10),
                      Expanded(
                        child: ListView.separated(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                          itemCount: filtered.length,
                          separatorBuilder: (context, index) => const Divider(height: 1),
                          itemBuilder: (context, index) {
                            final prod = filtered[index];
                            return ListTile(
                              dense: true,
                              contentPadding: EdgeInsets.zero,
                              title: Text(
                                '${prod.scaleCode} | ${prod.name}',
                                style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5),
                              ),
                              subtitle: Text(prod.brand, style: const TextStyle(fontSize: 12)),
                              trailing: FilledButton(
                                onPressed: () => _showLogSheet(prod, sessions),
                                child: const Text('+'),
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  );
                },
              ),
              sessionsAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, _) => Center(child: Text('Erro: $e')),
                data: (sessions) {
                  final products = productsAsync.valueOrNull ?? [];
                  final prodMap = {for (final p in products) p.id: p};
                  final timeFmt = DateFormat('HH:mm');

                  if (sessions.isEmpty || entries.isEmpty) {
                    return const Center(
                      child: Text(
                        'Nenhuma fornada registrada nesta data.',
                        style: TextStyle(color: AppColors.textSecondary),
                      ),
                    );
                  }

                  return ListView.separated(
                    padding: const EdgeInsets.all(12),
                    itemCount: sessions.length,
                    separatorBuilder: (context, index) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final s = sessions[index];
                      final sEntries = entries.where((e) => e.sessionId == s.id).toList();
                      if (sEntries.isEmpty) return const SizedBox.shrink();
                      final bSum = sEntries.fold<int>(0, (sum, e) => sum + e.bandejasQty);

                      return Card(
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Text(
                                    'Fornada #${s.sessionNumber} • ${timeFmt.format(s.startedAt)}',
                                    style: const TextStyle(fontWeight: FontWeight.w700),
                                  ),
                                  const Spacer(),
                                  if (bSum > 0)
                                    Text(
                                      '$bSum/4 band.',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 12,
                                        color: bSum > 4 ? AppColors.warning : AppColors.info,
                                      ),
                                    ),
                                ],
                              ),
                              const Divider(height: 14),
                              ...sEntries.map((entry) {
                                final prod = prodMap[entry.productId];
                                final showB = _isPaoFrances(prod) && entry.bandejasQty > 0;
                                return Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        '${prod?.scaleCode ?? ""} ${prod?.name ?? "Produto"}',
                                        style: const TextStyle(fontSize: 13),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    Text(
                                      '${entry.retailPacksQty} pct${showB ? " (${entry.bandejasQty}b)" : ""}',
                                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5),
                                    ),
                                    IconButton(
                                      visualDensity: VisualDensity.compact,
                                      onPressed: () => _showEditSheet(entry, prod),
                                      icon: const Icon(Icons.edit_outlined, size: 18, color: AppColors.info),
                                    ),
                                    IconButton(
                                      visualDensity: VisualDensity.compact,
                                      onPressed: () async {
                                        final ok = await confirmDeleteDialog(
                                          context,
                                          title: 'Remover Fornada?',
                                          message:
                                              'Deseja remover ${entry.retailPacksQty} pct de ${prod?.name ?? "Produto"}? A embalagem será estornada.',
                                        );
                                        if (ok) {
                                          await ref
                                              .read(productionServiceProvider)
                                              .deleteFornadaEntry(entry, prod);
                                        }
                                      },
                                      icon: const Icon(Icons.delete_outline, size: 18, color: AppColors.danger),
                                    ),
                                  ],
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
  }
}