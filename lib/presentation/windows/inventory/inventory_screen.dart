import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/database/app_database.dart';
import '../../../domain/services/inventory_service.dart';
import 'product_editor_dialog.dart';

class InventoryScreen extends ConsumerStatefulWidget {
  const InventoryScreen({super.key});

  @override
  ConsumerState<InventoryScreen> createState() => _InventoryScreenState();
}

class _InventoryScreenState extends ConsumerState<InventoryScreen> with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  // Filtros — Aba Produtos
  final _searchCtrl = TextEditingController();
  String _stockFilter = 'todos'; // todos, em_estoque, sem_estoque, acabando, inativos
  String _categoryFilter = 'Todas';

  // Filtro — Aba Consumíveis
  String _consumableCategory = 'Todos';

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

  String _fmtQty(double v) {
    if (v == v.roundToDouble()) return v.toInt().toString();
    return v.toStringAsFixed(1).replaceAll('.', ',');
  }

  String _fmtIsoToBr(String iso) {
    final dt = DateTime.tryParse(iso);
    if (dt == null) return iso;
    return DateFormat('dd/MM/yyyy').format(dt);
  }

  Future<void> _openProductEditor([Product? product]) async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => ProductEditorDialog(product: product),
    );
    if (saved == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Produto salvo e sincronizado com itens_produtos.txt.'),
          backgroundColor: AppColors.success,
        ),
      );
    }
  }

  /// Registra recebimento de pacotes fechados do CD (Centro de Distribuição)
  Future<void> _showCdReceiptDialog(Product product) async {
    DateTime receivedDate = DateTime.now();
    String destination = 'branco';
    final qtyCtrl = TextEditingController(text: '1');
    final noteCtrl = TextEditingController();
    final fmt = DateFormat('dd/MM/yyyy');

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          final qty = int.tryParse(qtyCtrl.text) ?? 0;

          return AlertDialog(
            title: const Text('Recebimento do CD (Centro de Distribuição)'),
            content: SizedBox(
              width: 460,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${product.scaleCode} | ${product.name} | ${product.brand}',
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Data de recebimento do CD: ${fmt.format(receivedDate)}',
                          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5),
                        ),
                      ),
                      OutlinedButton(
                        onPressed: () async {
                          final picked = await showDatePicker(
                            context: ctx,
                            initialDate: receivedDate,
                            firstDate: DateTime.now().subtract(const Duration(days: 60)),
                            lastDate: DateTime.now(),
                            locale: const Locale('pt', 'BR'),
                          );
                          if (picked != null) {
                            setDialogState(() => receivedDate = picked);
                          }
                        },
                        child: const Text('Alterar Data'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  const Text('Freezer de destino:', style: TextStyle(fontSize: 13)),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    children: [
                      ChoiceChip(
                        label: const Text('Padaria'),
                        selected: destination == 'padaria',
                        onSelected: (_) => setDialogState(() => destination = 'padaria'),
                      ),
                      ChoiceChip(
                        label: const Text('Reserva Branco'),
                        selected: destination == 'branco',
                        onSelected: (_) => setDialogState(() => destination = 'branco'),
                      ),
                      ChoiceChip(
                        label: const Text('Reserva Vidro'),
                        selected: destination == 'vidro',
                        onSelected: (_) => setDialogState(() => destination = 'vidro'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: qtyCtrl,
                    keyboardType: TextInputType.number,
                    autofocus: true,
                    onChanged: (_) => setDialogState(() {}),
                    decoration: const InputDecoration(
                      labelText: 'Quantidade de pacotes fechados recebidos *',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: noteCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Lote / Observação do CD (opcional)',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              OutlinedButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancelar'),
              ),
              FilledButton.icon(
                onPressed: qty > 0
                    ? () async {
                        final iso = DateFormat('yyyy-MM-dd').format(receivedDate);
                        await ref.read(inventoryServiceProvider).receiveFromCd(
                              product: product,
                              receivedDateIso: iso,
                              destinationFreezer: destination,
                              sealedPacksQty: qty,
                              batchNote: noteCtrl.text,
                            );
                        if (ctx.mounted) Navigator.pop(ctx);
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                'Recebido do CD (${fmt.format(receivedDate)}): +$qty pct de ${product.name}.',
                              ),
                              backgroundColor: AppColors.success,
                            ),
                          );
                        }
                      }
                    : null,
                icon: const Icon(Icons.local_shipping_outlined, size: 18),
                label: const Text('Registrar Recebimento'),
              ),
            ],
          );
        },
      ),
    );
  }

  /// Abre 1 pacote fechado vinculando opcionalmente ao lote recebido do CD (FIFO)
  Future<void> _showOpenNewPackageDialog(Product product, List<CdReceipt> productReceipts) async {
    if (product.qtyPadariaFechados <= 0) return;

    final activeReceipts = productReceipts.where((r) => r.remainingSealedQty > 0).toList();
    String selectedMode = activeReceipts.isNotEmpty ? activeReceipts.first.id : 'manual';
    DateTime? manualCdDate;
    final fmt = DateFormat('dd/MM/yyyy');

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Abrir 1 Pacote (Pós Aberto + Rastreio CD)'),
          content: SizedBox(
            width: 460,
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
                  'Pós Aberto: ${product.postOpenCode ?? "A definir"} • Validade: ${product.postOpenValidityDays} dias',
                  style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
                ),
                const SizedBox(height: 16),
                InputDecorator(
                  decoration: const InputDecoration(
                    labelText: 'Origem do Pacote Fechado (Recebimento do CD)',
                    border: OutlineInputBorder(),
                    contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: selectedMode,
                      isExpanded: true,
                      items: [
                        ...activeReceipts.map(
                          (r) => DropdownMenuItem(
                            value: r.id,
                            child: Text(
                              'CD ${_fmtIsoToBr(r.receivedDate)} (${r.remainingSealedQty} pct rest.)${r.batchNote != null ? " • ${r.batchNote}" : ""}',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                        const DropdownMenuItem(
                          value: 'manual',
                          child: Text('Informar data do CD manualmente / Sem data'),
                        ),
                      ],
                      onChanged: (v) {
                        if (v != null) setDialogState(() => selectedMode = v);
                      },
                    ),
                  ),
                ),
                if (selectedMode == 'manual') ...[
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          manualCdDate != null
                              ? 'Data recebimento CD: ${fmt.format(manualCdDate!)}'
                              : 'Data recebimento CD: Não informada (pode preencher depois)',
                          style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
                        ),
                      ),
                      OutlinedButton(
                        onPressed: () async {
                          final picked = await showDatePicker(
                            context: ctx,
                            initialDate: manualCdDate ?? DateTime.now(),
                            firstDate: DateTime.now().subtract(const Duration(days: 90)),
                            lastDate: DateTime.now(),
                            locale: const Locale('pt', 'BR'),
                          );
                          if (picked != null) {
                            setDialogState(() => manualCdDate = picked);
                          }
                        },
                        child: const Text('Escolher Data CD'),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          actions: [
            OutlinedButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancelar'),
            ),
            FilledButton.icon(
              onPressed: () async {
                final String? cdId = selectedMode == 'manual' ? null : selectedMode;
                final String? cdDateIso = selectedMode == 'manual' && manualCdDate != null
                    ? DateFormat('yyyy-MM-dd').format(manualCdDate!)
                    : null;
                await ref.read(inventoryServiceProvider).openPackage(
                      product,
                      cdReceiptId: cdId,
                      cdReceivedDateIso: cdDateIso,
                    );
                if (ctx.mounted) Navigator.pop(ctx);
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('1 pacote aberto de ${product.name} registrado no Freezer da Padaria.'),
                      backgroundColor: AppColors.success,
                    ),
                  );
                }
              },
              icon: const Icon(Icons.open_in_new, size: 17),
              label: const Text('Abrir Pacote'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showTransferDialog(Product product) async {
    String source = product.qtyReservaBranco > 0 ? 'branco' : 'vidro';
    int maxAvailable = source == 'branco' ? product.qtyReservaBranco : product.qtyReservaVidro;
    int qty = 1;

    if (product.qtyReservaBranco == 0 && product.qtyReservaVidro == 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Sem pacotes fechados na Área de Reserva para transferir.'),
          backgroundColor: AppColors.warning,
        ),
      );
      return;
    }

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          maxAvailable = source == 'branco' ? product.qtyReservaBranco : product.qtyReservaVidro;
          if (qty > maxAvailable) qty = maxAvailable > 0 ? maxAvailable : 1;

          return AlertDialog(
            title: const Text('Transferir para Freezer da Padaria'),
            content: SizedBox(
              width: 420,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${product.scaleCode} • ${product.name} (${product.brand})',
                      style: const TextStyle(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 16),
                  const Text('Origem (Área de Reserva):', style: TextStyle(fontSize: 13)),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: ChoiceChip(
                          label: Text('Freezer Branco (${product.qtyReservaBranco})'),
                          selected: source == 'branco',
                          onSelected: product.qtyReservaBranco > 0
                              ? (_) => setDialogState(() => source = 'branco')
                              : null,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: ChoiceChip(
                          label: Text('Freezer Vidro (${product.qtyReservaVidro})'),
                          selected: source == 'vidro',
                          onSelected: product.qtyReservaVidro > 0
                              ? (_) => setDialogState(() => source = 'vidro')
                              : null,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Quantidade de pacotes fechados:'),
                      Row(
                        children: [
                          IconButton(
                            onPressed: qty > 1 ? () => setDialogState(() => qty--) : null,
                            icon: const Icon(Icons.remove_circle_outline),
                          ),
                          Text('$qty', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                          IconButton(
                            onPressed: qty < maxAvailable ? () => setDialogState(() => qty++) : null,
                            icon: const Icon(Icons.add_circle_outline),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
            actions: [
              OutlinedButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancelar'),
              ),
              FilledButton(
                onPressed: maxAvailable > 0
                    ? () async {
                        await ref.read(inventoryServiceProvider).transferToPadaria(
                              product,
                              fromFreezer: source,
                              qty: qty,
                            );
                        if (ctx.mounted) Navigator.pop(ctx);
                      }
                    : null,
                child: const Text('Transferir'),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _showOpenPackagesDialog(
    Product product,
    List<OpenPackage> openList,
    List<CdReceipt> productReceipts,
  ) async {
    final fmt = DateFormat('dd/MM/yyyy');
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Pacotes Abertos — ${product.name}'),
        content: SizedBox(
          width: 540,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Pós Aberto: ${product.postOpenCode ?? "A definir"} • Validade: ${product.postOpenValidityDays} dias',
                style: const TextStyle(color: AppColors.textSecondary, fontSize: 13),
              ),
              const SizedBox(height: 12),
              if (openList.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  child: Text('Nenhum pacote aberto no Freezer da Padaria.'),
                )
              else
                ...openList.map((pkg) {
                  final daysLeft = pkg.expiresAt.difference(DateTime.now()).inDays;
                  final isExpired = pkg.expiresAt.isBefore(DateTime.now());
                  final isUrgent = !isExpired && daysLeft <= 3;

                  return Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      leading: Icon(
                        Icons.inventory_outlined,
                        color: isExpired
                            ? AppColors.danger
                            : isUrgent
                                ? AppColors.warning
                                : AppColors.success,
                      ),
                      title: Text('Aberto em ${fmt.format(pkg.openedAt)}'),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            isExpired
                                ? 'VENCIDO em ${fmt.format(pkg.expiresAt)}'
                                : 'Vence em ${fmt.format(pkg.expiresAt)} ($daysLeft d restantes)',
                            style: TextStyle(
                              color: isExpired
                                  ? AppColors.danger
                                  : isUrgent
                                      ? AppColors.warning
                                      : AppColors.textSecondary,
                              fontWeight: isExpired || isUrgent ? FontWeight.w600 : FontWeight.w400,
                            ),
                          ),
                          Text(
                            pkg.cdReceivedDate != null
                                ? 'Recebido do CD: ${_fmtIsoToBr(pkg.cdReceivedDate!)}'
                                : 'Recebido do CD: Não informado',
                            style: TextStyle(
                              fontSize: 12,
                              color: pkg.cdReceivedDate != null ? AppColors.info : AppColors.textSecondary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            tooltip: 'Informar/Alterar data de recebimento do CD',
                            onPressed: () async {
                              final initial = pkg.cdReceivedDate != null
                                  ? (DateTime.tryParse(pkg.cdReceivedDate!) ?? DateTime.now())
                                  : DateTime.now();
                              final picked = await showDatePicker(
                                context: ctx,
                                initialDate: initial,
                                firstDate: DateTime.now().subtract(const Duration(days: 90)),
                                lastDate: DateTime.now(),
                                locale: const Locale('pt', 'BR'),
                              );
                              if (picked != null) {
                                await ref.read(inventoryServiceProvider).updateOpenPackageCdDate(
                                      pkg.id,
                                      cdReceiptId: pkg.cdReceiptId,
                                      cdReceivedDateIso: DateFormat('yyyy-MM-dd').format(picked),
                                    );
                                if (ctx.mounted) Navigator.pop(ctx);
                              }
                            },
                            icon: const Icon(Icons.local_shipping_outlined, size: 18, color: AppColors.info),
                          ),
                          OutlinedButton(
                            onPressed: () async {
                              await ref.read(inventoryServiceProvider).finishOpenPackage(pkg.id);
                              if (ctx.mounted) Navigator.pop(ctx);
                            },
                            child: const Text('Finalizar'),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
            ],
          ),
        ),
        actions: [
          if (product.qtyPadariaFechados > 0)
            FilledButton.icon(
              onPressed: () async {
                Navigator.pop(ctx);
                await _showOpenNewPackageDialog(product, productReceipts);
              },
              icon: const Icon(Icons.open_in_new, size: 16),
              label: const Text('Abrir +1 Pacote'),
            ),
          OutlinedButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Fechar'),
          ),
        ],
      ),
    );
  }

  Future<void> _showConsumableOpenDialog(Consumable item) async {
    final amountCtrl = TextEditingController(text: '1 ${item.unitLabel}');
    final notesCtrl = TextEditingController();
    bool decrementSealed = true;

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text('Registrar Abertura — ${item.name}'),
          content: SizedBox(
            width: 440,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: amountCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Conteúdo / Volume aberto (ex: 5L, 900ml, 100 unid)',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: notesCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Observação (opcional)',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 8),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: decrementSealed,
                  onChanged: (v) => setDialogState(() => decrementSealed = v ?? true),
                  title: const Text('Descontar 1 unidade do estoque fechado', style: TextStyle(fontSize: 13.5)),
                ),
              ],
            ),
          ),
          actions: [
            OutlinedButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () async {
                if (amountCtrl.text.trim().isEmpty) return;
                await ref.read(inventoryServiceProvider).logConsumableOpen(
                      item,
                      contentAmount: amountCtrl.text,
                      notes: notesCtrl.text,
                      decrementSealed: decrementSealed,
                    );
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('Registrar'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showNewConsumableDialog() async {
    final nameCtrl = TextEditingController();
    final unitCtrl = TextEditingController(text: 'unid');
    final qtyCtrl = TextEditingController(text: '0');
    String category = 'Embalagens';
    int priority = 1;

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Novo Consumível / Químico'),
          content: SizedBox(
            width: 460,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(labelText: 'Nome *', border: OutlineInputBorder()),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: InputDecorator(
                        decoration: const InputDecoration(
                          labelText: 'Categoria',
                          border: OutlineInputBorder(),
                          contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            value: category,
                            isExpanded: true,
                            items: kConsumableCategories
                                .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                                .toList(),
                            onChanged: (v) {
                              if (v != null) {
                                setDialogState(() {
                                  category = v;
                                  priority = (v == 'Embalagens' || v == 'Preparo') ? 1 : 2;
                                });
                              }
                            },
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextField(
                        controller: unitCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Unidade (unid, galão...)',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: qtyCtrl,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'Estoque Inicial (Fechados)',
                    border: OutlineInputBorder(),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            OutlinedButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
            FilledButton(
              onPressed: () async {
                if (nameCtrl.text.trim().isEmpty) return;
                await ref.read(inventoryServiceProvider).createConsumable(
                      name: nameCtrl.text,
                      category: category,
                      priorityTier: priority,
                      sealedQty: double.tryParse(qtyCtrl.text.replaceAll(',', '.')) ?? 0.0,
                      unitLabel: unitCtrl.text,
                    );
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('Salvar'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Tabs principais do Inventário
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
            tabs: const [
              Tab(icon: Icon(Icons.kitchen_outlined), text: 'Produtos da Padaria (3 Freezers & CD)'),
              Tab(icon: Icon(Icons.inventory_outlined), text: 'Consumíveis, Embalagens & Químicos'),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Expanded(
          child: TabBarView(
            controller: _tabController,
            children: [
              _buildProductsTab(),
              _buildConsumablesTab(),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildProductsTab() {
    final productsAsync = ref.watch(productsStreamProvider);
    final openPackagesAsync = ref.watch(activeOpenPackagesStreamProvider);
    final cdReceiptsAsync = ref.watch(cdReceiptsStreamProvider);

    return productsAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Erro ao carregar produtos: $e')),
      data: (products) {
        final openPackages = openPackagesAsync.valueOrNull ?? [];
        final openByProduct = <String, List<OpenPackage>>{};
        for (final pkg in openPackages) {
          openByProduct.putIfAbsent(pkg.productId, () => []).add(pkg);
        }

        final receipts = cdReceiptsAsync.valueOrNull ?? [];
        final receiptsByProduct = <String, List<CdReceipt>>{};
        for (final r in receipts) {
          receiptsByProduct.putIfAbsent(r.productId, () => []).add(r);
        }

        final query = _searchCtrl.text.trim().toLowerCase();
        final filtered = products.where((p) {
          if (_stockFilter == 'inativos') {
            if (p.isActive) return false;
          } else {
            if (!p.isActive) return false;
          }

          final totalSealed = p.qtyPadariaFechados + p.qtyReservaBranco + p.qtyReservaVidro;
          if (_stockFilter == 'em_estoque' && totalSealed <= 0) return false;
          if (_stockFilter == 'sem_estoque' && totalSealed > 0) return false;
          if (_stockFilter == 'acabando' && (totalSealed == 0 || totalSealed > 2)) return false;

          if (_categoryFilter != 'Todas' && p.category != _categoryFilter) return false;

          if (query.isNotEmpty) {
            final hay = '${p.scaleCode} ${p.name} ${p.brand} ${p.postOpenCode ?? ''}'.toLowerCase();
            if (!hay.contains(query)) return false;
          }
          return true;
        }).toList();

        return Column(
          children: [
            // Barra de busca, filtros e botão Novo Produto
            Row(
              children: [
                Expanded(
                  flex: 3,
                  child: TextField(
                    controller: _searchCtrl,
                    onChanged: (_) => setState(() {}),
                    decoration: const InputDecoration(
                      hintText: 'Buscar por Código Balança, Nome ou Marca...',
                      prefixIcon: Icon(Icons.search),
                      filled: true,
                      fillColor: AppColors.surface,
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                SizedBox(
                  width: 220,
                  child: InputDecorator(
                    decoration: const InputDecoration(
                      filled: true,
                      fillColor: AppColors.surface,
                      border: OutlineInputBorder(),
                      isDense: true,
                      contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: _categoryFilter,
                        isExpanded: true,
                        items: ['Todas', ...kProductCategories]
                            .map((c) => DropdownMenuItem(value: c, child: Text(c, overflow: TextOverflow.ellipsis)))
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setState(() => _categoryFilter = v);
                        },
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                FilledButton.icon(
                  onPressed: () => _openProductEditor(),
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('Novo Produto'),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                _filterChip('Todos Ativos', 'todos'),
                const SizedBox(width: 8),
                _filterChip('Em estoque', 'em_estoque'),
                const SizedBox(width: 8),
                _filterChip('Acabando (1–2)', 'acabando'),
                const SizedBox(width: 8),
                _filterChip('Sem estoque', 'sem_estoque'),
                const SizedBox(width: 8),
                _filterChip('Inativos', 'inativos'),
                const Spacer(),
                Text(
                  '${filtered.length} itens exibidos',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Cabeçalho da Grade dos 3 Freezers
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0xFFECEFF4),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.border),
              ),
              child: const Row(
                children: [
                  Expanded(
                    flex: 4,
                    child: Text('CÓDIGO | PRODUTO | MARCA',
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                  ),
                  Expanded(
                    flex: 3,
                    child: Center(
                      child: Text('PADARIA (FECHADOS / ABERTOS)',
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                    ),
                  ),
                  Expanded(
                    flex: 2,
                    child: Center(
                      child: Text('RESERVA BRANCO',
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                    ),
                  ),
                  Expanded(
                    flex: 2,
                    child: Center(
                      child: Text('RESERVA VIDRO',
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                    ),
                  ),
                  SizedBox(
                    width: 136,
                    child: Center(
                      child: Text('AÇÕES (CD / TRANSF.)',
                          style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700)),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),

            // Lista de Produtos
            Expanded(
              child: filtered.isEmpty
                  ? const Center(child: Text('Nenhum produto encontrado com os filtros atuais.'))
                  : ListView.separated(
                      itemCount: filtered.length,
                      separatorBuilder: (context, index) => const SizedBox(height: 6),
                      itemBuilder: (context, index) {
                        final product = filtered[index];
                        final opens = openByProduct[product.id] ?? [];
                        final prodReceipts = receiptsByProduct[product.id] ?? [];
                        final hasExpiredOpen = opens.any((o) => o.expiresAt.isBefore(DateTime.now()));

                        return Card(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                            child: Row(
                              children: [
                                // Identidade Compacta + Pós Aberto
                                Expanded(
                                  flex: 4,
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                            decoration: BoxDecoration(
                                              color: AppColors.background,
                                              borderRadius: BorderRadius.circular(4),
                                              border: Border.all(color: AppColors.border),
                                            ),
                                            child: Text(
                                              product.scaleCode,
                                              style: const TextStyle(
                                                fontFamily: 'Consolas',
                                                fontWeight: FontWeight.w700,
                                                fontSize: 12,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Expanded(
                                            child: Text(
                                              product.name,
                                              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 4),
                                      Wrap(
                                        spacing: 8,
                                        runSpacing: 4,
                                        children: [
                                          Text(
                                            '${product.brand} • ${product.category}',
                                            style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                                          ),
                                          if (product.postOpenCode != null)
                                            Text(
                                              'Pós Aberto: ${product.postOpenCode} (${product.postOpenValidityDays}d)',
                                              style: const TextStyle(
                                                fontSize: 11.5,
                                                color: AppColors.info,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),

                                // Freezer Padaria (Fechados + Abertos)
                                Expanded(
                                  flex: 3,
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      _qtyStepper(
                                        value: product.qtyPadariaFechados,
                                        onMinus: () => ref
                                            .read(inventoryServiceProvider)
                                            .adjustFreezerQty(product, deltaPadaria: -1),
                                        onPlus: () => ref
                                            .read(inventoryServiceProvider)
                                            .adjustFreezerQty(product, deltaPadaria: 1),
                                      ),
                                      const SizedBox(width: 8),
                                      InkWell(
                                        onTap: () => _showOpenPackagesDialog(product, opens, prodReceipts),
                                        borderRadius: BorderRadius.circular(6),
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                                          decoration: BoxDecoration(
                                            color: hasExpiredOpen
                                                ? AppColors.dangerSoft
                                                : opens.isNotEmpty
                                                    ? AppColors.infoSoft
                                                    : AppColors.background,
                                            borderRadius: BorderRadius.circular(6),
                                            border: Border.all(
                                              color: hasExpiredOpen
                                                  ? AppColors.danger
                                                  : opens.isNotEmpty
                                                      ? AppColors.info
                                                      : AppColors.border,
                                            ),
                                          ),
                                          child: Text(
                                            '${opens.length} ab.',
                                            style: TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w700,
                                              color: hasExpiredOpen
                                                  ? AppColors.danger
                                                  : opens.isNotEmpty
                                                      ? AppColors.info
                                                      : AppColors.textSecondary,
                                            ),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 4),
                                      IconButton(
                                        tooltip: 'Abrir 1 pacote (Pós Aberto + CD)',
                                        onPressed: product.qtyPadariaFechados > 0
                                            ? () => _showOpenNewPackageDialog(product, prodReceipts)
                                            : null,
                                        icon: const Icon(Icons.open_in_new, size: 18),
                                      ),
                                    ],
                                  ),
                                ),

                                // Reserva Freezer Branco
                                Expanded(
                                  flex: 2,
                                  child: Center(
                                    child: _qtyStepper(
                                      value: product.qtyReservaBranco,
                                      onMinus: () => ref
                                          .read(inventoryServiceProvider)
                                          .adjustFreezerQty(product, deltaBranco: -1),
                                      onPlus: () => ref
                                          .read(inventoryServiceProvider)
                                          .adjustFreezerQty(product, deltaBranco: 1),
                                    ),
                                  ),
                                ),

                                // Reserva Freezer Vidro
                                Expanded(
                                  flex: 2,
                                  child: Center(
                                    child: _qtyStepper(
                                      value: product.qtyReservaVidro,
                                      onMinus: () => ref
                                          .read(inventoryServiceProvider)
                                          .adjustFreezerQty(product, deltaVidro: -1),
                                      onPlus: () => ref
                                          .read(inventoryServiceProvider)
                                          .adjustFreezerQty(product, deltaVidro: 1),
                                    ),
                                  ),
                                ),

                                // Ações (Receber CD / Transferir / Editar)
                                SizedBox(
                                  width: 136,
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.end,
                                    children: [
                                      IconButton(
                                        tooltip: 'Registrar recebimento do CD',
                                        visualDensity: VisualDensity.compact,
                                        onPressed: () => _showCdReceiptDialog(product),
                                        icon: const Icon(Icons.local_shipping_outlined,
                                            size: 19, color: AppColors.success),
                                      ),
                                      IconButton(
                                        tooltip: 'Transferir da Reserva → Padaria',
                                        visualDensity: VisualDensity.compact,
                                        onPressed: () => _showTransferDialog(product),
                                        icon: const Icon(Icons.swap_horiz, size: 19, color: AppColors.info),
                                      ),
                                      IconButton(
                                        tooltip: 'Editar regras do produto',
                                        visualDensity: VisualDensity.compact,
                                        onPressed: () => _openProductEditor(product),
                                        icon: const Icon(Icons.edit_outlined, size: 19),
                                      ),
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
          ],
        );
      },
    );
  }

  Widget _buildConsumablesTab() {
    final consumablesAsync = ref.watch(consumablesStreamProvider);

    return consumablesAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Erro ao carregar consumíveis: $e')),
      data: (items) {
        final filtered = _consumableCategory == 'Todos'
            ? items
            : items.where((c) => c.category == _consumableCategory).toList();

        return Column(
          children: [
            Row(
              children: [
                for (final cat in ['Todos', ...kConsumableCategories]) ...[
                  ChoiceChip(
                    label: Text(cat),
                    selected: _consumableCategory == cat,
                    onSelected: (_) => setState(() => _consumableCategory = cat),
                  ),
                  const SizedBox(width: 8),
                ],
                const Spacer(),
                FilledButton.icon(
                  onPressed: _showNewConsumableDialog,
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('Novo Consumível'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Expanded(
              child: ListView.separated(
                itemCount: filtered.length,
                separatorBuilder: (context, index) => const SizedBox(height: 6),
                itemBuilder: (context, index) {
                  final c = filtered[index];
                  final isCelofane = c.name.toLowerCase().contains('celofane');
                  final step = isCelofane ? 0.5 : 1.0;

                  return Card(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: c.priorityTier == 1 ? AppColors.diaRedSoft : AppColors.infoSoft,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              'P${c.priorityTier}',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: c.priorityTier == 1 ? AppColors.diaRed : AppColors.info,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(c.name, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                                const SizedBox(height: 2),
                                Text(
                                  c.postOpenCode != null
                                      ? '${c.category} • Pós Aberto: ${c.postOpenCode} (${c.postOpenValidityDays}d)'
                                      : c.category,
                                  style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                                ),
                              ],
                            ),
                          ),
                          Row(
                            children: [
                              IconButton(
                                onPressed: c.sealedQty > 0
                                    ? () => ref.read(inventoryServiceProvider).adjustConsumableQty(c, -step)
                                    : null,
                                icon: const Icon(Icons.remove_circle_outline, size: 20),
                              ),
                              SizedBox(
                                width: 88,
                                child: Text(
                                  '${_fmtQty(c.sealedQty)} ${c.unitLabel}',
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                                ),
                              ),
                              IconButton(
                                onPressed: () => ref.read(inventoryServiceProvider).adjustConsumableQty(c, step),
                                icon: const Icon(Icons.add_circle_outline, size: 20),
                              ),
                            ],
                          ),
                          const SizedBox(width: 12),
                          OutlinedButton.icon(
                            onPressed: () => _showConsumableOpenDialog(c),
                            icon: const Icon(Icons.history_toggle_off, size: 17),
                            label: const Text('Registrar Abertura'),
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

  Widget _filterChip(String label, String value) {
    return ChoiceChip(
      label: Text(label),
      selected: _stockFilter == value,
      onSelected: (_) => setState(() => _stockFilter = value),
    );
  }

  Widget _qtyStepper({
    required int value,
    required VoidCallback onMinus,
    required VoidCallback onPlus,
  }) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          visualDensity: VisualDensity.compact,
          onPressed: value > 0 ? onMinus : null,
          icon: const Icon(Icons.remove_circle_outline, size: 19),
        ),
        SizedBox(
          width: 28,
          child: Text(
            '$value',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 14,
              color: value == 0 ? AppColors.textSecondary : AppColors.textPrimary,
            ),
          ),
        ),
        IconButton(
          visualDensity: VisualDensity.compact,
          onPressed: onPlus,
          icon: const Icon(Icons.add_circle_outline, size: 19),
        ),
      ],
    );
  }
}