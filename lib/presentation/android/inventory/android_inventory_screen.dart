import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/database/app_database.dart';
import '../../../domain/services/export_archive_service.dart';
import '../../../domain/services/inventory_service.dart';

class AndroidInventoryScreen extends ConsumerStatefulWidget {
  const AndroidInventoryScreen({super.key});

  @override
  ConsumerState<AndroidInventoryScreen> createState() => _AndroidInventoryScreenState();
}

class _AndroidInventoryScreenState extends ConsumerState<AndroidInventoryScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  final _searchCtrl = TextEditingController();
  String _categoryFilter = 'Todas';
  String _consumableCat = 'Todos';
  bool _exportingPdf = false;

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

  String _fmtQty(double v) =>
      v == v.roundToDouble() ? v.toInt().toString() : v.toStringAsFixed(1).replaceAll('.', ',');

  Future<void> _exportPdf({required bool teamReport}) async {
    setState(() => _exportingPdf = true);
    try {
      final exporter = ref.read(exportArchiveServiceProvider);
      if (teamReport) {
        await exporter.exportTeamFreezerInventoryPdf();
      } else {
        await exporter.exportCorporateInventoryPdf();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erro ao gerar PDF: $e'), backgroundColor: AppColors.danger),
        );
      }
    } finally {
      if (mounted) setState(() => _exportingPdf = false);
    }
  }

  Future<void> _showProductActionsSheet(
    Product product,
    List<OpenPackage> opens,
    List<CdReceipt> receipts,
  ) async {
    final activeReceipts = receipts.where((r) => r.remainingSealedQty > 0).toList();
    final fmt = DateFormat('dd/MM/yyyy');

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => Padding(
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
                '${product.brand} • Pós Aberto: ${product.postOpenCode ?? "A definir"} (${product.postOpenValidityDays}d)',
                style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 14),

              // Ações rápidas: Abrir 1 pacote / Receber do CD / Transferir Reserva
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  FilledButton.icon(
                    onPressed: product.qtyPadariaFechados > 0
                        ? () async {
                            final firstReceipt = activeReceipts.isNotEmpty ? activeReceipts.first : null;
                            await ref.read(inventoryServiceProvider).openPackage(
                                  product,
                                  cdReceiptId: firstReceipt?.id,
                                  cdReceivedDateIso: firstReceipt?.receivedDate,
                                );
                            if (ctx.mounted) Navigator.pop(ctx);
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('1 pacote aberto de ${product.name}.'),
                                  backgroundColor: AppColors.success,
                                ),
                              );
                            }
                          }
                        : null,
                    icon: const Icon(Icons.open_in_new, size: 17),
                    label: const Text('Abrir 1 Pacote'),
                  ),
                  OutlinedButton.icon(
                    onPressed: () {
                      Navigator.pop(ctx);
                      _showCdReceiptSheet(product);
                    },
                    icon: const Icon(Icons.local_shipping_outlined, size: 17, color: AppColors.success),
                    label: const Text('Receber CD'),
                  ),
                  if (product.qtyReservaBranco > 0)
                    OutlinedButton.icon(
                      onPressed: () async {
                        await ref
                            .read(inventoryServiceProvider)
                            .transferToPadaria(product, fromFreezer: 'branco', qty: 1);
                        if (ctx.mounted) Navigator.pop(ctx);
                      },
                      icon: const Icon(Icons.swap_horiz, size: 17),
                      label: const Text('1 Branco → Padaria'),
                    ),
                  if (product.qtyReservaVidro > 0)
                    OutlinedButton.icon(
                      onPressed: () async {
                        await ref
                            .read(inventoryServiceProvider)
                            .transferToPadaria(product, fromFreezer: 'vidro', qty: 1);
                        if (ctx.mounted) Navigator.pop(ctx);
                      },
                      icon: const Icon(Icons.swap_horiz, size: 17),
                      label: const Text('1 Vidro → Padaria'),
                    ),
                ],
              ),

              if (opens.isNotEmpty) ...[
                const Divider(height: 22),
                Text('Pacotes Abertos (${opens.length})',
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
                const SizedBox(height: 6),
                ...opens.map((pkg) {
                  final expired = pkg.expiresAt.isBefore(DateTime.now());
                  return ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    title: Text('Aberto em ${fmt.format(pkg.openedAt)}'),
                    subtitle: Text(
                      '${expired ? "VENCIDO" : "Vence"} ${fmt.format(pkg.expiresAt)}'
                      '${pkg.cdReceivedDate != null ? " • CD ${pkg.cdReceivedDate}" : ""}',
                      style: TextStyle(
                        fontSize: 12,
                        color: expired ? AppColors.danger : AppColors.textSecondary,
                      ),
                    ),
                    trailing: OutlinedButton(
                      onPressed: () async {
                        await ref.read(inventoryServiceProvider).finishOpenPackage(pkg.id);
                        if (ctx.mounted) Navigator.pop(ctx);
                      },
                      child: const Text('Finalizar'),
                    ),
                  );
                }),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showCdReceiptSheet(Product product) async {
    DateTime receivedDate = DateTime.now();
    String destination = 'branco';
    int qty = 1;
    final fmt = DateFormat('dd/MM/yyyy');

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
              Text('Receber do CD — ${product.name}',
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15.5)),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(child: Text('Data CD: ${fmt.format(receivedDate)}')),
                  OutlinedButton(
                    onPressed: () async {
                      final picked = await showDatePicker(
                        context: ctx,
                        initialDate: receivedDate,
                        firstDate: DateTime.now().subtract(const Duration(days: 60)),
                        lastDate: DateTime.now(),
                        locale: const Locale('pt', 'BR'),
                      );
                      if (picked != null) setSheetState(() => receivedDate = picked);
                    },
                    child: const Text('Alterar'),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                children: [
                  ChoiceChip(
                    label: const Text('Padaria'),
                    selected: destination == 'padaria',
                    onSelected: (_) => setSheetState(() => destination = 'padaria'),
                  ),
                  ChoiceChip(
                    label: const Text('Reserva Branco'),
                    selected: destination == 'branco',
                    onSelected: (_) => setSheetState(() => destination = 'branco'),
                  ),
                  ChoiceChip(
                    label: const Text('Reserva Vidro'),
                    selected: destination == 'vidro',
                    onSelected: (_) => setSheetState(() => destination = 'vidro'),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Pacotes fechados:', style: TextStyle(fontWeight: FontWeight.w600)),
                  Row(
                    children: [
                      IconButton.outlined(
                        onPressed: qty > 1 ? () => setSheetState(() => qty--) : null,
                        icon: const Icon(Icons.remove),
                      ),
                      SizedBox(
                        width: 44,
                        child: Text('$qty',
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                      ),
                      IconButton.outlined(
                        onPressed: () => setSheetState(() => qty++),
                        icon: const Icon(Icons.add),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                height: 46,
                child: FilledButton.icon(
                  onPressed: () async {
                    await ref.read(inventoryServiceProvider).receiveFromCd(
                          product: product,
                          receivedDateIso: DateFormat('yyyy-MM-dd').format(receivedDate),
                          destinationFreezer: destination,
                          sealedPacksQty: qty,
                        );
                    if (ctx.mounted) Navigator.pop(ctx);
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Recebido do CD: +$qty pct de ${product.name}.'),
                          backgroundColor: AppColors.success,
                        ),
                      );
                    }
                  },
                  icon: const Icon(Icons.local_shipping_outlined),
                  label: const Text('Confirmar Recebimento'),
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
    final productsAsync = ref.watch(productsStreamProvider);
    final openPkgs = ref.watch(activeOpenPackagesStreamProvider).valueOrNull ?? [];
    final receipts = ref.watch(cdReceiptsStreamProvider).valueOrNull ?? [];
    final consumablesAsync = ref.watch(consumablesStreamProvider);

    final openByProd = <String, List<OpenPackage>>{};
    for (final pkg in openPkgs) {
      openByProd.putIfAbsent(pkg.productId, () => []).add(pkg);
    }
    final receiptsByProd = <String, List<CdReceipt>>{};
    for (final r in receipts) {
      receiptsByProd.putIfAbsent(r.productId, () => []).add(r);
    }

    return Column(
      children: [
        // Barra de Exportação PDF (Corporativo e Equipe 3-Freezers)
        Container(
          color: AppColors.surface,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _exportingPdf ? null : () => _exportPdf(teamReport: false),
                  icon: const Icon(Icons.picture_as_pdf_outlined, size: 17, color: AppColors.diaRed),
                  label: const Text('PDF Corporativo', style: TextStyle(fontSize: 12.5)),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: FilledButton.icon(
                  onPressed: _exportingPdf ? null : () => _exportPdf(teamReport: true),
                  icon: const Icon(Icons.kitchen_outlined, size: 17),
                  label: const Text('PDF Equipe (3F)', style: TextStyle(fontSize: 12.5)),
                ),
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
            tabs: const [
              Tab(text: 'Produtos (3 Freezers)'),
              Tab(text: 'Consumíveis'),
            ],
          ),
        ),
        Expanded(
          child: TabBarView(
            controller: _tabController,
            children: [
              // Aba 1: Produtos (3 Freezers)
              productsAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, _) => Center(child: Text('Erro: $e')),
                data: (products) {
                  final q = _searchCtrl.text.trim().toLowerCase();
                  final filtered = products.where((p) {
                    if (!p.isActive) return false;
                    if (_categoryFilter != 'Todas' && p.category != _categoryFilter) return false;
                    if (q.isNotEmpty && !'${p.scaleCode} ${p.name} ${p.brand}'.toLowerCase().contains(q)) {
                      return false;
                    }
                    return true;
                  }).toList();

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
                      SizedBox(
                        height: 40,
                        child: ListView(
                          scrollDirection: Axis.horizontal,
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          children: ['Todas', ...kProductCategories]
                              .map(
                                (c) => Padding(
                                  padding: const EdgeInsets.only(right: 6),
                                  child: ChoiceChip(
                                    label: Text(c, style: const TextStyle(fontSize: 12)),
                                    selected: _categoryFilter == c,
                                    onSelected: (_) => setState(() => _categoryFilter = c),
                                  ),
                                ),
                              )
                              .toList(),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Expanded(
                        child: ListView.separated(
                          padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
                          itemCount: filtered.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 8),
                          itemBuilder: (_, index) {
                            final prod = filtered[index];
                            final opens = openByProd[prod.id] ?? [];
                            final prodReceipts = receiptsByProd[prod.id] ?? [];

                            return Card(
                              child: Padding(
                                padding: const EdgeInsets.all(12),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            '${prod.scaleCode} | ${prod.name}',
                                            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                        TextButton(
                                          onPressed: () =>
                                              _showProductActionsSheet(prod, opens, prodReceipts),
                                          child: Text('Ações (${opens.length} ab.)',
                                              style: const TextStyle(fontSize: 12)),
                                        ),
                                      ],
                                    ),
                                    Text(
                                      prod.brand,
                                      style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
                                    ),
                                    const SizedBox(height: 8),
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        _miniFreezerStepper(
                                          label: 'Padaria',
                                          value: prod.qtyPadariaFechados,
                                          onMinus: () => ref
                                              .read(inventoryServiceProvider)
                                              .adjustFreezerQty(prod, deltaPadaria: -1),
                                          onPlus: () => ref
                                              .read(inventoryServiceProvider)
                                              .adjustFreezerQty(prod, deltaPadaria: 1),
                                        ),
                                        _miniFreezerStepper(
                                          label: 'Branco',
                                          value: prod.qtyReservaBranco,
                                          onMinus: () => ref
                                              .read(inventoryServiceProvider)
                                              .adjustFreezerQty(prod, deltaBranco: -1),
                                          onPlus: () => ref
                                              .read(inventoryServiceProvider)
                                              .adjustFreezerQty(prod, deltaBranco: 1),
                                        ),
                                        _miniFreezerStepper(
                                          label: 'Vidro',
                                          value: prod.qtyReservaVidro,
                                          onMinus: () => ref
                                              .read(inventoryServiceProvider)
                                              .adjustFreezerQty(prod, deltaVidro: -1),
                                          onPlus: () => ref
                                              .read(inventoryServiceProvider)
                                              .adjustFreezerQty(prod, deltaVidro: 1),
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

              // Aba 2: Consumíveis
              consumablesAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, _) => Center(child: Text('Erro: $e')),
                data: (items) {
                  final filtered = _consumableCat == 'Todos'
                      ? items
                      : items.where((c) => c.category == _consumableCat).toList();

                  return Column(
                    children: [
                      SizedBox(
                        height: 46,
                        child: ListView(
                          scrollDirection: Axis.horizontal,
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          children: ['Todos', ...kConsumableCategories]
                              .map(
                                (c) => Padding(
                                  padding: const EdgeInsets.only(right: 6),
                                  child: ChoiceChip(
                                    label: Text(c, style: const TextStyle(fontSize: 12)),
                                    selected: _consumableCat == c,
                                    onSelected: (_) => setState(() => _consumableCat = c),
                                  ),
                                ),
                              )
                              .toList(),
                        ),
                      ),
                      Expanded(
                        child: ListView.separated(
                          padding: const EdgeInsets.fromLTRB(12, 4, 12, 16),
                          itemCount: filtered.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 6),
                          itemBuilder: (_, index) {
                            final c = filtered[index];
                            final step = c.name.toLowerCase().contains('celofane') ? 0.5 : 1.0;

                            return Card(
                              child: ListTile(
                                dense: true,
                                title: Text(c.name, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                                subtitle: Text('${c.category} • P${c.priorityTier}'),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(
                                      visualDensity: VisualDensity.compact,
                                      onPressed: c.sealedQty > 0
                                          ? () => ref.read(inventoryServiceProvider).adjustConsumableQty(c, -step)
                                          : null,
                                      icon: const Icon(Icons.remove_circle_outline, size: 20),
                                    ),
                                    Text(
                                      '${_fmtQty(c.sealedQty)} ${c.unitLabel}',
                                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5),
                                    ),
                                    IconButton(
                                      visualDensity: VisualDensity.compact,
                                      onPressed: () =>
                                          ref.read(inventoryServiceProvider).adjustConsumableQty(c, step),
                                      icon: const Icon(Icons.add_circle_outline, size: 20),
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

  Widget _miniFreezerStepper({
    required String label,
    required int value,
    required VoidCallback onMinus,
    required VoidCallback onPlus,
  }) {
    return Column(
      children: [
        Text(label, style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              visualDensity: VisualDensity.compact,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
              onPressed: value > 0 ? onMinus : null,
              icon: const Icon(Icons.remove_circle_outline, size: 19),
            ),
            SizedBox(
              width: 24,
              child: Text(
                '$value',
                textAlign: TextAlign.center,
                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5),
              ),
            ),
            IconButton(
              visualDensity: VisualDensity.compact,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
              onPressed: onPlus,
              icon: const Icon(Icons.add_circle_outline, size: 19),
            ),
          ],
        ),
      ],
    );
  }
}