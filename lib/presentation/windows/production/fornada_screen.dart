import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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

class FornadaScreen extends ConsumerStatefulWidget {
  const FornadaScreen({super.key});

  @override
  ConsumerState<FornadaScreen> createState() => _FornadaScreenState();
}

class _FornadaScreenState extends ConsumerState<FornadaScreen> {
  static const List<String> _weekdayShort = ['seg', 'ter', 'qua', 'qui', 'sex', 'sáb', 'dom'];

  DateTime _selectedDate = DateTime.now();
  String _selectedCategory = kProductCategories.first;
  String? _selectedSubCategory;
  bool _hideOutOfStock = true;
  final _searchCtrl = TextEditingController();
  final _searchFocus = FocusNode();

  String _fmtEmb(double v) =>
      v == v.roundToDouble() ? v.toInt().toString() : v.toStringAsFixed(1).replaceAll('.', ',');

  @override
  void dispose() {
    _searchCtrl.dispose();
    _searchFocus.dispose();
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
    if (picked != null && mounted) {
      setState(() => _selectedDate = picked);
    }
  }

  String _stickyPromoForProduct(String productId, List<FornadaEntry> dayEntries) {
    for (final e in dayEntries) {
      if (e.productId == productId && e.promoType != kPromoNormal) {
        return e.promoType;
      }
    }
    return kPromoNormal;
  }

  /// Calcula atividade de fornada nos últimos 7 dias para priorização da lista (Windows & Android)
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

  /// Calcula a média de venda das últimas 4 ocorrências do mesmo dia da semana (desde o Dia Zero 07/12/2026)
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

  Future<void> _showLogFornadaDialog(
    Product product,
    List<BakingSession> sessions,
    List<FornadaEntry> dayEntries,
  ) async {
    final isPF = isPaoFrancesProduct(product);
    final packsCtrl = TextEditingController(text: '1');
    final bandejasCtrl = TextEditingController(text: isPF ? '1' : '0');
    int unitsPerPack = isPF ? 3 : product.unitsPerPack;
    final dateIso = formatIsoDate(_selectedDate);
    String sessionMode = 'auto';
    String promoType = _stickyPromoForProduct(product.id, dayEntries);
    String shiftTag = defaultShiftTagForDate(dateIso);
    final timeFmt = DateFormat('HH:mm');

    final alreadyBakedToday = dayEntries
        .where((e) => e.productId == product.id)
        .fold<int>(0, (s, e) => s + e.retailPacksQty);

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          final packs = int.tryParse(packsCtrl.text) ?? 0;
          final embUsed = packs * product.packagingFraction;
          final embText = _fmtEmb(embUsed);

          return AlertDialog(
            title: const Text('Registrar Fornada'),
            content: SizedBox(
              width: 500,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${product.scaleCode} | ${product.name} | ${product.brand}',
                      style: AppTextStyles.itemPrimary,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '$unitsPerPack unid./pacote (${packs * unitsPerPack} un. total) • Validade: ${product.shelfLifeHours ~/ 24} dia(s)'
                      '${alreadyBakedToday > 0 ? " • Já lançado no dia: $alreadyBakedToday pct" : ""}',
                      style: AppTextStyles.bodySecondary,
                    ),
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
                            onSelected: (_) => setDialogState(() => unitsPerPack = opt),
                          );
                        }).toList(),
                      ),
                    ],
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: packsCtrl,
                            keyboardType: TextInputType.number,
                            autofocus: true,
                            onChanged: (_) => setDialogState(() {}),
                            decoration: const InputDecoration(
                              labelText: 'Pacotes na Vitrine *',
                              border: OutlineInputBorder(),
                            ),
                          ),
                        ),
                        if (isPF) ...[
                          const SizedBox(width: 12),
                          Expanded(
                            child: TextField(
                              controller: bandejasCtrl,
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(
                                labelText: 'Bandejas (Forno máx. 4)',
                                border: OutlineInputBorder(),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'Condição de Venda / Promoção',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: kPromoLabels.entries.map((e) {
                        return ChoiceChip(
                          visualDensity: VisualDensity.compact,
                          label: Text(e.value, style: const TextStyle(fontSize: 12)),
                          selected: promoType == e.key,
                          onSelected: (_) => setDialogState(() => promoType = e.key),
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
                          onSelected: (_) => setDialogState(() => shiftTag = e.key),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 12),
                    InputDecorator(
                      decoration: const InputDecoration(
                        labelText: 'Sessão de Assamento (Regra 2h)',
                        border: OutlineInputBorder(),
                        contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: sessionMode,
                          isExpanded: true,
                          items: [
                            const DropdownMenuItem(
                              value: 'auto',
                              child: Text('Automático (agrupa dentro de 2h)'),
                            ),
                            const DropdownMenuItem(
                              value: 'new',
                              child: Text('Iniciar nova fornada (sessão separada)'),
                            ),
                            ...sessions.map(
                              (s) => DropdownMenuItem(
                                value: s.id,
                                child: Text('Adicionar à Fornada #${s.sessionNumber} (${timeFmt.format(s.startedAt)})'),
                              ),
                            ),
                          ],
                          onChanged: (v) {
                            if (v != null) setDialogState(() => sessionMode = v);
                          },
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppColors.infoSoft,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        'Baixa automática no Inventário: -$embText ${kPackagingLabels[product.packagingType] ?? product.packagingType}',
                        style: const TextStyle(fontSize: 12.5, color: AppColors.info, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              OutlinedButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancelar'),
              ),
              FilledButton.icon(
                onPressed: packs > 0
                    ? () async {
                        await ref.read(productionServiceProvider).logFornada(
                              product: product,
                              retailPacksQty: packs,
                              bandejasQty: isPF ? (int.tryParse(bandejasCtrl.text) ?? 0) : 0,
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
                              content:
                                  Text('Fornada registrada: $packs pct$packTag de ${product.name} (-$embText emb.).'),
                              backgroundColor: AppColors.success,
                            ),
                          );
                        }
                      }
                    : null,
                icon: const Icon(Icons.local_fire_department, size: 18),
                label: const Text('Registrar'),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _showEditFornadaDialog(FornadaEntry entry, Product? product) async {
    final isPF = isPaoFrancesProduct(product);
    final packsCtrl = TextEditingController(text: '${entry.retailPacksQty}');
    final bandejasCtrl = TextEditingController(text: '${entry.bandejasQty}');
    int unitsPerPack = entry.unitsPerPack ?? product?.unitsPerPack ?? 3;
    String promoType = kPromoLabels.containsKey(entry.promoType) ? entry.promoType : kPromoNormal;
    String shiftTag = kShiftLabels.containsKey(entry.shiftTag) ? entry.shiftTag : kShiftManha;

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          final packs = int.tryParse(packsCtrl.text) ?? 0;

          return AlertDialog(
            title: const Text('Editar Fornada Registrada'),
            content: SizedBox(
              width: 460,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${product?.scaleCode ?? ""} | ${product?.name ?? "Produto"} (${product?.brand ?? ""})',
                      style: AppTextStyles.itemPrimary,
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
                            onSelected: (_) => setDialogState(() => unitsPerPack = opt),
                          );
                        }).toList(),
                      ),
                    ],
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: packsCtrl,
                            keyboardType: TextInputType.number,
                            autofocus: true,
                            onChanged: (_) => setDialogState(() {}),
                            decoration: const InputDecoration(
                              labelText: 'Pacotes na Vitrine *',
                              border: OutlineInputBorder(),
                            ),
                          ),
                        ),
                        if (isPF) ...[
                          const SizedBox(width: 12),
                          Expanded(
                            child: TextField(
                              controller: bandejasCtrl,
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(
                                labelText: 'Bandejas (Forno máx. 4)',
                                border: OutlineInputBorder(),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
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
                          onSelected: (_) => setDialogState(() => promoType = e.key),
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
                          onSelected: (_) => setDialogState(() => shiftTag = e.key),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'A diferença de embalagens será ajustada automaticamente no Inventário.',
                      style: AppTextStyles.bodySecondary,
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              OutlinedButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancelar'),
              ),
              FilledButton.icon(
                onPressed: packs > 0
                    ? () async {
                        await ref.read(productionServiceProvider).updateFornadaEntry(
                              entry: entry,
                              product: product,
                              newRetailPacksQty: packs,
                              newBandejasQty: isPF ? (int.tryParse(bandejasCtrl.text) ?? 0) : 0,
                              newUnitsPerPack: isPF ? unitsPerPack : null,
                              newPromoType: promoType,
                              newShiftTag: shiftTag,
                            );
                        if (ctx.mounted) Navigator.pop(ctx);
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Fornada atualizada e embalagens ajustadas.'),
                              backgroundColor: AppColors.success,
                            ),
                          );
                        }
                      }
                    : null,
                icon: const Icon(Icons.save_outlined, size: 18),
                label: const Text('Salvar'),
              ),
            ],
          );
        },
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

  Widget _buildProductTile({
    required Product prod,
    required List<BakingSession> sessions,
    required List<FornadaEntry> dayEntries,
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
    final targetTxt = hasTarget ? ' • Média $dowShort: ${_fmtEmb(wdAvg.avgVenda)}' : '';
    final dayBadgeLabel = '$dayPrefix: $bakedToday pct$bandejasTxt$targetTxt';

    final (Color badgeColor, Color badgeBg) = hitTarget
        ? (AppColors.warning, AppColors.warningSoft)
        : bakedToday > 0
            ? (AppColors.metricVenda, AppColors.metricVendaSoft)
            : (AppColors.textSecondary, AppColors.surfaceSubtle);

    return ListTile(
      dense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      leading: AppCodeChip(code: prod.scaleCode),
      title: Text(
        prod.name,
        style: AppTextStyles.itemPrimary.copyWith(
          color: isInactive7d ? AppColors.textSecondary : AppColors.textPrimary,
        ),
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 2),
          Text(
            '${prod.brand} • ${prod.unitsPerPack} unid./pct',
            style: AppTextStyles.bodySecondary,
          ),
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
        label: 'Lançar',
        icon: Icons.add,
        color: AppColors.diaRed,
        backgroundColor: AppColors.diaRedSoft,
        compact: true,
        onPressed: () => _showLogFornadaDialog(prod, sessions, dayEntries),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final dateIso = formatIsoDate(_selectedDate);
    final isToday = dateIso == formatIsoDate(DateTime.now());
    final dayPrefix = isToday ? 'Hoje' : DateFormat('dd/MM').format(_selectedDate);
    final dowShort = _weekdayShort[(_selectedDate.weekday - 1).clamp(0, 6)];
    final dateFmt = DateFormat('dd/MM/yyyy (EEEE)', 'pt_BR');
    final timeFmt = DateFormat('HH:mm');

    final productsAsync = ref.watch(productsStreamProvider);
    final sessionsAsync = ref.watch(sessionsByDateProvider(dateIso));
    final entriesAsync = ref.watch(fornadaByDateProvider(dateIso));
    final allFornadas = ref.watch(allFornadaStreamProvider).valueOrNull ?? [];
    final allPerdas = ref.watch(allPerdaStreamProvider).valueOrNull ?? [];
    final guardrailEnabled = ref.watch(weekdayGuardrailEnabledProvider);
    final dayZero = ref.watch(registryDayZeroProvider);
    final highLossFlags = ref.watch(highLossSkuFlagsProvider);
    final dayEntries = entriesAsync.valueOrNull ?? [];

    final recent7d = _computeRecent7dActivity(allFornadas);

    final bakedPacksByProd = <String, int>{};
    final bakedBandejasByProd = <String, int>{};
    for (final e in dayEntries) {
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
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                child: Row(
                  children: [
                    const Icon(Icons.calendar_today_outlined, size: 18, color: AppColors.diaRed),
                    const SizedBox(width: 10),
                    Text(
                      'Data da Fornada: ${dateFmt.format(_selectedDate)}',
                      style: AppTextStyles.itemPrimary,
                    ),
                    const SizedBox(width: 12),
                    OutlinedButton(
                      onPressed: _pickDate,
                      child: const Text('Alterar Data (até 7d)'),
                    ),
                    const SizedBox(width: 8),
                    if (!isToday)
                      TextButton(
                        onPressed: () => setState(() => _selectedDate = DateTime.now()),
                        child: const Text('Voltar para Hoje'),
                      ),
                    const Spacer(),
                    entriesAsync.when(
                      data: (entries) {
                        final totalPacks = entries.fold<int>(0, (s, e) => s + e.retailPacksQty);
                        final totalBandejas = entries.fold<int>(0, (s, e) => s + e.bandejasQty);
                        return Text(
                          totalBandejas > 0
                              ? 'Total do dia: $totalPacks pct • $totalBandejas bandejas (PF)'
                              : 'Total do dia: $totalPacks pct',
                          style: AppTextStyles.metricNumber(color: AppColors.metricFornada, fontSize: 14),
                        );
                      },
                      loading: () => const SizedBox.shrink(),
                      error: (_, _) => const SizedBox.shrink(),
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
                  // Esquerda: Seleção Categoria -> SubCategoria -> Produto (Prioridade 7 dias no topo)
                  Expanded(
                    flex: 3,
                    child: productsAsync.when(
                      loading: () => const Center(child: CircularProgressIndicator()),
                      error: (e, _) => Center(child: Text('Erro: $e')),
                      data: (allProducts) {
                        final active = allProducts.where((p) => p.isActive).toList();
                        final outOfStockCount = active.where((p) => p.isOutOfStock).length;
                        final query = _searchCtrl.text.trim().toLowerCase();

                        final subCategories = active
                            .where((p) =>
                                p.category == _selectedCategory &&
                                p.subCategory.isNotEmpty &&
                                (!_hideOutOfStock || !p.isOutOfStock))
                            .map((p) => p.subCategory)
                            .toSet()
                            .toList()
                          ..sort();

                        if (_selectedSubCategory != null && !subCategories.contains(_selectedSubCategory)) {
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

                        // Separa e ordena: assados nos últimos 7 dias no topo; não assados abaixo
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
                                        hintText: 'Busca rápida (Código, Nome ou Marca • Ctrl+F)...',
                                        onChanged: (_) => setState(() {}),
                                      ),
                                    ),
                                    if (outOfStockCount > 0) ...[
                                      const SizedBox(width: 8),
                                      FilterChip(
                                        label: Text(
                                          _hideOutOfStock
                                              ? 'Ocultando $outOfStockCount esgotado(s)'
                                              : 'Mostrando esgotados',
                                          style: const TextStyle(fontSize: 12),
                                        ),
                                        selected: !_hideOutOfStock,
                                        onSelected: (showAll) => setState(() => _hideOutOfStock = !showAll),
                                      ),
                                    ],
                                  ],
                                ),
                                const SizedBox(height: 10),
                                if (query.isEmpty) ...[
                                  Wrap(
                                    spacing: 6,
                                    runSpacing: 6,
                                    children: kProductCategories.map((cat) {
                                      return ChoiceChip(
                                        label: Text(cat, style: const TextStyle(fontSize: 12.5)),
                                        selected: _selectedCategory == cat,
                                        onSelected: (_) => setState(() {
                                          _selectedCategory = cat;
                                          _selectedSubCategory = null;
                                        }),
                                      );
                                    }).toList(),
                                  ),
                                  if (subCategories.length > 1) ...[
                                    const SizedBox(height: 8),
                                    Wrap(
                                      spacing: 6,
                                      runSpacing: 6,
                                      children: [
                                        FilterChip(
                                          label: const Text('Todas subcategorias', style: TextStyle(fontSize: 12)),
                                          selected: _selectedSubCategory == null,
                                          onSelected: (_) => setState(() => _selectedSubCategory = null),
                                        ),
                                        ...subCategories.map(
                                          (sub) => FilterChip(
                                            label: Text(sub, style: const TextStyle(fontSize: 12)),
                                            selected: _selectedSubCategory == sub,
                                            onSelected: (_) => setState(() => _selectedSubCategory = sub),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                  const Divider(height: 18),
                                ] else
                                  const SizedBox(height: 10),
                                Expanded(
                                  child: filtered.isEmpty
                                      ? const AppEmptyState(
                                          icon: Icons.bakery_dining_outlined,
                                          title: 'Nenhum produto disponível nesta seleção',
                                          subtitle:
                                              'Itens marcados como Esgotado no Inventário ficam ocultos automaticamente.',
                                        )
                                      : ListView(
                                          children: [
                                            for (int i = 0; i < activeRecent.length; i++) ...[
                                              if (i > 0) const Divider(height: 1),
                                              _buildProductTile(
                                                prod: activeRecent[i],
                                                sessions: sessions,
                                                dayEntries: dayEntries,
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
                                                _buildProductTile(
                                                  prod: inactiveOld[i],
                                                  sessions: sessions,
                                                  dayEntries: dayEntries,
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
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(width: 16),

                  // Direita: Sessões de Fornada Registradas no Dia
                  Expanded(
                    flex: 2,
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Sessões do Dia (Agrupamento 2h)', style: AppTextStyles.sectionTitle),
                            const Divider(height: 18),
                            Expanded(
                              child: sessionsAsync.when(
                                loading: () => const Center(child: CircularProgressIndicator()),
                                error: (e, _) => Text('Erro: $e'),
                                data: (sessions) {
                                  final entries = dayEntries;
                                  final products = productsAsync.valueOrNull ?? [];
                                  final prodMap = {for (final p in products) p.id: p};

                                  if (sessions.isEmpty || entries.isEmpty) {
                                    return const AppEmptyState(
                                      icon: Icons.local_fire_department_outlined,
                                      title: 'Nenhuma fornada registrada nesta data',
                                      subtitle: 'Selecione um produto à esquerda para lançar.',
                                    );
                                  }

                                  return ListView.separated(
                                    itemCount: sessions.length,
                                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                                    itemBuilder: (context, index) {
                                      final session = sessions[index];
                                      final sessionEntries =
                                          entries.where((e) => e.sessionId == session.id).toList();
                                      if (sessionEntries.isEmpty) return const SizedBox.shrink();

                                      final bandejasSum =
                                          sessionEntries.fold<int>(0, (s, e) => s + e.bandejasQty);
                                      final overOvenLimit = bandejasSum > 4;

                                      return Container(
                                        decoration: BoxDecoration(
                                          color: AppColors.surfaceSubtle,
                                          borderRadius: BorderRadius.circular(10),
                                          border: Border.all(color: AppColors.border),
                                        ),
                                        padding: const EdgeInsets.all(12),
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              children: [
                                                Text(
                                                  'Fornada #${session.sessionNumber} • ${timeFmt.format(session.startedAt)}',
                                                  style: AppTextStyles.itemPrimary.copyWith(fontSize: 13.5),
                                                ),
                                                const Spacer(),
                                                if (bandejasSum > 0)
                                                  AppStatusBadge(
                                                    label: '$bandejasSum/4 bandejas',
                                                    color: overOvenLimit ? AppColors.warning : AppColors.info,
                                                    backgroundColor:
                                                        overOvenLimit ? AppColors.warningSoft : AppColors.infoSoft,
                                                  ),
                                              ],
                                            ),
                                            const SizedBox(height: 8),
                                            ...sessionEntries.map((entry) {
                                              final prod = prodMap[entry.productId];
                                              final isPF = isPaoFrancesProduct(prod);
                                              final showBandejas = isPF && entry.bandejasQty > 0;
                                              final promoBadge = _buildPromoBadge(entry.promoType);
                                              final isTarde = entry.shiftTag == kShiftTardeNoite;
                                              final pfPackSize = entry.unitsPerPack ?? prod?.unitsPerPack ?? 3;

                                              return Padding(
                                                padding: const EdgeInsets.symmetric(vertical: 4),
                                                child: Column(
                                                  crossAxisAlignment: CrossAxisAlignment.start,
                                                  children: [
                                                    Row(
                                                      children: [
                                                        Expanded(
                                                          child: Text(
                                                            '${prod?.scaleCode ?? ""} ${prod?.name ?? "Produto"} (${prod?.brand ?? ""})',
                                                            style: const TextStyle(
                                                              fontSize: 12.5,
                                                              fontWeight: FontWeight.w600,
                                                            ),
                                                            overflow: TextOverflow.ellipsis,
                                                          ),
                                                        ),
                                                        Text(
                                                          '${entry.retailPacksQty} pct',
                                                          style: AppTextStyles.metricNumber(fontSize: 12.5),
                                                        ),
                                                        if (showBandejas)
                                                          Text(
                                                            ' (${entry.bandejasQty}b)',
                                                            style: AppTextStyles.bodySecondary,
                                                          ),
                                                        IconButton(
                                                          tooltip: 'Editar fornada',
                                                          visualDensity: VisualDensity.compact,
                                                          onPressed: () => _showEditFornadaDialog(entry, prod),
                                                          icon: const Icon(Icons.edit_outlined,
                                                              size: 17, color: AppColors.info),
                                                        ),
                                                        IconButton(
                                                          tooltip: 'Excluir e estornar embalagem',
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
                                                          icon: const Icon(Icons.delete_outline,
                                                              size: 17, color: AppColors.danger),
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
                                                              color:
                                                                  pfPackSize == 2 ? AppColors.warning : AppColors.info,
                                                              backgroundColor: pfPackSize == 2
                                                                  ? AppColors.warningSoft
                                                                  : AppColors.infoSoft,
                                                              fontSize: 10.5,
                                                            ),
                                                          if (promoBadge != null) promoBadge,
                                                          if (isTarde)
                                                            const AppStatusBadge(
                                                              label: 'Tarde/Noite',
                                                              color: AppColors.textSecondary,
                                                              backgroundColor: AppColors.surface,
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
}