import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/database/app_database.dart';
import '../../../domain/services/inventory_service.dart';
import '../../../domain/services/production_service.dart';
import '../../shared/confirm_delete_dialog.dart';
import '../../shared/ui_kit.dart';

class FornadaScreen extends ConsumerStatefulWidget {
  const FornadaScreen({super.key});

  @override
  ConsumerState<FornadaScreen> createState() => _FornadaScreenState();
}

class _FornadaScreenState extends ConsumerState<FornadaScreen> {
  DateTime _selectedDate = DateTime.now();
  String _selectedCategory = kProductCategories.first;
  String? _selectedSubCategory;
  final _searchCtrl = TextEditingController();

  bool _isPaoFrances(Product? p) => p?.category == 'Pães Franceses';

  String _fmtEmb(double v) =>
      v == v.roundToDouble() ? v.toInt().toString() : v.toStringAsFixed(1).replaceAll('.', ',');

  @override
  void dispose() {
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

  Future<void> _showLogFornadaDialog(
    Product product,
    List<BakingSession> sessions,
    List<FornadaEntry> dayEntries,
  ) async {
    final isPF = _isPaoFrances(product);
    final packsCtrl = TextEditingController(text: '1');
    final bandejasCtrl = TextEditingController(text: isPF ? '1' : '0');
    final dateIso = formatIsoDate(_selectedDate);
    String sessionMode = 'auto';
    String promoType = _stickyPromoForProduct(product.id, dayEntries);
    String shiftTag = defaultShiftTagForDate(dateIso);
    final timeFmt = DateFormat('HH:mm');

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
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${product.unitsPerPack} unid./pacote • Validade: ${product.shelfLifeHours ~/ 24} dia(s)',
                      style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
                    ),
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

                    // Seletor 4-vias: Normal / Desconto Loja / Promoção Empresa / Desconto Tarde
                    const Text('Condição de Venda / Promoção',
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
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

                    // Turno da Fornada (Manhã vs Tarde/Noite 12h+)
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
                              content: Text('Fornada registrada: $packs pct de ${product.name} (-$embText emb.).'),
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
    final isPF = _isPaoFrances(product);
    final packsCtrl = TextEditingController(text: '${entry.retailPacksQty}');
    final bandejasCtrl = TextEditingController(text: '${entry.bandejasQty}');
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
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                    ),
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
                      style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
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

  @override
  Widget build(BuildContext context) {
    final dateIso = formatIsoDate(_selectedDate);
    final dateFmt = DateFormat('dd/MM/yyyy (EEEE)', 'pt_BR');
    final timeFmt = DateFormat('HH:mm');

    final productsAsync = ref.watch(productsStreamProvider);
    final sessionsAsync = ref.watch(sessionsByDateProvider(dateIso));
    final entriesAsync = ref.watch(fornadaByDateProvider(dateIso));
    final dayEntries = entriesAsync.valueOrNull ?? [];

    return Column(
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
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                ),
                const SizedBox(width: 12),
                OutlinedButton(
                  onPressed: _pickDate,
                  child: const Text('Alterar Data (até 7d)'),
                ),
                const SizedBox(width: 8),
                if (dateIso != formatIsoDate(DateTime.now()))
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
                      style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.diaRed),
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
              // Esquerda: Seleção estrita Categoria -> SubCategoria -> Produto
              Expanded(
                flex: 3,
                child: productsAsync.when(
                  loading: () => const Center(child: CircularProgressIndicator()),
                  error: (e, _) => Center(child: Text('Erro: $e')),
                  data: (allProducts) {
                    final active = allProducts.where((p) => p.isActive).toList();
                    final query = _searchCtrl.text.trim().toLowerCase();

                    final subCategories = active
                        .where((p) => p.category == _selectedCategory && p.subCategory.isNotEmpty)
                        .map((p) => p.subCategory)
                        .toSet()
                        .toList()
                      ..sort();

                    if (_selectedSubCategory != null && !subCategories.contains(_selectedSubCategory)) {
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

                    return Card(
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            AppSearchBar(
                              controller: _searchCtrl,
                              hintText: 'Busca rápida (Código Balança, Nome ou Marca)...',
                              onChanged: (_) => setState(() {}),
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
                                      title: 'Nenhum produto ativo nesta seleção',
                                    )
                                  : ListView.separated(
                                      itemCount: filtered.length,
                                      separatorBuilder: (_, _) => const Divider(height: 1),
                                      itemBuilder: (context, index) {
                                        final prod = filtered[index];
                                        return ListTile(
                                          dense: true,
                                          contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                          leading: Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                                            decoration: BoxDecoration(
                                              color: AppColors.background,
                                              borderRadius: BorderRadius.circular(4),
                                              border: Border.all(color: AppColors.border),
                                            ),
                                            child: Text(
                                              prod.scaleCode,
                                              style: const TextStyle(
                                                fontFamily: 'Consolas',
                                                fontWeight: FontWeight.w700,
                                                fontSize: 12,
                                              ),
                                            ),
                                          ),
                                          title: Text(
                                            prod.name,
                                            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5),
                                          ),
                                          subtitle: Text(
                                            '${prod.brand} • ${prod.unitsPerPack} unid./pct',
                                            style: const TextStyle(fontSize: 12),
                                          ),
                                          trailing: FilledButton.icon(
                                            onPressed: () => _showLogFornadaDialog(prod, sessions, dayEntries),
                                            icon: const Icon(Icons.add, size: 16),
                                            label: const Text('Lançar'),
                                          ),
                                        );
                                      },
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
                        Text('Sessões do Dia (Agrupamento 2h)', style: Theme.of(context).textTheme.titleMedium),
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
                                      color: AppColors.background,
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
                                              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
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
                                          final showBandejas = _isPaoFrances(prod) && entry.bandejasQty > 0;
                                          final promoBadge = _buildPromoBadge(entry.promoType);
                                          final isTarde = entry.shiftTag == kShiftTardeNoite;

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
                                                        style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                                                        overflow: TextOverflow.ellipsis,
                                                      ),
                                                    ),
                                                    Text(
                                                      '${entry.retailPacksQty} pct',
                                                      style: const TextStyle(
                                                        fontWeight: FontWeight.w700,
                                                        fontSize: 12.5,
                                                      ),
                                                    ),
                                                    if (showBandejas)
                                                      Text(
                                                        ' (${entry.bandejasQty}b)',
                                                        style: const TextStyle(
                                                          fontSize: 12,
                                                          color: AppColors.textSecondary,
                                                        ),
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
    );
  }
}