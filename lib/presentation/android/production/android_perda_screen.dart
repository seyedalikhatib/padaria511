import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/database/app_database.dart';
import '../../../domain/services/inventory_service.dart';
import '../../../domain/services/production_service.dart';
import '../../shared/confirm_delete_dialog.dart';

class AndroidPerdaScreen extends ConsumerStatefulWidget {
  const AndroidPerdaScreen({super.key});

  @override
  ConsumerState<AndroidPerdaScreen> createState() => _AndroidPerdaScreenState();
}

class _AndroidPerdaScreenState extends ConsumerState<AndroidPerdaScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  DateTime _loggedDate = DateTime.now();
  bool _showAllCatalog = false;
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

  Future<void> _pickLoggedDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _loggedDate,
      firstDate: now.subtract(const Duration(days: 7)),
      lastDate: now,
      locale: const Locale('pt', 'BR'),
    );
    if (picked != null && mounted) setState(() => _loggedDate = picked);
  }

  Future<void> _showLogPerdaSheet({
    required Product product,
    required String defaultOriginDateIso,
    required List<OpenPackage> productOpenPackages,
    int? maxCap,
  }) async {
    int qty = 1;
    String cause = kCauseVencida;
    DateTime originDate = parseIsoDate(defaultOriginDateIso);
    DateTime causeDate = _loggedDate;
    final notesCtrl = TextEditingController();
    final activeOpens = productOpenPackages.where((o) => !o.isFinished).toList();
    String? selectedOpenPkgId = activeOpens.isNotEmpty
        ? activeOpens.first.id
        : (productOpenPackages.isNotEmpty ? productOpenPackages.first.id : null);
    final fmt = DateFormat('dd/MM/yyyy');

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final isExp = cause == kCauseVencida;
          final isDefect = cause == kCauseDefeito;
          final effectiveIso = formatIsoDate(isExp ? originDate : causeDate);
          final capApplies = maxCap != null && effectiveIso == defaultOriginDateIso;
          final exceeds = capApplies && qty > maxCap;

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
                  const SizedBox(height: 12),
                  InputDecorator(
                    decoration: const InputDecoration(
                      labelText: 'Causa da Perda',
                      border: OutlineInputBorder(),
                      isDense: true,
                      contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: cause,
                        isExpanded: true,
                        items: kPerdaCauses.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
                        onChanged: (v) {
                          if (v == null) return;
                          setSheetState(() {
                            cause = v;
                            if (cause == kCauseVencida) {
                              originDate = parseIsoDate(defaultOriginDateIso);
                            } else {
                              causeDate = _loggedDate;
                            }
                          });
                        },
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          isExp
                              ? 'Fornada origem: ${fmt.format(originDate)}'
                              : 'Dia da causa: ${fmt.format(causeDate)}',
                          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                        ),
                      ),
                      OutlinedButton(
                        onPressed: () async {
                          final picked = await showDatePicker(
                            context: ctx,
                            initialDate: isExp ? originDate : causeDate,
                            firstDate: _loggedDate.subtract(const Duration(days: 7)),
                            lastDate: _loggedDate,
                            locale: const Locale('pt', 'BR'),
                          );
                          if (picked != null) {
                            setSheetState(() {
                              if (isExp) {
                                originDate = picked;
                              } else {
                                causeDate = picked;
                              }
                            });
                          }
                        },
                        child: const Text('Alterar'),
                      ),
                    ],
                  ),
                  if (isDefect && productOpenPackages.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    InputDecorator(
                      decoration: const InputDecoration(
                        labelText: 'Pacote Aberto (Rastreio CD)',
                        border: OutlineInputBorder(),
                        isDense: true,
                        contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 4),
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
                                  'Aberto ${fmt.format(pkg.openedAt)} • ${pkg.cdReceivedDate ?? "CD s/ data"}',
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 12.5),
                                ),
                              ),
                            ),
                            const DropdownMenuItem<String?>(value: null, child: Text('Sem vínculo')),
                          ],
                          onChanged: (v) => setSheetState(() => selectedOpenPkgId = v),
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        capApplies ? 'Pacotes (máx. $maxCap)' : 'Pacotes descartados',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      Row(
                        children: [
                          IconButton.outlined(
                            onPressed: qty > 1 ? () => setSheetState(() => qty--) : null,
                            icon: const Icon(Icons.remove),
                          ),
                          SizedBox(
                            width: 48,
                            child: Text(
                              '$qty',
                              textAlign: TextAlign.center,
                              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                            ),
                          ),
                          IconButton.outlined(
                            onPressed: () => setSheetState(() => qty++),
                            icon: const Icon(Icons.add),
                          ),
                        ],
                      ),
                    ],
                  ),
                  if (exceeds)
                    Text(
                      'Excede o restante da fornada ($maxCap pct).',
                      style: const TextStyle(color: AppColors.danger, fontSize: 12),
                    ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: notesCtrl,
                    decoration: InputDecoration(
                      labelText: cause == 'Outro' ? 'Descreva o motivo *' : 'Observação (opcional)',
                      border: const OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    height: 46,
                    child: FilledButton.icon(
                      onPressed: (!exceeds)
                          ? () async {
                              if (cause == 'Outro' && notesCtrl.text.trim().isEmpty) return;
                              await ref.read(productionServiceProvider).logPerda(
                                    product: product,
                                    originDateIso: formatIsoDate(originDate),
                                    loggedDateIso: formatIsoDate(_loggedDate),
                                    causeDateIso: formatIsoDate(isExp ? _loggedDate : causeDate),
                                    openPackageId: isDefect ? selectedOpenPkgId : null,
                                    retailPacksQty: qty,
                                    cause: cause,
                                    notes: notesCtrl.text,
                                  );
                              if (ctx.mounted) Navigator.pop(ctx);
                              if (mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text('Perda: -$qty pct de ${product.name} ($cause).'),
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
    final loggedIso = formatIsoDate(_loggedDate);
    final shortFmt = DateFormat('dd/MM');
    final products = ref.watch(productsStreamProvider).valueOrNull ?? [];
    final allFornadas = ref.watch(allFornadaStreamProvider).valueOrNull ?? [];
    final allPerdas = ref.watch(allPerdaStreamProvider).valueOrNull ?? [];
    final allOpenPkgs = ref.watch(allOpenPackagesStreamProvider).valueOrNull ?? [];
    final todayPerdas = ref.watch(perdaByLoggedDateProvider(loggedIso)).valueOrNull ?? [];

    final prodMap = {for (final p in products) p.id: p};
    final openByProd = <String, List<OpenPackage>>{};
    for (final pkg in allOpenPkgs) {
      openByProd.putIfAbsent(pkg.productId, () => []).add(pkg);
    }

    final query = _searchCtrl.text.trim().toLowerCase();
    final cutoff = _loggedDate.subtract(const Duration(days: 4));
    final groupedFornadas = <String, int>{};
    for (final f in allFornadas) {
      final fDt = parseIsoDate(f.entryDate);
      if (fDt.isAfter(_loggedDate) || fDt.isBefore(cutoff)) continue;
      final k = '${f.productId}|${f.entryDate}';
      groupedFornadas[k] = (groupedFornadas[k] ?? 0) + f.retailPacksQty;
    }
    final lostByKey = <String, int>{};
    for (final p in allPerdas) {
      final k = '${p.productId}|${p.originDate}';
      lostByKey[k] = (lostByKey[k] ?? 0) + p.retailPacksQty;
    }

    final eligible = <EligiblePerdaBatch>[];
    for (final e in groupedFornadas.entries) {
      final parts = e.key.split('|');
      final prod = prodMap[parts[0]];
      if (prod == null) continue;
      if (query.isNotEmpty && !'${prod.scaleCode} ${prod.name} ${prod.brand}'.toLowerCase().contains(query)) {
        continue;
      }
      eligible.add(
        EligiblePerdaBatch(
          product: prod,
          originDate: parts[1],
          fornadaPacks: e.value,
          alreadyLostPacks: lostByKey[e.key] ?? 0,
        ),
      );
    }
    eligible.sort((a, b) => b.originDate.compareTo(a.originDate));

    final catalog = products
        .where((p) =>
            p.isActive &&
            (query.isEmpty || '${p.scaleCode} ${p.name} ${p.brand}'.toLowerCase().contains(query)))
        .toList();

    return Column(
      children: [
        Container(
          color: AppColors.surface,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            children: [
              const Icon(Icons.delete_outline, size: 17, color: AppColors.danger),
              const SizedBox(width: 8),
              Text(
                DateFormat('dd/MM/yyyy', 'pt_BR').format(_loggedDate),
                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
              ),
              const SizedBox(width: 8),
              OutlinedButton(
                onPressed: _pickLoggedDate,
                style: OutlinedButton.styleFrom(visualDensity: VisualDensity.compact),
                child: const Text('Data'),
              ),
              const Spacer(),
              FilterChip(
                label: const Text('Todos', style: TextStyle(fontSize: 12)),
                selected: _showAllCatalog,
                onSelected: (v) => setState(() => _showAllCatalog = v),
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
              Tab(text: 'Registradas (${todayPerdas.length})'),
            ],
          ),
        ),
        Expanded(
          child: TabBarView(
            controller: _tabController,
            children: [
              Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
                    child: TextField(
                      controller: _searchCtrl,
                      onChanged: (_) => setState(() {}),
                      decoration: const InputDecoration(
                        hintText: 'Filtrar produto...',
                        prefixIcon: Icon(Icons.search, size: 20),
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                    ),
                  ),
                  Expanded(
                    child: _showAllCatalog
                        ? ListView.separated(
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            itemCount: catalog.length,
                            separatorBuilder: (context, index) => const Divider(height: 1),
                            itemBuilder: (context, index) {
                              final prod = catalog[index];
                              return ListTile(
                                dense: true,
                                contentPadding: EdgeInsets.zero,
                                title: Text('${prod.scaleCode} | ${prod.name}',
                                    style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                                subtitle: Text(prod.brand, style: const TextStyle(fontSize: 12)),
                                trailing: OutlinedButton(
                                  onPressed: () => _showLogPerdaSheet(
                                    product: prod,
                                    defaultOriginDateIso:
                                        formatIsoDate(_loggedDate.subtract(const Duration(days: 1))),
                                    productOpenPackages: openByProd[prod.id] ?? [],
                                  ),
                                  child: const Text('Perda'),
                                ),
                              );
                            },
                          )
                        : eligible.isEmpty
                            ? const Center(
                                child: Text(
                                  'Nenhuma fornada recente.\nAtive "Todos" para modo livre.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(color: AppColors.textSecondary),
                                ),
                              )
                            : ListView.separated(
                                padding: const EdgeInsets.symmetric(horizontal: 12),
                                itemCount: eligible.length,
                                separatorBuilder: (context, index) => const Divider(height: 1),
                                itemBuilder: (context, index) {
                                  final item = eligible[index];
                                  return ListTile(
                                    dense: true,
                                    contentPadding: EdgeInsets.zero,
                                    title: Text(
                                      '${shortFmt.format(parseIsoDate(item.originDate))} • ${item.product.name}',
                                      style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                                    ),
                                    subtitle: Text(
                                      'Fornada: ${item.fornadaPacks} • Rest.: ${item.remainingPacks} pct',
                                      style: const TextStyle(fontSize: 12),
                                    ),
                                    trailing: FilledButton(
                                      onPressed: item.remainingPacks > 0
                                          ? () => _showLogPerdaSheet(
                                                product: item.product,
                                                defaultOriginDateIso: item.originDate,
                                                productOpenPackages: openByProd[item.product.id] ?? [],
                                                maxCap: item.remainingPacks,
                                              )
                                          : null,
                                      child: const Text('Perda'),
                                    ),
                                  );
                                },
                              ),
                  ),
                ],
              ),
              todayPerdas.isEmpty
                  ? const Center(
                      child: Text('Nenhuma perda nesta data.', style: TextStyle(color: AppColors.textSecondary)),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.all(12),
                      itemCount: todayPerdas.length,
                      separatorBuilder: (context, index) => const Divider(height: 1),
                      itemBuilder: (context, index) {
                        final entry = todayPerdas[index];
                        final prod = prodMap[entry.productId];
                        return ListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          title: Text('${prod?.scaleCode ?? ""} ${prod?.name ?? "Produto"}',
                              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                          subtitle: Text('${entry.cause} • ${shortFmt.format(parseIsoDate(entry.originDate))}'),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text('-${entry.retailPacksQty} pct',
                                  style: const TextStyle(color: AppColors.danger, fontWeight: FontWeight.w700)),
                              IconButton(
                                visualDensity: VisualDensity.compact,
                                onPressed: () async {
                                  final ok = await confirmDeleteDialog(
                                    context,
                                    title: 'Remover Perda?',
                                    message:
                                        'Deseja remover o registro de perda (-${entry.retailPacksQty} pct de ${prod?.name ?? "Produto"})?',
                                  );
                                  if (ok) {
                                    await ref.read(productionServiceProvider).deletePerdaEntry(entry.id);
                                  }
                                },
                                icon: const Icon(Icons.delete_outline, size: 18, color: AppColors.danger),
                              ),
                            ],
                          ),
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