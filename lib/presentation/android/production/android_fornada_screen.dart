import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/database/app_database.dart';
import '../../../domain/services/app_settings_service.dart';
import '../../../domain/services/inventory_service.dart';
import '../../../domain/services/production_service.dart';
import '../../shared/confirm_delete_dialog.dart';
import '../../shared/ui_kit.dart';
import '../../shared/weekday_guardrail_banner.dart';

class AndroidFornadaScreen extends ConsumerStatefulWidget {
  const AndroidFornadaScreen({super.key});

  @override
  ConsumerState<AndroidFornadaScreen> createState() => _AndroidFornadaScreenState();
}

class _AndroidFornadaScreenState extends ConsumerState<AndroidFornadaScreen>
    with SingleTickerProviderStateMixin {
  static const List<String> _weekdayShort = ['seg', 'ter', 'qua', 'qui', 'sex', 'sáb', 'dom'];

  late final TabController _tabController;
  DateTime _selectedDate = DateTime.now();
  String _selectedCategory = kProductCategories.first;
  String? _selectedSubCategory;
  bool _hideOutOfStock = true;
  final _searchCtrl = TextEditingController();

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

  /// Atividade de fornada nos últimos 7 dias (idêntica ao Windows)
  Map<String, ({int packs7d, String lastDateIso})> _computeRecent7dActivity(
    List<FornadaEntry> allFornadas,
  ) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final cutoff7Iso = formatIsoDate(today.subtract(const Duration(days: 6)));

    final packsByProd = <String, int>{};
    final lastDateByProd = <String, String>{};

    for (final f in allFornadas) {
      if (f.entryDate.compareTo(cutoff7Iso) < 0) continue;
      packsByProd[f.productId] = (packsByProd[f.productId] ?? 0) + f.retailPacksQty;
      final prev = lastDateByProd[f.productId];
      if (prev == null || f.entryDate.compareTo(prev) > 0) {
        lastDateByProd[f.productId] = f.entryDate;
      }
    }

    return {
      for (final pid in packsByProd.keys)
        pid: (packs7d: packsByProd[pid]!, lastDateIso: lastDateByProd[pid]!),
    };
  }

  Map<String, ({int samples, double avgVenda})> _computeWeekdayAverages({
    required int weekday,
    required DateTime dayZero,
    required List<FornadaEntry> allFornadas,
    required List<PerdaEntry> allPerdas,
  }) {
    final todayIso = formatIsoDate(DateTime.now());
    final bakedByProdDate = <String, Map<String, int>>{};
    for (final f in allFornadas) {
      if (f.entryDate == todayIso) continue;
      final dt = parseIsoDate(f.entryDate);
      if (dt.isBefore(dayZero) || dt.weekday != weekday) continue;
      bakedByProdDate.putIfAbsent(f.productId, () => {});
      bakedByProdDate[f.productId]![f.entryDate] =
          (bakedByProdDate[f.productId]![f.entryDate] ?? 0) + f.retailPacksQty;
    }

    final lostByProdDate = <String, Map<String, int>>{};
    for (final p in allPerdas) {
      final dt = parseIsoDate(p.originDate);
      if (dt.isBefore(dayZero) || dt.weekday != weekday) continue;
      lostByProdDate.putIfAbsent(p.productId, () => {});
      lostByProdDate[p.productId]![p.originDate] =
          (lostByProdDate[p.productId]![p.originDate] ?? 0) + p.retailPacksQty;
    }

    final out = <String, ({int samples, double avgVenda})>{};
    for (final entry in bakedByProdDate.entries) {
      final dates = entry.value.keys.toList()..sort((a, b) => b.compareTo(a));
      final recent = dates.take(4).toList();
      if (recent.isEmpty) continue;
      int sumSold = 0;
      for (final d in recent) {
        final b = entry.value[d] ?? 0;
        final l = lostByProdDate[entry.key]?[d] ?? 0;
        sumSold += (b - l).clamp(0, 999999);
      }
      out[entry.key] = (samples: recent.length, avgVenda: sumSold / recent.length);
    }
    return out;
  }

  Future<void> _showLogSheet(
    Product product,
    List<BakingSession> sessions,
    List<FornadaEntry> dayEntries,
  ) async {
    final isPF = isPaoFrancesProduct(product);
    int packs = 1;
    int bandejas = isPF ? 1 : 0;
    int unitsPerPack = isPF ? 3 : product.unitsPerPack;
    final dateIso = formatIsoDate(_selectedDate);
    String sessionMode = 'auto';
    String promoType = _stickyPromoForProduct(product.id, dayEntries);
    String shiftTag = defaultShiftTagForDate(dateIso);
    final timeFmt = DateFormat('HH:mm');

    final alreadyBakedToday = dayEntries
        .where((e) => e.productId == product.id)
        .fold<int>(0, (s, e) => s + e.retailPacksQty);

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final embUsed = packs * product.packagingFraction;
          return AppBottomSheetShell(
            title: '${product.scaleCode} | ${product.name}',
            subtitle:
                '${product.brand} • $unitsPerPack unid./pct (${packs * unitsPerPack} un. total)'
                '${alreadyBakedToday > 0 ? " • Já no dia: $alreadyBakedToday pct" : ""}',
            footer: SizedBox(
              width: double.infinity,
              height: 48,
              child: FilledButton.icon(
                onPressed: () async {
                  await ref.read(productionServiceProvider).logFornada(
                        product: product,
                        retailPacksQty: packs,
                        bandejasQty: isPF ? bandejas : 0,
                        unitsPerPack: isPF ? unitsPerPack : null,
                        entryDateIso: dateIso,
                        explicitSessionId:
                            (sessionMode != 'auto' && sessionMode != 'new') ? sessionMode : null,
                        forceNewSession: sessionMode == 'new',
                        promoType: promoType,
                        shiftTag: shiftTag,
                      );
                  if (ctx.mounted) Navigator.pop(ctx);
                  if (mounted) {
                    final packTag = isPF ? ' ($unitsPerPack un./emb.)' : '';
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Fornada: $packs pct$packTag de ${product.name}.'),
                        backgroundColor: AppColors.success,
                      ),
                    );
                  }
                },
                icon: const Icon(Icons.local_fire_department),
                label: const Text('Registrar Fornada'),
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                WeekdayGuardrailBanner(
                  product: product,
                  entryDate: _selectedDate,
                  typedPacks: alreadyBakedToday + packs,
                ),
                if (isPF) ...[
                  const SizedBox(height: 12),
                  const Text(
                    'Unidades por Embalagem (Pão Francês)',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    children: kPaoFrancesPackOptions.map((opt) {
                      return ChoiceChip(
                        label: Text('$opt unid. / embalagem', style: const TextStyle(fontSize: 12.5)),
                        selected: unitsPerPack == opt,
                        onSelected: (_) => setSheetState(() => unitsPerPack = opt),
                      );
                    }).toList(),
                  ),
                ],
                const SizedBox(height: 14),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(top: 10),
                      child: Text('Pacotes na Vitrine', style: AppTextStyles.itemPrimary),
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
                      const Text('Bandejas (máx. 4)', style: AppTextStyles.itemPrimary),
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
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _showEditSheet(FornadaEntry entry, Product? product) async {
    final isPF = isPaoFrancesProduct(product);
    int packs = entry.retailPacksQty;
    int bandejas = entry.bandejasQty;
    int unitsPerPack = entry.unitsPerPack ?? product?.unitsPerPack ?? 3;
    String promoType = kPromoLabels.containsKey(entry.promoType) ? entry.promoType : kPromoNormal;
    String shiftTag = kShiftLabels.containsKey(entry.shiftTag) ? entry.shiftTag : kShiftManha;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => AppBottomSheetShell(
          title: 'Editar — ${product?.name ?? "Produto"}',
          footer: SizedBox(
            width: double.infinity,
            height: 48,
            child: FilledButton(
              onPressed: () async {
                await ref.read(productionServiceProvider).updateFornadaEntry(
                      entry: entry,
                      product: product,
                      newRetailPacksQty: packs,
                      newBandejasQty: isPF ? bandejas : 0,
                      newUnitsPerPack: isPF ? unitsPerPack : null,
                      newPromoType: promoType,
                      newShiftTag: shiftTag,
                    );
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('Salvar Alteração'),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (isPF) ...[
                const Text(
                  'Unidades por Embalagem (Pão Francês)',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  children: kPaoFrancesPackOptions.map((opt) {
                    return ChoiceChip(
                      label: Text('$opt unid. / embalagem', style: const TextStyle(fontSize: 12.5)),
                      selected: unitsPerPack == opt,
                      onSelected: (_) => setSheetState(() => unitsPerPack = opt),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 12),
              ],
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 10),
                    child: Text('Pacotes', style: AppTextStyles.itemPrimary),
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
                    const Text('Bandejas', style: AppTextStyles.itemPrimary),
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
            ],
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

  Widget _buildMobileProductTile({
    required Product prod,
    required List<BakingSession> sessions,
    required List<FornadaEntry> entries,
    required Map<String, int> bakedPacksByProd,
    required Map<String, int> bakedBandejasByProd,
    required Map<String, ({int samples, double avgVenda})> weekdayAvgs,
    required Map<String, HighLossSkuFlag> highLossFlags,
    required bool guardrailEnabled,
    required String dayPrefix,
    required String dowShort,
    required bool isInactive7d,
  }) {
    final highLoss = highLossFlags[prod.id];
    final bakedToday = bakedPacksByProd[prod.id] ?? 0;
    final bandejasToday = bakedBandejasByProd[prod.id] ?? 0;
    final wdAvg = weekdayAvgs[prod.id];
    final hasTarget = guardrailEnabled && wdAvg != null && wdAvg.samples > 0;
    final hitTarget = hasTarget && wdAvg.avgVenda > 0 && bakedToday >= wdAvg.avgVenda.ceil();

    final bandejasTxt =
        (isPaoFrancesProduct(prod) && bandejasToday > 0) ? ' (${bandejasToday}b)' : '';
    final targetTxt = hasTarget ? ' • Média $dowShort: ${_fmtNum(wdAvg.avgVenda)}' : '';
    final dayBadgeLabel = '$dayPrefix: $bakedToday pct$bandejasTxt$targetTxt';

    final (Color badgeColor, Color badgeBg) = hitTarget
        ? (AppColors.warning, AppColors.warningSoft)
        : bakedToday > 0
            ? (AppColors.metricVenda, AppColors.metricVendaSoft)
            : (AppColors.textSecondary, AppColors.surfaceSubtle);

    return ListTile(
      dense: true,
      contentPadding: const EdgeInsets.symmetric(vertical: 4),
      title: Row(
        children: [
          AppCodeChip(code: prod.scaleCode, fontSize: 11),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              prod.name,
              style: AppTextStyles.itemPrimary.copyWith(
                fontSize: 13.5,
                color: isInactive7d ? AppColors.textSecondary : AppColors.textPrimary,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 2),
          Text(prod.brand, style: AppTextStyles.bodySecondary.copyWith(fontSize: 11.5)),
          const SizedBox(height: 4),
          Wrap(
            spacing: 6,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              AppStatusBadge(
                label: dayBadgeLabel,
                color: badgeColor,
                backgroundColor: badgeBg,
                fontSize: 10.5,
              ),
              if (prod.isOutOfStock)
                const AppStatusBadge(
                  label: 'ESGOTADO',
                  color: AppColors.textSecondary,
                  backgroundColor: AppColors.surfaceSubtle,
                  fontSize: 10,
                ),
              if (highLoss != null)
                AppStatusBadge(
                  label: 'Alta Perda ${highLoss.lossPercent.toStringAsFixed(0)}%',
                  color: AppColors.metricPerda,
                  backgroundColor: AppColors.metricPerdaSoft,
                  fontSize: 10,
                ),
            ],
          ),
        ],
      ),
      trailing: AppTonalButton(
        label: '+',
        color: AppColors.diaRed,
        backgroundColor: AppColors.diaRedSoft,
        compact: true,
        onPressed: () => _showLogSheet(prod, sessions, entries),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final dateIso = formatIsoDate(_selectedDate);
    final isToday = dateIso == formatIsoDate(DateTime.now());
    final dayPrefix = isToday ? 'Hoje' : DateFormat('dd/MM').format(_selectedDate);
    final dowShort = _weekdayShort[(_selectedDate.weekday - 1).clamp(0, 6)];

    final productsAsync = ref.watch(productsStreamProvider);
    final sessionsAsync = ref.watch(sessionsByDateProvider(dateIso));
    final entriesAsync = ref.watch(fornadaByDateProvider(dateIso));
    final allFornadas = ref.watch(allFornadaStreamProvider).valueOrNull ?? [];
    final allPerdas = ref.watch(allPerdaStreamProvider).valueOrNull ?? [];
    final guardrailEnabled = ref.watch(weekdayGuardrailEnabledProvider);
    final dayZero = ref.watch(registryDayZeroProvider);
    final highLossFlags = ref.watch(highLossSkuFlagsProvider);

    final recent7d = _computeRecent7dActivity(allFornadas);
    final entries = entriesAsync.valueOrNull ?? [];
    final totalPacks = entries.fold<int>(0, (s, e) => s + e.retailPacksQty);

    final bakedPacksByProd = <String, int>{};
    final bakedBandejasByProd = <String, int>{};
    for (final e in entries) {
      bakedPacksByProd[e.productId] = (bakedPacksByProd[e.productId] ?? 0) + e.retailPacksQty;
      bakedBandejasByProd[e.productId] = (bakedBandejasByProd[e.productId] ?? 0) + e.bandejasQty;
    }

    final weekdayAvgs = guardrailEnabled
        ? _computeWeekdayAverages(
            weekday: _selectedDate.weekday,
            dayZero: dayZero,
            allFornadas: allFornadas,
            allPerdas: allPerdas,
          )
        : const <String, ({int samples, double avgVenda})>{};

    return Column(
      children: [
        Container(
          color: AppColors.surface,
          padding: const EdgeInsets.symmetric(
            horizontal: AppLayout.mobileHorizontalPadding,
            vertical: 6,
          ),
          child: Row(
            children: [
              const Icon(Icons.calendar_today_outlined, size: 17, color: AppColors.diaRed),
              const SizedBox(width: 8),
              Text(
                DateFormat('dd/MM/yyyy (EEE)', 'pt_BR').format(_selectedDate),
                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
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
                style: AppTextStyles.metricNumber(color: AppColors.metricFornada, fontSize: 14),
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
              // Aba 1: Seleção de Produtos (Prioridade 7 dias no topo)
              productsAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, _) => Center(child: Text('Erro: $e')),
                data: (allProducts) {
                  final active = allProducts.where((p) => p.isActive).toList();
                  final outOfStockCount = active.where((p) => p.isOutOfStock).length;
                  final query = _searchCtrl.text.trim().toLowerCase();

                  final subCats = active
                      .where((p) =>
                          p.category == _selectedCategory &&
                          p.subCategory.isNotEmpty &&
                          (!_hideOutOfStock || !p.isOutOfStock))
                      .map((p) => p.subCategory)
                      .toSet()
                      .toList()
                    ..sort();
                  if (_selectedSubCategory != null && !subCats.contains(_selectedSubCategory)) {
                    _selectedSubCategory = null;
                  }

                  final filtered = active.where((p) {
                    if (_hideOutOfStock && p.isOutOfStock) return false;
                    if (query.isNotEmpty) {
                      return '${p.scaleCode} ${p.name} ${p.brand}'.toLowerCase().contains(query);
                    }
                    if (p.category != _selectedCategory) return false;
                    if (_selectedSubCategory != null && p.subCategory != _selectedSubCategory) return false;
                    return true;
                  }).toList();

                  // Prioridade 7 dias: assados recentemente no topo, não assados abaixo
                  final activeRecent = filtered.where((p) => recent7d.containsKey(p.id)).toList()
                    ..sort((a, b) {
                      final ra = recent7d[a.id]!;
                      final rb = recent7d[b.id]!;
                      final packsCmp = rb.packs7d.compareTo(ra.packs7d);
                      if (packsCmp != 0) return packsCmp;
                      final dateCmp = rb.lastDateIso.compareTo(ra.lastDateIso);
                      if (dateCmp != 0) return dateCmp;
                      return a.name.toLowerCase().compareTo(b.name.toLowerCase());
                    });

                  final inactiveOld = filtered.where((p) => !recent7d.containsKey(p.id)).toList()
                    ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));

                  final sessions = sessionsAsync.valueOrNull ?? [];

                  return Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(
                          AppLayout.mobileHorizontalPadding,
                          10,
                          AppLayout.mobileHorizontalPadding,
                          6,
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: AppSearchBar(
                                controller: _searchCtrl,
                                hintText: 'Buscar código, nome ou marca...',
                                onChanged: (_) => setState(() {}),
                              ),
                            ),
                            if (outOfStockCount > 0) ...[
                              const SizedBox(width: 6),
                              FilterChip(
                                visualDensity: VisualDensity.compact,
                                label: Text(
                                  _hideOutOfStock ? 'Ocult. ($outOfStockCount)' : 'Todos',
                                  style: const TextStyle(fontSize: 11),
                                ),
                                selected: !_hideOutOfStock,
                                onSelected: (showAll) => setState(() => _hideOutOfStock = !showAll),
                              ),
                            ],
                          ],
                        ),
                      ),
                      if (query.isEmpty) ...[
                        SizedBox(
                          height: 40,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppLayout.mobileHorizontalPadding,
                            ),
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
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppLayout.mobileHorizontalPadding,
                              ),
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
                        child: filtered.isEmpty
                            ? const AppEmptyState(
                                icon: Icons.bakery_dining_outlined,
                                title: 'Nenhum produto disponível nesta seleção',
                                subtitle: 'Itens marcados como Esgotado no Inventário ficam ocultos automaticamente.',
                              )
                            : ListView(
                                padding: const EdgeInsets.fromLTRB(
                                  AppLayout.mobileHorizontalPadding,
                                  4,
                                  AppLayout.mobileHorizontalPadding,
                                  24,
                                ),
                                children: [
                                  for (int i = 0; i < activeRecent.length; i++) ...[
                                    if (i > 0) const Divider(height: 1),
                                    _buildMobileProductTile(
                                      prod: activeRecent[i],
                                      sessions: sessions,
                                      entries: entries,
                                      bakedPacksByProd: bakedPacksByProd,
                                      bakedBandejasByProd: bakedBandejasByProd,
                                      weekdayAvgs: weekdayAvgs,
                                      highLossFlags: highLossFlags,
                                      guardrailEnabled: guardrailEnabled,
                                      dayPrefix: dayPrefix,
                                      dowShort: dowShort,
                                      isInactive7d: false,
                                    ),
                                  ],
                                  if (inactiveOld.isNotEmpty) ...[
                                    Container(
                                      margin: EdgeInsets.only(
                                        top: activeRecent.isNotEmpty ? 12 : 0,
                                        bottom: 4,
                                      ),
                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                      decoration: BoxDecoration(
                                        color: AppColors.surfaceSubtle,
                                        borderRadius: BorderRadius.circular(6),
                                        border: Border.all(color: AppColors.border),
                                      ),
                                      child: Text(
                                        'SEM FORNADA HÁ +7 DIAS (${inactiveOld.length})',
                                        style: AppTextStyles.microHeader,
                                      ),
                                    ),
                                    for (int i = 0; i < inactiveOld.length; i++) ...[
                                      if (i > 0) const Divider(height: 1),
                                      _buildMobileProductTile(
                                        prod: inactiveOld[i],
                                        sessions: sessions,
                                        entries: entries,
                                        bakedPacksByProd: bakedPacksByProd,
                                        bakedBandejasByProd: bakedBandejasByProd,
                                        weekdayAvgs: weekdayAvgs,
                                        highLossFlags: highLossFlags,
                                        guardrailEnabled: guardrailEnabled,
                                        dayPrefix: dayPrefix,
                                        dowShort: dowShort,
                                        isInactive7d: true,
                                      ),
                                    ],
                                  ],
                                ],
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
                    padding: const EdgeInsets.fromLTRB(
                      AppLayout.mobileHorizontalPadding,
                      12,
                      AppLayout.mobileHorizontalPadding,
                      24,
                    ),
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
                                    style: AppTextStyles.itemPrimary,
                                  ),
                                  const Spacer(),
                                  if (bSum > 0)
                                    Text(
                                      '$bSum/4 band.',
                                      style: AppTextStyles.metricNumber(
                                        fontSize: 12,
                                        color: bSum > 4 ? AppColors.warning : AppColors.info,
                                      ),
                                    ),
                                ],
                              ),
                              const Divider(height: 14),
                              ...sEntries.map((entry) {
                                final prod = prodMap[entry.productId];
                                final isPF = isPaoFrancesProduct(prod);
                                final showB = isPF && entry.bandejasQty > 0;
                                final promoBadge = _buildPromoBadge(entry.promoType);
                                final isTarde = entry.shiftTag == kShiftTardeNoite;
                                final pfPackSize = entry.unitsPerPack ?? prod?.unitsPerPack ?? 3;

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
                                            style: AppTextStyles.metricNumber(fontSize: 12.5),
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
                                      if (isPF || promoBadge != null || isTarde) ...[
                                        const SizedBox(height: 2),
                                        Wrap(
                                          spacing: 6,
                                          runSpacing: 4,
                                          children: [
                                            if (isPF)
                                              AppStatusBadge(
                                                label: '$pfPackSize un./emb.',
                                                color: pfPackSize == 2 ? AppColors.warning : AppColors.info,
                                                backgroundColor:
                                                    pfPackSize == 2 ? AppColors.warningSoft : AppColors.infoSoft,
                                                fontSize: 10.5,
                                              ),
                                            if (promoBadge != null) promoBadge,
                                            if (isTarde)
                                              const AppStatusBadge(
                                                label: 'Tarde/Noite',
                                                color: AppColors.textSecondary,
                                                backgroundColor: AppColors.surfaceSubtle,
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