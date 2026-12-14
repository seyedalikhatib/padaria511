import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/database/app_database.dart';
import '../../../domain/services/inventory_service.dart';
import '../../../domain/services/production_service.dart';
import '../../shared/confirm_delete_dialog.dart';
import '../../shared/ui_kit.dart';

class PerdaScreen extends ConsumerStatefulWidget {
  const PerdaScreen({super.key});

  @override
  ConsumerState<PerdaScreen> createState() => _PerdaScreenState();
}

class _PerdaScreenState extends ConsumerState<PerdaScreen> {
  DateTime _selectedDate = DateTime.now();
  String _batchMode = 'vencendo'; // 'vencendo' | 'do_dia'
  bool _showAllOverride = false;
  String _categoryFilter = 'Todas';
  final _searchCtrl = TextEditingController();
  final _searchFocus = FocusNode();

  @override
  void dispose() {
    _searchCtrl.dispose();
    _searchFocus.dispose();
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

      final key = '${f.productId}\vert{}${f.entryDate}';
      fornadaByKey[key] = (fornadaByKey[key] ?? 0) + f.retailPacksQty;
    }

    final perdaByKey = <String, int>{};
    for (final p in allPerdas) {
      final key = '${p.productId}\vert{}${p.originDate}';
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

  Future<void> _showLogPerdaDialog({
    required Product product,
    required String defaultOriginDateIso,
    int? maxCap,
    required List<OpenPackage> productOpenPackages,
  }) async {
    final isPF = isPaoFrancesProduct(product);
    final selectedIso = formatIsoDate(_selectedDate);
    String cause = _batchMode == 'vencendo' ? kCauseVencida : 'Queimada / Passou do ponto';
    final qtyCtrl = TextEditingController(text: '1');
    final notesCtrl = TextEditingController();
    int unitsPerPack = isPF ? 3 : product.unitsPerPack;
    String? selectedOpenPkgId = productOpenPackages.isNotEmpty ? productOpenPackages.first.id : null;
    final brFmt = DateFormat('dd/MM/yyyy');

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) {
          final qty = int.tryParse(qtyCtrl.text) ?? 0;
          final effectiveOrigin = cause == kCauseVencida ? defaultOriginDateIso : selectedIso;
          final isDefect = cause == kCauseDefeito;
          final exceeds = maxCap != null && cause == kCauseVencida && qty > maxCap;
          final needsNote = cause == 'Outro' && notesCtrl.text.trim().isEmpty;

          return AlertDialog(
            title: const Text('Registrar Perda — Padaria Fp'),
            content: SizedBox(
              width: 480,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${product.scaleCode} | ${product.name} (${product.brand})',
                      style: AppTextStyles.itemPrimary,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Registro: ${brFmt.format(_selectedDate)} • Origem: ${brFmt.format(parseIsoDate(effectiveOrigin))}',
                      style: AppTextStyles.bodySecondary,
                    ),
                    if (isPF) ...[
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        children: kPaoFrancesPackOptions.map((opt) {
                          return ChoiceChip(
                            label: Text('$opt unid. / embalagem', style: const TextStyle(fontSize: 12.5)),
                            selected: unitsPerPack == opt,
                            onSelected: (_) => setD(() => unitsPerPack = opt),
                          );
                        }).toList(),
                      ),
                    ],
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
                          items: kPerdaCauses.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
                          onChanged: (v) {
                            if (v != null) setD(() => cause = v);
                          },
                        ),
                      ),
                    ),
                    if (isDefect && productOpenPackages.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      InputDecorator(
                        decoration: const InputDecoration(
                          labelText: 'Pacote Aberto (Rastreio CD)',
                          border: OutlineInputBorder(),
                          contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String?>(
                            value: selectedOpenPkgId,
                            isExpanded: true,
                            items: [
                              ...productOpenPackages.map(
                                (pkg) => DropdownMenuItem<String?>(
                                  value: pkg.id,
                                  child: Text(
                                    'Aberto ${brFmt.format(pkg.openedAt)}'
                                    '${pkg.cdReceivedDate != null ? " • CD ${pkg.cdReceivedDate}" : ""}',
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ),
                              const DropdownMenuItem<String?>(value: null, child: Text('Sem vínculo')),
                            ],
                            onChanged: (v) => setD(() => selectedOpenPkgId = v),
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    TextField(
                      controller: qtyCtrl,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      autofocus: true,
                      onChanged: (_) => setD(() {}),
                      decoration: InputDecoration(
                        labelText: maxCap != null && cause == kCauseVencida
                            ? 'Pacotes descartados (máx. $maxCap) *'
                            : 'Pacotes descartados *',
                        border: const OutlineInputBorder(),
                        errorText: exceeds ? 'Excede o restante da fornada ($maxCap pct).' : null,
                      ),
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
                onPressed: (qty > 0 && !exceeds && !needsNote)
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
                icon: const Icon(Icons.delete_outline, size: 18),
                label: const Text('Confirmar Perda'),
              ),
            ],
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
    final dateFmt = DateFormat('dd/MM/yyyy (EEEE)', 'pt_BR');

    final productsAsync = ref.watch(productsStreamProvider);
    final allFornadas = ref.watch(allFornadaStreamProvider).valueOrNull ?? [];
    final allPerdas = ref.watch(allPerdaStreamProvider).valueOrNull ?? [];
    final dayPerdasAsync = ref.watch(perdaByLoggedDateProvider(dateIso));
    final allOpenPkgs = ref.watch(allOpenPackagesStreamProvider).valueOrNull ?? [];

    final dayPerdas = dayPerdasAsync.valueOrNull ?? [];
    final dayTotalLost = dayPerdas.fold<int>(0, (s, e) => s + e.retailPacksQty);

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
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                child: Row(
                  children: [
                    IconButton(
                      tooltip: 'Dia anterior',
                      onPressed: () => _shiftDate(-1),
                      icon: const Icon(Icons.chevron_left),
                    ),
                    const Icon(Icons.delete_outline, size: 18, color: AppColors.metricPerda),
                    const SizedBox(width: 8),
                    Text(
                      'Perda de: ${dateFmt.format(_selectedDate)}',
                      style: AppTextStyles.itemPrimary,
                    ),
                    IconButton(
                      tooltip: 'Próximo dia',
                      onPressed: dateIso == todayIso ? null : () => _shiftDate(1),
                      icon: const Icon(Icons.chevron_right),
                    ),
                    const SizedBox(width: 6),
                    OutlinedButton(onPressed: _pickDate, child: const Text('Alterar Data')),
                    if (dateIso != todayIso) ...[
                      const SizedBox(width: 6),
                      TextButton(
                        onPressed: () => setState(() => _selectedDate = DateTime.now()),
                        child: const Text('Hoje'),
                      ),
                    ],
                    const Spacer(),
                    FilterChip(
                      label: const Text('Mostrar todos (modo livre)'),
                      selected: _showAllOverride,
                      onSelected: (v) => setState(() => _showAllOverride = v),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            Expanded(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 3,
                    child: productsAsync.when(
                      loading: () => const Center(child: CircularProgressIndicator()),
                      error: (e, _) => Center(child: Text('Erro: $e')),
                      data: (products) {
                        final q = _searchCtrl.text.trim().toLowerCase();

                        return Card(
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: AppSearchBar(
                                        controller: _searchCtrl,
                                        focusNode: _searchFocus,
                                        hintText: 'Buscar código, nome ou marca (Ctrl+F)...',
                                        onChanged: (_) => setState(() {}),
                                      ),
                                    ),
                                    if (!_showAllOverride) ...[
                                      const SizedBox(width: 10),
                                      SegmentedButton<String>(
                                        showSelectedIcon: false,
                                        style: SegmentedButton.styleFrom(visualDensity: VisualDensity.compact),
                                        segments: [
                                          ButtonSegment(
                                            value: 'vencendo',
                                            label: Text('Vencendo em ${brShort.format(_selectedDate)}'),
                                          ),
                                          ButtonSegment(
                                            value: 'do_dia',
                                            label: Text('Fornadas de ${brShort.format(_selectedDate)}'),
                                          ),
                                        ],
                                        selected: {_batchMode},
                                        onSelectionChanged: (sel) => setState(() => _batchMode = sel.first),
                                      ),
                                    ],
                                  ],
                                ),
                                const SizedBox(height: 10),
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 6,
                                  children: ['Todas', ...kProductCategories].map((c) {
                                    return ChoiceChip(
                                      visualDensity: VisualDensity.compact,
                                      label: Text(c, style: const TextStyle(fontSize: 12)),
                                      selected: _categoryFilter == c,
                                      onSelected: (_) => setState(() => _categoryFilter = c),
                                    );
                                  }).toList(),
                                ),
                                const Divider(height: 16),
                                Expanded(
                                  child: _showAllOverride
                                      ? _buildAllProductsList(products, allOpenPkgs, q)
                                      : _buildEligibleList(
                                          products: products,
                                          allFornadas: allFornadas,
                                          allPerdas: allPerdas,
                                          allOpenPkgs: allOpenPkgs,
                                          query: q,
                                        ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    flex: 2,
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    'Registradas em ${DateFormat('dd/MM/yyyy').format(_selectedDate)}',
                                    style: AppTextStyles.sectionTitle,
                                  ),
                                ),
                                AppStatusBadge(
                                  label: '-$dayTotalLost pct (${dayPerdas.length})',
                                  color: dayTotalLost > 0 ? AppColors.metricPerda : AppColors.metricVenda,
                                  backgroundColor: dayTotalLost > 0
                                      ? AppColors.metricPerdaSoft
                                      : AppColors.metricVendaSoft,
                                ),
                              ],
                            ),
                            const Divider(height: 18),
                            Expanded(
                              child: dayPerdasAsync.when(
                                loading: () => const Center(child: CircularProgressIndicator()),
                                error: (e, _) => Text('Erro: $e'),
                                data: (entries) {
                                  final products = productsAsync.valueOrNull ?? [];
                                  final prodMap = {for (final p in products) p.id: p};

                                  if (entries.isEmpty) {
                                    return AppEmptyState(
                                      icon: Icons.check_circle_outline,
                                      title: 'Nenhuma perda em ${DateFormat('dd/MM/yyyy').format(_selectedDate)}',
                                      subtitle: 'Altere a data no topo (< >) para consultar outros dias.',
                                    );
                                  }

                                  return ListView.separated(
                                    itemCount: entries.length,
                                    separatorBuilder: (_, _) => const Divider(height: 1),
                                    itemBuilder: (_, i) {
                                      final e = entries[i];
                                      final prod = prodMap[e.productId];
                                      final isPF = isPaoFrancesProduct(prod);
                                      final uppTxt =
                                          (isPF && e.unitsPerPack != null) ? ' • ${e.unitsPerPack} un./emb.' : '';

                                      return ListTile(
                                        dense: true,
                                        contentPadding: EdgeInsets.zero,
                                        title: Text(
                                          '${prod?.scaleCode ?? ""} ${prod?.name ?? "Produto"}',
                                          style: AppTextStyles.itemPrimary.copyWith(fontSize: 13),
                                        ),
                                        subtitle: Text(
                                          '${e.cause} • Origem ${brShort.format(parseIsoDate(e.originDate))}$uppTxt'
                                          '${e.notes != null ? "\nObs.: ${e.notes}" : ""}',
                                          style: AppTextStyles.bodySecondary.copyWith(fontSize: 11.5),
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
                                              tooltip: 'Remover Perda',
                                              visualDensity: VisualDensity.compact,
                                              onPressed: () async {
                                                final ok = await confirmDeleteDialog(
                                                  context,
                                                  title: 'Remover Perda?',
                                                  message:
                                                      'Remover -${e.retailPacksQty} pct de${prod?.name ?? "Produto"}?',
                                                );
                                                if (ok) {
                                                  await ref
                                                      .read(productionServiceProvider)
                                                      .deletePerdaEntry(e.id);
                                                }
                                              },
                                              icon: const Icon(Icons.delete_outline,
                                                  size: 18, color: AppColors.danger),
                                            ),
                                          ],
                                        ),
                                      );
                                    },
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
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEligibleList({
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
          !'${b.product.scaleCode} ${b.product.name}${b.product.brand}'.toLowerCase().contains(query)) {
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
        subtitle: 'Alterne entre "Vencendo" / "Fornadas do dia" ou ative "Mostrar todos".',
      );
    }

    return ListView.separated(
      itemCount: batches.length,
      separatorBuilder: (_, _) => const Divider(height: 1),
      itemBuilder: (_, i) {
        final b = batches[i];
        final prodOpens = allOpenPkgs.where((o) => o.productId == b.product.id).take(6).toList();
        return ListTile(
          dense: true,
          contentPadding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
          leading: AppStatusBadge(
            label: brShort.format(parseIsoDate(b.originDate)),
            color: AppColors.info,
            backgroundColor: AppColors.infoSoft,
          ),
          title: Row(
            children: [
              AppCodeChip(code: b.product.scaleCode, fontSize: 11),
              const SizedBox(width: 8),
              Expanded(
                child: Text(b.product.name, style: AppTextStyles.itemPrimary, overflow: TextOverflow.ellipsis),
              ),
            ],
          ),
          subtitle: Text(
            '${b.product.brand} • Fornada: ${b.fornadaPacks} pct • Restante: ${b.remainingPacks} pct',
            style: AppTextStyles.bodySecondary,
          ),
          trailing: AppTonalButton(
            label: 'Perda',
            icon: Icons.delete_outline,
            color: AppColors.metricPerda,
            backgroundColor: AppColors.metricPerdaSoft,
            compact: true,
            onPressed: b.remainingPacks > 0 || _batchMode == 'do_dia'
                ? () => _showLogPerdaDialog(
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
      if (query.isNotEmpty && !'${p.scaleCode} ${p.name}${p.brand}'.toLowerCase().contains(query)) {
        return false;
      }
      return true;
    }).toList();

    return ListView.separated(
      itemCount: filtered.length,
      separatorBuilder: (_, _) => const Divider(height: 1),
      itemBuilder: (_, i) {
        final prod = filtered[i];
        final shelfDays = (prod.shelfLifeHours / 24).round().clamp(1, 7);
        final defaultOrigin = formatIsoDate(_selectedDate.subtract(Duration(days: shelfDays)));
        final prodOpens = allOpenPkgs.where((o) => o.productId == prod.id).take(6).toList();

        return ListTile(
          dense: true,
          contentPadding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
          leading: AppCodeChip(code: prod.scaleCode, fontSize: 11),
          title: Text(prod.name, style: AppTextStyles.itemPrimary),
          subtitle: Text(prod.brand, style: AppTextStyles.bodySecondary),
          trailing: AppTonalButton(
            label: 'Perda',
            icon: Icons.delete_outline,
            color: AppColors.metricPerda,
            backgroundColor: AppColors.metricPerdaSoft,
            compact: true,
            onPressed: () => _showLogPerdaDialog(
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