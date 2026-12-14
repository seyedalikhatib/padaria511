import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/database/app_database.dart';
import '../../../domain/services/inventory_service.dart';
import '../../../domain/services/production_service.dart';
import '../../shared/confirm_delete_dialog.dart';
import '../../shared/ui_kit.dart';

class AndroidPerdaScreen extends ConsumerStatefulWidget {
  const AndroidPerdaScreen({super.key});

  @override
  ConsumerState<AndroidPerdaScreen> createState() => _AndroidPerdaScreenState();
}

class _AndroidPerdaScreenState extends ConsumerState<AndroidPerdaScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  DateTime _selectedDate = DateTime.now();
  String _batchMode = 'vencendo'; // 'vencendo' | 'do_dia'
  bool _showAllOverride = false;
  String _categoryFilter = 'Todas';
  final _searchCtrl = TextEditingController();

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

  void _shiftDate(int deltaDays) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final next = DateTime(_selectedDate.year, _selectedDate.month, _selectedDate.day)
        .add(Duration(days: deltaDays));
    if (next.isAfter(today)) return;
    setState(() => _selectedDate = next);
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: now.subtract(const Duration(days: 30)),
      lastDate: now,
      locale: const Locale('pt', 'BR'),
    );
    if (picked != null && mounted) setState(() => _selectedDate = picked);
  }

  List<EligiblePerdaBatch> _buildEligibleBatches({
    required List<Product> products,
    required List<FornadaEntry> allFornadas,
    required List<PerdaEntry> allPerdas,
    required DateTime selectedDate,
    required String mode,
  }) {
    final prodMap = {for (final p in products) p.id: p};
    final targetDay = DateTime(selectedDate.year, selectedDate.month, selectedDate.day);
    final selectedIso = formatIsoDate(targetDay);

    final fornadaByKey = <String, int>{};
    for (final f in allFornadas) {
      final prod = prodMap[f.productId];
      if (prod == null || !prod.isActive) continue;

      if (mode == 'do_dia') {
        if (f.entryDate != selectedIso) continue;
      } else {
        final shelfDays = (prod.shelfLifeHours / 24).round().clamp(1, 7);
        final expectedOriginIso = formatIsoDate(targetDay.subtract(Duration(days: shelfDays)));
        if (f.entryDate != expectedOriginIso) continue;
      }

      final key = '${f.productId}|${f.entryDate}';
      fornadaByKey[key] = (fornadaByKey[key] ?? 0) + f.retailPacksQty;
    }

    final perdaByKey = <String, int>{};
    for (final p in allPerdas) {
      final key = '${p.productId}|${p.originDate}';
      perdaByKey[key] = (perdaByKey[key] ?? 0) + p.retailPacksQty;
    }

    final batches = <EligiblePerdaBatch>[];
    for (final entry in fornadaByKey.entries) {
      final parts = entry.key.split('|');
      final prod = prodMap[parts[0]];
      if (prod == null) continue;
      batches.add(
        EligiblePerdaBatch(
          product: prod,
          originDate: parts[1],
          fornadaPacks: entry.value,
          alreadyLostPacks: perdaByKey[entry.key] ?? 0,
        ),
      );
    }

    batches.sort((a, b) {
      final aHasRem = a.remainingPacks > 0;
      final bHasRem = b.remainingPacks > 0;
      if (aHasRem != bHasRem) return aHasRem ? -1 : 1;
      final aCat = kProductCategories.indexOf(a.product.category);
      final bCat = kProductCategories.indexOf(b.product.category);
      if (aCat != bCat) return (aCat == -1 ? 99 : aCat).compareTo(bCat == -1 ? 99 : bCat);
      return a.product.name.compareTo(b.product.name);
    });
    return batches;
  }

  Future<void> _showLogPerdaSheet({
    required Product product,
    required String defaultOriginDateIso,
    int? maxCap,
    required List<OpenPackage> productOpenPackages,
  }) async {
    final isPF = isPaoFrancesProduct(product);
    final selectedIso = formatIsoDate(_selectedDate);
    String cause = _batchMode == 'vencendo' ? kCauseVencida : 'Queimada / Passou do ponto';
    int qty = 1;
    int unitsPerPack = isPF ? 3 : product.unitsPerPack;
    String? selectedOpenPkgId = productOpenPackages.isNotEmpty ? productOpenPackages.first.id : null;
    final notesCtrl = TextEditingController();
    final brFmt = DateFormat('dd/MM/yyyy');

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) {
          final effectiveOrigin = cause == kCauseVencida ? defaultOriginDateIso : selectedIso;
          final needsNote = cause == 'Outro' && notesCtrl.text.trim().isEmpty;
          final isDefect = cause == kCauseDefeito;

          return AppBottomSheetShell(
            title: '${product.scaleCode} | ${product.name}',
            subtitle:
                '${product.brand} • Registro: ${brFmt.format(_selectedDate)} • Origem: ${brFmt.format(parseIsoDate(effectiveOrigin))}',
            footer: SizedBox(
              width: double.infinity,
              height: 48,
              child: FilledButton.icon(
                onPressed: !needsNote
                    ? () async {
                        await ref.read(productionServiceProvider).logPerda(
                              product: product,
                              originDateIso: effectiveOrigin,
                              loggedDateIso: selectedIso,
                              causeDateIso: selectedIso,
                              openPackageId: isDefect ? selectedOpenPkgId : null,
                              retailPacksQty: qty,
                              unitsPerPack: isPF ? unitsPerPack : null,
                              cause: cause,
                              notes: notesCtrl.text,
                            );
                        if (ctx.mounted) Navigator.pop(ctx);
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Perda registrada: -$qty pct de ${product.name} ($cause).'),
                              backgroundColor: AppColors.warning,
                            ),
                          );
                        }
                      }
                    : null,
                icon: const Icon(Icons.delete_outline),
                label: const Text('Confirmar Perda'),
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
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
                      items: kPerdaCauses.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
                      onChanged: (v) {
                        if (v != null) setS(() => cause = v);
                      },
                    ),
                  ),
                ),
                if (isDefect && productOpenPackages.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  InputDecorator(
                    decoration: const InputDecoration(
                      labelText: 'Pacote Aberto (Rastreio CD)',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: selectedOpenPkgId,
                        isExpanded: true,
                        items: productOpenPackages
                            .map((pkg) => DropdownMenuItem(
                                  value: pkg.id,
                                  child: Text(
                                    'Aberto ${brFmt.format(pkg.openedAt)}'
                                    '${pkg.cdReceivedDate != null ? " • CD ${pkg.cdReceivedDate}" : ""}',
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ))
                            .toList(),
                        onChanged: (v) => setS(() => selectedOpenPkgId = v),
                      ),
                    ),
                  ),
                ],
                if (isPF) ...[
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    children: kPaoFrancesPackOptions.map((opt) {
                      return ChoiceChip(
                        label: Text('$opt un./emb.'),
                        selected: unitsPerPack == opt,
                        onSelected: (_) => setS(() => unitsPerPack = opt),
                      );
                    }).toList(),
                  ),
                ],
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: Text(
                        maxCap != null && cause == kCauseVencida
                            ? 'Pacotes (máx. $maxCap):'
                            : 'Pacotes perdidos:',
                        style: AppTextStyles.itemPrimary,
                      ),
                    ),
                    AppThumbStepper(
                      value: qty,
                      min: 1,
                      max: (maxCap != null && maxCap > 0 && cause == kCauseVencida) ? maxCap : 999,
                      label: product.name,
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

  @override
  Widget build(BuildContext context) {
    final dateIso = formatIsoDate(_selectedDate);
    final todayIso = formatIsoDate(DateTime.now());
    final brShort = DateFormat('dd/MM');

    final productsAsync = ref.watch(productsStreamProvider);
    final allFornadas = ref.watch(allFornadaStreamProvider).valueOrNull ?? [];
    final allPerdas = ref.watch(allPerdaStreamProvider).valueOrNull ?? [];
    final dayPerdasAsync = ref.watch(perdaByLoggedDateProvider(dateIso));
    final allOpenPkgs = ref.watch(allOpenPackagesStreamProvider).valueOrNull ?? [];

    final dayPerdas = dayPerdasAsync.valueOrNull ?? [];
    final dayTotalLost = dayPerdas.fold<int>(0, (s, e) => s + e.retailPacksQty);

    return Column(
      children: [
        Container(
          color: AppColors.surface,
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          child: Row(
            children: [
              IconButton(
                tooltip: 'Dia anterior',
                visualDensity: VisualDensity.compact,
                onPressed: () => _shiftDate(-1),
                icon: const Icon(Icons.chevron_left),
              ),
              InkWell(
                onTap: _pickDate,
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.delete_outline, size: 16, color: AppColors.metricPerda),
                      const SizedBox(width: 4),
                      Text(
                        DateFormat('dd/MM/yyyy (EEE)', 'pt_BR').format(_selectedDate),
                        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                      ),
                    ],
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Próximo dia',
                visualDensity: VisualDensity.compact,
                onPressed: dateIso == todayIso ? null : () => _shiftDate(1),
                icon: const Icon(Icons.chevron_right),
              ),
              const Spacer(),
              FilterChip(
                visualDensity: VisualDensity.compact,
                label: const Text('Todos', style: TextStyle(fontSize: 11.5)),
                selected: _showAllOverride,
                onSelected: (v) => setState(() => _showAllOverride = v),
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
              const Tab(text: 'Lançar Perda'),
              Tab(text: 'Registradas (${dayPerdas.length})'),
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
                data: (products) {
                  final q = _searchCtrl.text.trim().toLowerCase();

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
                          hintText: 'Buscar código, nome ou marca...',
                          onChanged: (_) => setState(() {}),
                        ),
                      ),
                      if (!_showAllOverride)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(
                            AppLayout.mobileHorizontalPadding,
                            0,
                            AppLayout.mobileHorizontalPadding,
                            6,
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: ChoiceChip(
                                  label: Center(
                                    child: Text(
                                      'Vencendo em ${brShort.format(_selectedDate)}',
                                      style: const TextStyle(fontSize: 12),
                                    ),
                                  ),
                                  selected: _batchMode == 'vencendo',
                                  onSelected: (_) => setState(() => _batchMode = 'vencendo'),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: ChoiceChip(
                                  label: Center(
                                    child: Text(
                                      'Fornadas de ${brShort.format(_selectedDate)}',
                                      style: const TextStyle(fontSize: 12),
                                    ),
                                  ),
                                  selected: _batchMode == 'do_dia',
                                  onSelected: (_) => setState(() => _batchMode = 'do_dia'),
                                ),
                              ),
                            ],
                          ),
                        ),
                      SizedBox(
                        height: 38,
                        child: ListView(
                          scrollDirection: Axis.horizontal,
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppLayout.mobileHorizontalPadding,
                          ),
                          children: ['Todas', ...kProductCategories].map((c) {
                            return Padding(
                              padding: const EdgeInsets.only(right: 6),
                              child: ChoiceChip(
                                visualDensity: VisualDensity.compact,
                                label: Text(c, style: const TextStyle(fontSize: 11.5)),
                                selected: _categoryFilter == c,
                                onSelected: (_) => setState(() => _categoryFilter = c),
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                      const Divider(height: 10),
                      Expanded(
                        child: _showAllOverride
                            ? _buildAllProductsList(products, allOpenPkgs, q)
                            : _buildEligibleBatchesList(
                                products: products,
                                allFornadas: allFornadas,
                                allPerdas: allPerdas,
                                allOpenPkgs: allOpenPkgs,
                                query: q,
                              ),
                      ),
                    ],
                  );
                },
              ),

              dayPerdasAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, _) => Center(child: Text('Erro: $e')),
                data: (entries) {
                  final products = productsAsync.valueOrNull ?? [];
                  final prodMap = {for (final p in products) p.id: p};

                  if (entries.isEmpty) {
                    return AppEmptyState(
                      icon: Icons.check_circle_outline,
                      title: 'Nenhuma perda em ${DateFormat('dd/MM/yyyy').format(_selectedDate)}',
                      subtitle: 'Use as setas < > no topo para consultar ou lançar em outros dias.',
                    );
                  }

                  return Column(
                    children: [
                      Container(
                        width: double.infinity,
                        color: AppColors.metricPerdaSoft,
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppLayout.mobileHorizontalPadding,
                          vertical: 8,
                        ),
                        child: Text(
                          'Perdas de ${DateFormat('dd/MM/yyyy').format(_selectedDate)}: -$dayTotalLost pct (${entries.length} registro[s])',
                          style: AppTextStyles.metricNumber(fontSize: 12.5, color: AppColors.metricPerda),
                        ),
                      ),
                      Expanded(
                        child: ListView.separated(
                          padding: const EdgeInsets.fromLTRB(
                            AppLayout.mobileHorizontalPadding,
                            10,
                            AppLayout.mobileHorizontalPadding,
                            24,
                          ),
                          itemCount: entries.length,
                          separatorBuilder: (_, _) => const SizedBox(height: 6),
                          itemBuilder: (_, i) {
                            final e = entries[i];
                            final prod = prodMap[e.productId];
                            final isPF = isPaoFrancesProduct(prod);
                            final uppTxt =
                                (isPF && e.unitsPerPack != null) ? ' • ${e.unitsPerPack} un./emb.' : '';
                            return Card(
                              child: ListTile(
                                dense: true,
                                title: Text(
                                  '${prod?.scaleCode ?? ""} | ${prod?.name ?? "Produto"}',
                                  style: AppTextStyles.itemPrimary.copyWith(fontSize: 13.5),
                                ),
                                subtitle: Text(
                                  '${e.cause} • Origem ${brShort.format(parseIsoDate(e.originDate))}$uppTxt'
                                  '${e.notes != null ? "\nObs.: ${e.notes}" : ""}',
                                  style: AppTextStyles.bodySecondary,
                                ),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      '-${e.retailPacksQty} pct',
                                      style: AppTextStyles.metricNumber(
                                        fontSize: 13,
                                        color: AppColors.metricPerda,
                                      ),
                                    ),
                                    IconButton(
                                      visualDensity: VisualDensity.compact,
                                      onPressed: () async {
                                        final ok = await confirmDeleteDialog(
                                          context,
                                          title: 'Remover Perda?',
                                          message:
                                              'Remover -${e.retailPacksQty} pct de ${prod?.name ?? "Produto"}?',
                                        );
                                        if (ok) {
                                          await ref.read(productionServiceProvider).deletePerdaEntry(e.id);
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
                  );
                },
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildEligibleBatchesList({
    required List<Product> products,
    required List<FornadaEntry> allFornadas,
    required List<PerdaEntry> allPerdas,
    required List<OpenPackage> allOpenPkgs,
    required String query,
  }) {
    final brShort = DateFormat('dd/MM');
    final batches = _buildEligibleBatches(
      products: products,
      allFornadas: allFornadas,
      allPerdas: allPerdas,
      selectedDate: _selectedDate,
      mode: _batchMode,
    ).where((b) {
      if (_categoryFilter != 'Todas' && b.product.category != _categoryFilter) return false;
      if (query.isNotEmpty &&
          !'${b.product.scaleCode} ${b.product.name} ${b.product.brand}'.toLowerCase().contains(query)) {
        return false;
      }
      return true;
    }).toList();

    if (batches.isEmpty) {
      return AppEmptyState(
        icon: Icons.check_circle_outline,
        title: _batchMode == 'vencendo'
            ? 'Nenhum lote vencendo em ${brShort.format(_selectedDate)}'
            : 'Nenhuma fornada lançada em ${brShort.format(_selectedDate)}',
        subtitle: 'Troque o filtro acima ou ative "Todos" para lançar qualquer produto.',
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(
        AppLayout.mobileHorizontalPadding,
        4,
        AppLayout.mobileHorizontalPadding,
        24,
      ),
      itemCount: batches.length,
      separatorBuilder: (_, _) => const Divider(height: 1),
      itemBuilder: (_, i) {
        final b = batches[i];
        final prodOpens = allOpenPkgs.where((o) => o.productId == b.product.id).take(6).toList();
        return ListTile(
          dense: true,
          contentPadding: const EdgeInsets.symmetric(vertical: 3),
          title: Row(
            children: [
              AppStatusBadge(
                label: brShort.format(parseIsoDate(b.originDate)),
                color: AppColors.info,
                backgroundColor: AppColors.infoSoft,
                fontSize: 10.5,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  b.product.name,
                  style: AppTextStyles.itemPrimary.copyWith(fontSize: 13.5),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          subtitle: Text(
            '${b.product.brand} • Fornada: ${b.fornadaPacks} • Rest.: ${b.remainingPacks} pct',
            style: AppTextStyles.bodySecondary,
          ),
          trailing: AppTonalButton(
            label: 'Perda',
            icon: Icons.delete_outline,
            color: AppColors.metricPerda,
            backgroundColor: AppColors.metricPerdaSoft,
            compact: true,
            onPressed: b.remainingPacks > 0 || _batchMode == 'do_dia'
                ? () => _showLogPerdaSheet(
                      product: b.product,
                      defaultOriginDateIso: b.originDate,
                      maxCap: b.remainingPacks > 0 ? b.remainingPacks : null,
                      productOpenPackages: prodOpens,
                    )
                : null,
          ),
        );
      },
    );
  }

  Widget _buildAllProductsList(
    List<Product> products,
    List<OpenPackage> allOpenPkgs,
    String query,
  ) {
    final filtered = products.where((p) {
      if (!p.isActive) return false;
      if (_categoryFilter != 'Todas' && p.category != _categoryFilter) return false;
      if (query.isNotEmpty && !'${p.scaleCode} ${p.name} ${p.brand}'.toLowerCase().contains(query)) {
        return false;
      }
      return true;
    }).toList();

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(
        AppLayout.mobileHorizontalPadding,
        4,
        AppLayout.mobileHorizontalPadding,
        24,
      ),
      itemCount: filtered.length,
      separatorBuilder: (_, _) => const Divider(height: 1),
      itemBuilder: (_, i) {
        final prod = filtered[i];
        final shelfDays = (prod.shelfLifeHours / 24).round().clamp(1, 7);
        final defaultOrigin = formatIsoDate(_selectedDate.subtract(Duration(days: shelfDays)));
        final prodOpens = allOpenPkgs.where((o) => o.productId == prod.id).take(6).toList();

        return ListTile(
          dense: true,
          contentPadding: const EdgeInsets.symmetric(vertical: 3),
          title: Row(
            children: [
              AppCodeChip(code: prod.scaleCode, fontSize: 11),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  prod.name,
                  style: AppTextStyles.itemPrimary.copyWith(fontSize: 13.5),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          subtitle: Text(prod.brand, style: AppTextStyles.bodySecondary),
          trailing: AppTonalButton(
            label: 'Perda',
            icon: Icons.delete_outline,
            color: AppColors.metricPerda,
            backgroundColor: AppColors.metricPerdaSoft,
            compact: true,
            onPressed: () => _showLogPerdaSheet(
              product: prod,
              defaultOriginDateIso: defaultOrigin,
              productOpenPackages: prodOpens,
            ),
          ),
        );
      },
    );
  }
}