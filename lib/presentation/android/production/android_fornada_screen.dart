import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/database/app_database.dart';
import '../../../domain/services/inventory_service.dart';
import '../../../domain/services/production_service.dart';
import '../../shared/confirm_delete_dialog.dart';
import '../../shared/ui_kit.dart';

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

  String _stickyPromoForProduct(String productId, List<FornadaEntry> dayEntries) {
    for (final e in dayEntries) {
      if (e.productId == productId && e.promoType != kPromoNormal) {
        return e.promoType;
      }
    }
    return kPromoNormal;
  }

  Future<void> _showLogSheet(
    Product product,
    List<BakingSession> sessions,
    List<FornadaEntry> dayEntries,
  ) async {
    final isPF = _isPaoFrances(product);
    int packs = 1;
    int bandejas = isPF ? 1 : 0;
    final dateIso = formatIsoDate(_selectedDate);
    String sessionMode = 'auto';
    String promoType = _stickyPromoForProduct(product.id, dayEntries);
    String shiftTag = defaultShiftTagForDate(dateIso);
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
            child: SingleChildScrollView(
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
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Padding(
                        padding: EdgeInsets.only(top: 10),
                        child: Text('Pacotes na Vitrine', style: TextStyle(fontWeight: FontWeight.w600)),
                      ),
                      AppThumbStepper(
                        value: packs,
                        min: 1,
                        label: product.name,
                        showQuickChips: true,
                        onChanged: (v) => setSheetState(() => packs = v),
                      ),
                    ],
                  ),
                  if (isPF) ...[
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Bandejas (máx. 4)', style: TextStyle(fontWeight: FontWeight.w600)),
                        AppThumbStepper(
                          value: bandejas,
                          min: 0,
                          max: 4,
                          label: 'Bandejas',
                          onChanged: (v) => setSheetState(() => bandejas = v),
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 14),

                  // Condição / Promoção (4 vias)
                  const Text('Condição / Promoção', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: kPromoLabels.entries.map((e) {
                      return ChoiceChip(
                        visualDensity: VisualDensity.compact,
                        label: Text(e.value, style: const TextStyle(fontSize: 12)),
                        selected: promoType == e.key,
                        onSelected: (_) => setSheetState(() => promoType = e.key),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 12),

                  // Turno (Manhã vs Tarde/Noite)
                  const Text('Turno da Fornada', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    children: kShiftLabels.entries.map((e) {
                      return ChoiceChip(
                        visualDensity: VisualDensity.compact,
                        label: Text(e.value, style: const TextStyle(fontSize: 12)),
                        selected: shiftTag == e.key,
                        onSelected: (_) => setSheetState(() => shiftTag = e.key),
                      );
                    }).toList(),
                  ),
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
                              promoType: promoType,
                              shiftTag: shiftTag,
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
    String promoType = kPromoLabels.containsKey(entry.promoType) ? entry.promoType : kPromoNormal;
    String shiftTag = kShiftLabels.containsKey(entry.shiftTag) ? entry.shiftTag : kShiftManha;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Padding(
          padding: EdgeInsets.fromLTRB(16, 16, 16, MediaQuery.of(ctx).viewInsets.bottom + 16),
          child: SingleChildScrollView(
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
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(top: 10),
                      child: Text('Pacotes', style: TextStyle(fontWeight: FontWeight.w600)),
                    ),
                    AppThumbStepper(
                      value: packs,
                      min: 1,
                      label: product?.name,
                      showQuickChips: true,
                      onChanged: (v) => setSheetState(() => packs = v),
                    ),
                  ],
                ),
                if (isPF) ...[
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Bandejas', style: TextStyle(fontWeight: FontWeight.w600)),
                      AppThumbStepper(
                        value: bandejas,
                        min: 0,
                        max: 4,
                        label: 'Bandejas',
                        onChanged: (v) => setSheetState(() => bandejas = v),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 12),
                const Text('Condição / Promoção', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: kPromoLabels.entries.map((e) {
                    return ChoiceChip(
                      visualDensity: VisualDensity.compact,
                      label: Text(e.value, style: const TextStyle(fontSize: 12)),
                      selected: promoType == e.key,
                      onSelected: (_) => setSheetState(() => promoType = e.key),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 12),
                const Text('Turno', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  children: kShiftLabels.entries.map((e) {
                    return ChoiceChip(
                      visualDensity: VisualDensity.compact,
                      label: Text(e.value, style: const TextStyle(fontSize: 12)),
                      selected: shiftTag == e.key,
                      onSelected: (_) => setSheetState(() => shiftTag = e.key),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 16),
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
                            newPromoType: promoType,
                            newShiftTag: shiftTag,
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
      ),
    );
  }

  Widget? _buildPromoBadge(String promoType) {
    if (promoType == kPromoNormal) return null;
    final label = kPromoLabels[promoType] ?? promoType;
    final (color, bg) = switch (promoType) {
      kPromoEmpresa => (AppColors.diaRed, AppColors.diaRedSoft),
      kPromoDescontoLoja => (AppColors.warning, AppColors.warningSoft),
      kPromoDescontoTarde => (AppColors.info, AppColors.infoSoft),
      _ => (AppColors.info, AppColors.infoSoft),
    };
    return AppStatusBadge(label: label, color: color, backgroundColor: bg, fontSize: 10.5);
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
        // Barra de data compacta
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
              // Aba 1: Seleção de Produtos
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
                        child: AppSearchBar(
                          controller: _searchCtrl,
                          hintText: 'Buscar código, nome ou marca...',
                          onChanged: (_) => setState(() {}),
                        ),
                      ),
                      if (query.isEmpty) ...[
                        SizedBox(
                          height: 40,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            itemCount: kProductCategories.length,
                            separatorBuilder: (_, _) => const SizedBox(width: 6),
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
                          separatorBuilder: (_, _) => const Divider(height: 1),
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
                                onPressed: () => _showLogSheet(prod, sessions, entries),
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

              // Aba 2: Sessões Registradas no Dia
              sessionsAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, _) => Center(child: Text('Erro: $e')),
                data: (sessions) {
                  final products = productsAsync.valueOrNull ?? [];
                  final prodMap = {for (final p in products) p.id: p};
                  final timeFmt = DateFormat('HH:mm');

                  if (sessions.isEmpty || entries.isEmpty) {
                    return const AppEmptyState(
                      icon: Icons.local_fire_department_outlined,
                      title: 'Nenhuma fornada registrada nesta data',
                    );
                  }

                  return ListView.separated(
                    padding: const EdgeInsets.all(12),
                    itemCount: sessions.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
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
                                final promoBadge = _buildPromoBadge(entry.promoType);
                                final isTarde = entry.shiftTag == kShiftTardeNoite;

                                return Padding(
                                  padding: const EdgeInsets.symmetric(vertical: 3),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Expanded(
                                            child: Text(
                                              '${prod?.scaleCode ?? ""} ${prod?.name ?? "Produto"}',
                                              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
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
                                                    'Remover ${entry.retailPacksQty} pct de ${prod?.name ?? "Produto"}?',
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
                                      ),
                                      if (promoBadge != null || isTarde) ...[
                                        const SizedBox(height: 2),
                                        Wrap(
                                          spacing: 6,
                                          children: [
                                            if (promoBadge != null) promoBadge,
                                            if (isTarde)
                                              const AppStatusBadge(
                                                label: 'Tarde/Noite',
                                                color: AppColors.textSecondary,
                                                backgroundColor: AppColors.background,
                                                fontSize: 10.5,
                                              ),
                                          ],
                                        ),
                                      ],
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
  }
}