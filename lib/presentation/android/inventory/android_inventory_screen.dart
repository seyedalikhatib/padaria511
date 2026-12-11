import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/database/app_database.dart';
import '../../../domain/services/alerts_service.dart';
import '../../../domain/services/app_settings_service.dart';
import '../../../domain/services/export_archive_service.dart';
import '../../../domain/services/inventory_audit_service.dart';
import '../../../domain/services/inventory_service.dart';
import '../../../domain/services/production_service.dart';
import '../../shared/confirm_delete_dialog.dart';
import '../../shared/ui_kit.dart';
import '../scanner/android_smart_scanner_screen.dart';

class AndroidInventoryScreen extends ConsumerStatefulWidget {
  final int initialTab; // 0 = Produtos, 1 = Consumíveis, 2 = Conferência
  final int switchTick;

  const AndroidInventoryScreen({
    super.key,
    this.initialTab = 0,
    this.switchTick = 0,
  });

  @override
  ConsumerState<AndroidInventoryScreen> createState() => _AndroidInventoryScreenState();
}

class _AndroidInventoryScreenState extends ConsumerState<AndroidInventoryScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  final _searchCtrl = TextEditingController();
  String _categoryFilter = 'Todas';
  String _consumableCat = 'Todos';
  String _sortBy = 'closed'; // 'closed', 'open', 'name'
  bool _sortAsc = false;
  bool _exportingPdf = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: 3,
      vsync: this,
      initialIndex: widget.initialTab.clamp(0, 2),
    );
    _tabController.addListener(() {
      if (!_tabController.indexIsChanging && mounted) {
        setState(() {});
      }
    });
  }

  @override
  void didUpdateWidget(covariant AndroidInventoryScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.switchTick != oldWidget.switchTick) {
      _tabController.animateTo(widget.initialTab.clamp(0, 2));
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  String _fmtQty(double v) =>
      v == v.roundToDouble() ? v.toInt().toString() : v.toStringAsFixed(1).replaceAll('.', ',');

  String _freezerName(String key) => switch (key) {
        'padaria' => 'Padaria',
        'branco' => 'Reserva Branco',
        'vidro' => 'Reserva Vidro',
        _ => key,
      };

  void _toggleSort(String column) {
    HapticFeedback.selectionClick();
    setState(() {
      if (_sortBy == column) {
        _sortAsc = !_sortAsc;
      } else {
        _sortBy = column;
        _sortAsc = column == 'name';
      }
    });
  }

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

  /// Ação direta "Abrir Pacote" no card do produto:
  /// - Se Freezer Padaria > 0: abre 1 pacote imediatamente (com regra DIA +(days-1) e teto na DV do lote fechado).
  /// - Se Padaria == 0 mas Reserva (Branco ou Vidro) > 0: oferece "Transferir 1 da Reserva e Abrir?" em 1 toque.
  Future<void> _handleQuickOpenPackage(Product product, List<CdReceipt> productReceipts) async {
    final fefo = sortActiveReceiptsFefo(productReceipts);
    final nearestLot = fefo.isNotEmpty ? fefo.first : null;
    final brFmt = DateFormat('dd/MM');

    if (product.qtyPadariaFechados > 0) {
      HapticFeedback.mediumImpact();
      final ok = await ref.read(inventoryServiceProvider).openPackage(
            product,
            cdReceiptId: nearestLot?.id,
            cdReceivedDateIso: nearestLot?.receivedDate,
            sealedExpiryDateIso: nearestLot?.expiryDate,
          );
      if (ok && mounted) {
        final exp = ref.read(inventoryServiceProvider).computePostOpenExpiry(
              openedAt: DateTime.now(),
              postOpenValidityDays: product.postOpenValidityDays,
              sealedExpiryDateIso: nearestLot?.expiryDate,
            );
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Pacote aberto: ${product.name} • Vence ${brFmt.format(exp)}.'),
            backgroundColor: AppColors.success,
          ),
        );
      }
      return;
    }

    final hasBranco = product.qtyReservaBranco > 0;
    final hasVidro = product.qtyReservaVidro > 0;
    if (!hasBranco && !hasVidro) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Sem pacotes fechados nos 3 freezers para abrir.'),
            backgroundColor: AppColors.warning,
          ),
        );
      }
      return;
    }

    final choice = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Freezer da Padaria zerado'),
        content: Text(
          '${product.name} está com 0 no Freezer da Padaria.\n'
          'Transferir 1 pacote da Reserva e abrir agora?\n\n'
          'Reserva Branco: ${product.qtyReservaBranco} pct • Reserva Vidro: ${product.qtyReservaVidro} pct',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
          if (hasBranco)
            FilledButton(
              onPressed: () => Navigator.pop(ctx, 'branco'),
              child: const Text('1 Branco e Abrir'),
            ),
          if (hasVidro)
            FilledButton(
              onPressed: () => Navigator.pop(ctx, 'vidro'),
              child: const Text('1 Vidro e Abrir'),
            ),
        ],
      ),
    );

    if (choice == null || !mounted) return;
    HapticFeedback.mediumImpact();
    final ok = await ref.read(inventoryServiceProvider).transferFromReservaAndOpen(
          product,
          fromFreezer: choice,
        );
    if (ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('1 pacote transferido (${_freezerName(choice)}) e aberto para ${product.name}.'),
          backgroundColor: AppColors.success,
        ),
      );
    }
  }

  /// Sheet rápido ao tocar na pílula de pacotes abertos no card -> Finalizar em 1 toque
  Future<void> _showOpenPackagesSheet(Product product, List<OpenPackage> opens) async {
    final fmt = DateFormat('dd/MM/yyyy');
    await showModalBottomSheet(
      context: context,
      useSafeArea: true,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Pacotes Abertos — ${product.name}',
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
            ),
            Text(
              'Cód. Pós-Aberto: ${product.postOpenCode ?? "A definir"} (${product.postOpenValidityDays}d inclusivo)',
              style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
            ),
            const Divider(height: 18),
            if (opens.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Text('Nenhum pacote aberto no momento.'),
              )
            else
              ...opens.map((pkg) {
                final expired = pkg.expiresAt.isBefore(DateTime.now());
                return ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: Text('Aberto em ${fmt.format(pkg.openedAt)}'),
                  subtitle: Text(
                    '${expired ? "VENCIDO" : "Vence"} ${fmt.format(pkg.expiresAt)}'
                    '${pkg.cdReceivedDate != null ? " • CD ${fmt.format(parseIsoDate(pkg.cdReceivedDate!))}" : ""}',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: expired ? FontWeight.w700 : FontWeight.w400,
                      color: expired ? AppColors.danger : AppColors.textSecondary,
                    ),
                  ),
                  trailing: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: expired ? AppColors.danger : AppColors.success,
                      visualDensity: VisualDensity.compact,
                    ),
                    onPressed: () async {
                      HapticFeedback.lightImpact();
                      await ref.read(inventoryServiceProvider).finishOpenPackage(pkg.id);
                      if (ctx.mounted) Navigator.pop(ctx);
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Pacote aberto de ${product.name} finalizado.'),
                            backgroundColor: AppColors.success,
                          ),
                        );
                      }
                    },
                    child: const Text('Finalizar'),
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }

  /// Criar ou Editar Produto Assado no Android (sincroniza 2-vias com Windows & itens_produtos.txt)
  Future<void> _showProductEditorSheet({Product? existing, String? prefillBarcode}) async {
    final scaleCtrl = TextEditingController(text: existing?.scaleCode ?? '');
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final brandCtrl = TextEditingController(text: existing?.brand ?? '');
    final subCatCtrl = TextEditingController(text: existing?.subCategory ?? '');
    final postOpenCtrl = TextEditingController(text: existing?.postOpenCode ?? '');
    final barcodeCtrl = TextEditingController(text: existing?.barcode ?? prefillBarcode ?? '');
    final unitsCtrl = TextEditingController(text: '${existing?.unitsPerPack ?? 1}');
    final shelfDaysCtrl = TextEditingController(text: '${(existing?.shelfLifeHours ?? 24) ~/ 24}');

    String category = existing != null && kProductCategories.contains(existing.category)
        ? existing.category
        : kProductCategories.first;
    String packagingType = existing != null && kPackagingLabels.containsKey(existing.packagingType)
        ? existing.packagingType
        : 'salgados';
    double packFraction = existing?.packagingFraction ?? 1.0;
    bool isActive = existing?.isActive ?? true;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) {
          final canSave = scaleCtrl.text.trim().isNotEmpty &&
              nameCtrl.text.trim().isNotEmpty &&
              brandCtrl.text.trim().isNotEmpty;

          return Padding(
            padding: EdgeInsets.fromLTRB(16, 16, 16, MediaQuery.of(ctx).viewInsets.bottom + 16),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    existing == null ? 'Novo Produto da Padaria' : 'Editar Produto',
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: scaleCtrl,
                          keyboardType: TextInputType.number,
                          onChanged: (_) => setS(() {}),
                          decoration: const InputDecoration(
                            labelText: 'Cód. Balança *',
                            border: OutlineInputBorder(),
                            isDense: true,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: brandCtrl,
                          textCapitalization: TextCapitalization.characters,
                          onChanged: (_) => setS(() {}),
                          decoration: const InputDecoration(
                            labelText: 'Marca *',
                            border: OutlineInputBorder(),
                            isDense: true,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: nameCtrl,
                    onChanged: (_) => setS(() {}),
                    decoration: const InputDecoration(
                      labelText: 'Nome do Produto *',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                  const SizedBox(height: 10),
                  InputDecorator(
                    decoration: const InputDecoration(
                      labelText: 'Categoria',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: category,
                        isExpanded: true,
                        items: kProductCategories
                            .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setS(() => category = v);
                        },
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: subCatCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Subcategoria',
                            border: OutlineInputBorder(),
                            isDense: true,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: postOpenCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Cód. Pós-Aberto',
                            border: OutlineInputBorder(),
                            isDense: true,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: unitsCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Unid./Pacote',
                            border: OutlineInputBorder(),
                            isDense: true,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: shelfDaysCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Validade (dias)',
                            border: OutlineInputBorder(),
                            isDense: true,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  InputDecorator(
                    decoration: const InputDecoration(
                      labelText: 'Embalagem (baixa automática)',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: packagingType,
                        isExpanded: true,
                        items: kPackagingLabels.entries
                            .map((e) => DropdownMenuItem(value: e.key, child: Text(e.value)))
                            .toList(),
                        onChanged: (v) {
                          if (v != null) {
                            setS(() {
                              packagingType = v;
                              packFraction = (v == 'celofane' && category == 'Baguetes') ? 0.5 : 1.0;
                            });
                          }
                        },
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: barcodeCtrl,
                    decoration: InputDecoration(
                      labelText: 'Código de Barras (EAN-13)',
                      border: const OutlineInputBorder(),
                      isDense: true,
                      suffixIcon: IconButton(
                        tooltip: 'Escanear código de barras',
                        icon: const Icon(Icons.qr_code_scanner, color: AppColors.diaRed),
                        onPressed: () async {
                          final code = await Navigator.of(ctx).push<String>(
                            MaterialPageRoute(
                              builder: (_) => const AndroidSmartScannerScreen(pickerOnly: true),
                            ),
                          );
                          if (code != null && code.isNotEmpty) {
                            barcodeCtrl.text = code;
                            setS(() {});
                          }
                        },
                      ),
                    ),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Produto Ativo no Catálogo', style: TextStyle(fontSize: 13)),
                    value: isActive,
                    onChanged: (v) => setS(() => isActive = v),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    height: 46,
                    child: FilledButton.icon(
                      onPressed: canSave
                          ? () async {
                              final days = (int.tryParse(shelfDaysCtrl.text) ?? 1).clamp(1, 30);
                              await ref.read(inventoryAuditServiceProvider).saveProductUnified(
                                    existingId: existing?.id,
                                    scaleCode: scaleCtrl.text,
                                    name: nameCtrl.text,
                                    brand: brandCtrl.text,
                                    category: category,
                                    subCategory: subCatCtrl.text,
                                    postOpenCode: postOpenCtrl.text,
                                    postOpenValidityDays: existing?.postOpenValidityDays ?? 15,
                                    shelfLifeHours: days * 24,
                                    unitsPerPack: (int.tryParse(unitsCtrl.text) ?? 1).clamp(1, 50),
                                    packagingType: packagingType,
                                    packagingFraction: packFraction,
                                    barcode: barcodeCtrl.text,
                                    isActive: isActive,
                                  );
                              if (ctx.mounted) Navigator.pop(ctx);
                              if (mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(existing == null
                                        ? 'Produto criado! Sincronize no Drive para enviar ao Windows.'
                                        : 'Produto atualizado.'),
                                    backgroundColor: AppColors.success,
                                  ),
                                );
                              }
                            }
                          : null,
                      icon: const Icon(Icons.save_outlined),
                      label: const Text('Salvar Produto'),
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

  /// Criar ou Editar Consumível no Android (com scanner de código de barras EAN-13)
  Future<void> _showConsumableEditorSheet({Consumable? existing, String? prefillBarcode}) async {
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final qtyCtrl = TextEditingController(
      text: existing != null ? _fmtQty(existing.sealedQty).replaceAll(',', '.') : '0',
    );
    final unitCtrl = TextEditingController(text: existing?.unitLabel ?? 'frasco');
    final barcodeCtrl = TextEditingController(text: existing?.barcode ?? prefillBarcode ?? '');
    final postOpenCodeCtrl = TextEditingController(text: existing?.postOpenCode ?? '');
    final postOpenDaysCtrl =
        TextEditingController(text: existing?.postOpenValidityDays?.toString() ?? '');

    String category = existing != null && kConsumableCategories.contains(existing.category)
        ? existing.category
        : kConsumableCategories.last; // Sanitização / Embalagens
    int priorityTier = existing?.priorityTier ?? 2;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => Padding(
          padding: EdgeInsets.fromLTRB(16, 16, 16, MediaQuery.of(ctx).viewInsets.bottom + 16),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  existing == null ? 'Novo Consumível' : 'Editar Consumível',
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: nameCtrl,
                  onChanged: (_) => setS(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Nome * (ex: Lava Louças Neutro — DIA 1L)',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 10),
                InputDecorator(
                  decoration: const InputDecoration(
                    labelText: 'Categoria',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: category,
                      isExpanded: true,
                      items: kConsumableCategories
                          .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setS(() => category = v);
                      },
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: qtyCtrl,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: const InputDecoration(
                          labelText: 'Qtd. Fechados',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: unitCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Unidade (frasco, pct...)',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: barcodeCtrl,
                  decoration: InputDecoration(
                    labelText: 'Código de Barras (EAN-13)',
                    border: const OutlineInputBorder(),
                    isDense: true,
                    suffixIcon: IconButton(
                      tooltip: 'Ler com câmera',
                      icon: const Icon(Icons.qr_code_scanner, color: AppColors.diaRed),
                      onPressed: () async {
                        final code = await Navigator.of(ctx).push<String>(
                          MaterialPageRoute(
                            builder: (_) => const AndroidSmartScannerScreen(pickerOnly: true),
                          ),
                        );
                        if (code != null && code.isNotEmpty) {
                          barcodeCtrl.text = code;
                          setS(() {});
                        }
                      },
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: postOpenCodeCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Cód. Pós-Aberto (opc.)',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: postOpenDaysCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Val. Aberto (dias)',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  children: [
                    ChoiceChip(
                      label: const Text('Prioridade 1 (Essencial)'),
                      selected: priorityTier == 1,
                      onSelected: (_) => setS(() => priorityTier = 1),
                    ),
                    ChoiceChip(
                      label: const Text('Prioridade 2 (Normal)'),
                      selected: priorityTier == 2,
                      onSelected: (_) => setS(() => priorityTier = 2),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  height: 46,
                  child: FilledButton.icon(
                    onPressed: nameCtrl.text.trim().isNotEmpty
                        ? () async {
                            final qty = double.tryParse(qtyCtrl.text.replaceAll(',', '.')) ?? 0.0;
                            final valDays = int.tryParse(postOpenDaysCtrl.text.trim());
                            final svc = ref.read(inventoryServiceProvider);
                            if (existing == null) {
                              await svc.createConsumable(
                                name: nameCtrl.text,
                                category: category,
                                priorityTier: priorityTier,
                                sealedQty: qty,
                                unitLabel: unitCtrl.text,
                                postOpenCode: postOpenCodeCtrl.text,
                                postOpenValidityDays: valDays,
                                barcode: barcodeCtrl.text,
                              );
                            } else {
                              await svc.updateConsumable(
                                id: existing.id,
                                name: nameCtrl.text,
                                category: category,
                                priorityTier: priorityTier,
                                sealedQty: qty,
                                unitLabel: unitCtrl.text,
                                postOpenCode: postOpenCodeCtrl.text,
                                postOpenValidityDays: valDays,
                                barcode: barcodeCtrl.text,
                              );
                            }
                            if (ctx.mounted) Navigator.pop(ctx);
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(existing == null
                                      ? 'Consumível criado e sincronizável com Windows.'
                                      : 'Consumível atualizado.'),
                                  backgroundColor: AppColors.success,
                                ),
                              );
                            }
                          }
                        : null,
                    icon: const Icon(Icons.save_outlined),
                    label: const Text('Salvar Consumível'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Registra abertura de consumível (1 toque + volume/data para cálculo de burn-rate)
  Future<void> _showLogConsumableOpenSheet(Consumable item) async {
    final amountCtrl = TextEditingController(text: '1 ${item.unitLabel}');
    final notesCtrl = TextEditingController();
    DateTime openedDate = DateTime.now();
    bool decrementSealed = item.sealedQty >= 1.0;
    final fmt = DateFormat('dd/MM/yyyy');

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => Padding(
          padding: EdgeInsets.fromLTRB(16, 16, 16, MediaQuery.of(ctx).viewInsets.bottom + 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Abrir Consumível — ${item.name}',
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15.5)),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: Text('Data de abertura: ${fmt.format(openedDate)}',
                        style: const TextStyle(fontWeight: FontWeight.w600)),
                  ),
                  OutlinedButton(
                    onPressed: () async {
                      final picked = await showDatePicker(
                        context: ctx,
                        initialDate: openedDate,
                        firstDate: DateTime.now().subtract(const Duration(days: 30)),
                        lastDate: DateTime.now(),
                        locale: const Locale('pt', 'BR'),
                      );
                      if (picked != null) setS(() => openedDate = picked);
                    },
                    child: const Text('Data'),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              TextField(
                controller: amountCtrl,
                decoration: const InputDecoration(
                  labelText: 'Conteúdo / Volume (ex: 1 L, 5 L, 100 unid)',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: notesCtrl,
                decoration: const InputDecoration(
                  labelText: 'Observação (opcional)',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
              ),
              if (item.sealedQty >= 1.0)
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  title: const Text('Descontar -1 do estoque fechado', style: TextStyle(fontSize: 13)),
                  value: decrementSealed,
                  onChanged: (v) => setS(() => decrementSealed = v),
                ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                height: 46,
                child: FilledButton.icon(
                  onPressed: () async {
                    await ref.read(inventoryServiceProvider).logConsumableOpen(
                          item,
                          contentAmount: amountCtrl.text,
                          notes: notesCtrl.text,
                          decrementSealed: decrementSealed,
                          openedAt: openedDate,
                        );
                    if (ctx.mounted) Navigator.pop(ctx);
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Abertura registrada para ${item.name} (${fmt.format(openedDate)}).'),
                          backgroundColor: AppColors.success,
                        ),
                      );
                    }
                  },
                  icon: const Icon(Icons.lock_open_outlined),
                  label: const Text('Registrar Abertura'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Adicionar ou Editar Lote Fechado (DV do fabricante) na Reserva — ideal para auditoria de sábado
  Future<void> _showSealedLotEditorSheet({
    required Product product,
    CdReceipt? existingLot,
    bool defaultAddToFreezer = false,
  }) async {
    String freezer = existingLot?.destinationFreezer ?? 'branco';
    int qty = existingLot?.remainingSealedQty ??
        (defaultAddToFreezer
            ? 1
            : (product.qtyReservaBranco > 0
                ? product.qtyReservaBranco
                : (product.qtyReservaVidro > 0 ? product.qtyReservaVidro : 1)));
    DateTime receivedDate = existingLot != null ? parseIsoDate(existingLot.receivedDate) : DateTime.now();
    DateTime? expiryDate = (existingLot?.expiryDate != null && existingLot!.expiryDate!.isNotEmpty)
        ? parseIsoDate(existingLot.expiryDate!)
        : DateTime.now().add(const Duration(days: 90));
    bool addToFreezerCount = existingLot == null ? defaultAddToFreezer : false;
    final noteCtrl = TextEditingController(text: existingLot?.batchNote ?? '');
    final fmt = DateFormat('dd/MM/yyyy');

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => Padding(
          padding: EdgeInsets.fromLTRB(16, 16, 16, MediaQuery.of(ctx).viewInsets.bottom + 16),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  existingLot == null
                      ? (defaultAddToFreezer
                          ? 'Receber do CD — ${product.name}'
                          : 'Registrar Validade (DV) — ${product.name}')
                      : 'Editar Lote DV — ${product.name}',
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15.5),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        expiryDate != null
                            ? 'Validade (DV): ${fmt.format(expiryDate!)}'
                            : 'Validade (DV): Não informada',
                        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14, color: AppColors.diaRed),
                      ),
                    ),
                    OutlinedButton.icon(
                      onPressed: () async {
                        final picked = await showDatePicker(
                          context: ctx,
                          initialDate: expiryDate ?? DateTime.now().add(const Duration(days: 90)),
                          firstDate: DateTime.now().subtract(const Duration(days: 30)),
                          lastDate: DateTime.now().add(const Duration(days: 1095)),
                          locale: const Locale('pt', 'BR'),
                        );
                        if (picked != null) setS(() => expiryDate = picked);
                      },
                      icon: const Icon(Icons.event, size: 16),
                      label: const Text('Escolher DV'),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(child: Text('Data recebimento CD: ${fmt.format(receivedDate)}')),
                    TextButton(
                      onPressed: () async {
                        final picked = await showDatePicker(
                          context: ctx,
                          initialDate: receivedDate,
                          firstDate: DateTime.now().subtract(const Duration(days: 180)),
                          lastDate: DateTime.now(),
                          locale: const Locale('pt', 'BR'),
                        );
                        if (picked != null) setS(() => receivedDate = picked);
                      },
                      child: const Text('Alterar'),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  children: [
                    ChoiceChip(
                      label: const Text('Padaria'),
                      selected: freezer == 'padaria',
                      onSelected: (_) => setS(() => freezer = 'padaria'),
                    ),
                    ChoiceChip(
                      label: const Text('Reserva Branco'),
                      selected: freezer == 'branco',
                      onSelected: (_) => setS(() => freezer = 'branco'),
                    ),
                    ChoiceChip(
                      label: const Text('Reserva Vidro'),
                      selected: freezer == 'vidro',
                      onSelected: (_) => setS(() => freezer = 'vidro'),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(top: 10),
                      child: Text('Pacotes neste lote:', style: TextStyle(fontWeight: FontWeight.w600)),
                    ),
                    AppThumbStepper(
                      value: qty,
                      min: existingLot == null ? 1 : 0,
                      label: product.name,
                      showQuickChips: true,
                      onChanged: (next) => setS(() => qty = next),
                    ),
                  ],
                ),
                if (existingLot == null) ...[
                  const SizedBox(height: 6),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    title: const Text('Somar no estoque do freezer', style: TextStyle(fontSize: 13)),
                    subtitle: const Text(
                      'Desligue ao cadastrar DV de pacotes que já estão contados na Reserva.',
                      style: TextStyle(fontSize: 11),
                    ),
                    value: addToFreezerCount,
                    onChanged: (v) => setS(() => addToFreezerCount = v),
                  ),
                ],
                const SizedBox(height: 8),
                TextField(
                  controller: noteCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Observação / Lote (opcional)',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  height: 46,
                  child: FilledButton.icon(
                    onPressed: () async {
                      await ref.read(inventoryServiceProvider).saveSealedLot(
                            existingId: existingLot?.id,
                            product: product,
                            destinationFreezer: freezer,
                            remainingSealedQty: qty,
                            receivedDateIso: formatIsoDate(receivedDate),
                            expiryDateIso: expiryDate != null ? formatIsoDate(expiryDate!) : null,
                            batchNote: noteCtrl.text,
                            addToFreezerCount: addToFreezerCount,
                          );
                      if (addToFreezerCount) {
                        await ref.read(inventoryAuditServiceProvider).syncOutOfStockFlagAfterRestock(product.id);
                      }
                      if (ctx.mounted) Navigator.pop(ctx);
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'Lote salvo para ${product.name}${expiryDate != null ? " (DV ${fmt.format(expiryDate!)})" : ""}.',
                            ),
                            backgroundColor: AppColors.success,
                          ),
                        );
                      }
                    },
                    icon: const Icon(Icons.save_outlined),
                    label: Text(existingLot == null ? 'Salvar Lote DV' : 'Atualizar Lote DV'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _promptDirectFreezerQty({
    required Product product,
    required String freezerLabel,
    required int currentQty,
    required Future<void> Function(int delta) onApplyDelta,
  }) async {
    final ctrl = TextEditingController(text: '$currentQty');
    final typed = await showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('$freezerLabel — ${product.name}', style: const TextStyle(fontSize: 15.5)),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          decoration: const InputDecoration(
            labelText: 'Pacotes fechados',
            border: OutlineInputBorder(),
          ),
          onSubmitted: (v) => Navigator.pop(ctx, int.tryParse(v)),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, int.tryParse(ctrl.text)),
            child: const Text('Salvar'),
          ),
        ],
      ),
    );
    if (typed != null) {
      final delta = typed.clamp(0, 9999) - currentQty;
      if (delta != 0) {
        HapticFeedback.lightImpact();
        await onApplyDelta(delta);
        await ref.read(inventoryAuditServiceProvider).syncOutOfStockFlagAfterRestock(product.id);
      }
    }
  }

  Future<void> _showProductActionsSheet(
    Product product,
    List<OpenPackage> opens,
    List<CdReceipt> receipts,
  ) async {
    final activeLots = sortActiveReceiptsFefo(receipts);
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
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${product.scaleCode} | ${product.name}',
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Editar dados do produto',
                    onPressed: () {
                      Navigator.pop(ctx);
                      _showProductEditorSheet(existing: product);
                    },
                    icon: const Icon(Icons.edit_outlined, color: AppColors.info),
                  ),
                ],
              ),
              Text(
                '${product.brand} • Pós Aberto: ${product.postOpenCode ?? "A definir"} (${product.postOpenValidityDays}d)',
                style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  FilledButton.icon(
                    onPressed: () {
                      Navigator.pop(ctx);
                      _handleQuickOpenPackage(product, receipts);
                    },
                    icon: const Icon(Icons.open_in_new, size: 17),
                    label: const Text('Abrir 1 Pacote'),
                  ),
                  OutlinedButton.icon(
                    onPressed: () {
                      Navigator.pop(ctx);
                      _showSealedLotEditorSheet(product: product, defaultAddToFreezer: true);
                    },
                    icon: const Icon(Icons.local_shipping_outlined, size: 17, color: AppColors.success),
                    label: const Text('Receber CD (+DV)'),
                  ),
                  OutlinedButton.icon(
                    onPressed: () {
                      Navigator.pop(ctx);
                      _showSealedLotEditorSheet(product: product, defaultAddToFreezer: false);
                    },
                    icon: const Icon(Icons.event_note_outlined, size: 17, color: AppColors.info),
                    label: const Text('Anotar DV Reserva'),
                  ),
                  OutlinedButton.icon(
                    onPressed: () async {
                      final nextState = !product.isOutOfStock;
                      await ref
                          .read(inventoryAuditServiceProvider)
                          .markProductOutOfStock(product, outOfStock: nextState);
                      if (ctx.mounted) Navigator.pop(ctx);
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(nextState
                                ? '${product.name} marcado como Esgotado (oculto na Fornada).'
                                : '${product.name} reativado na Fornada.'),
                            backgroundColor: nextState ? AppColors.warning : AppColors.success,
                          ),
                        );
                      }
                    },
                    icon: Icon(
                      product.isOutOfStock ? Icons.check_box : Icons.check_box_outline_blank,
                      size: 17,
                      color: product.isOutOfStock ? AppColors.success : AppColors.danger,
                    ),
                    label: Text(product.isOutOfStock ? 'Desmarcar Esgotado' : 'Marcar Esgotado'),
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

              // Lotes fechados na Reserva (PVPS / FEFO)
              const Divider(height: 22),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Validades Fechados / Reserva (${activeLots.length})',
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () {
                      Navigator.pop(ctx);
                      _showSealedLotEditorSheet(product: product, defaultAddToFreezer: false);
                    },
                    icon: const Icon(Icons.add, size: 16),
                    label: const Text('Nova DV'),
                  ),
                ],
              ),
              if (activeLots.isEmpty)
                const Padding(
                  padding: EdgeInsets.only(bottom: 8),
                  child: Text(
                    'Nenhuma DV cadastrada para pacotes fechados ainda. Toque em "+ Nova DV" para registrar.',
                    style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                  ),
                )
              else
                ...activeLots.map((lot) {
                  final dvTxt = (lot.expiryDate != null && lot.expiryDate!.isNotEmpty)
                      ? 'DV ${fmt.format(parseIsoDate(lot.expiryDate!))}'
                      : 'Sem DV';
                  return ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      '$dvTxt • ${lot.remainingSealedQty} pct (${_freezerName(lot.destinationFreezer)})',
                      style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                    ),
                    subtitle: Text(
                      'CD ${fmt.format(parseIsoDate(lot.receivedDate))}'
                      '${lot.batchNote != null ? " • ${lot.batchNote}" : ""}',
                      style: const TextStyle(fontSize: 11.5),
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          tooltip: 'Editar DV',
                          visualDensity: VisualDensity.compact,
                          onPressed: () {
                            Navigator.pop(ctx);
                            _showSealedLotEditorSheet(product: product, existingLot: lot);
                          },
                          icon: const Icon(Icons.edit_outlined, size: 19, color: AppColors.info),
                        ),
                        IconButton(
                          tooltip: 'Remover registro DV',
                          visualDensity: VisualDensity.compact,
                          onPressed: () async {
                            await ref.read(inventoryServiceProvider).deleteCdReceipt(lot.id);
                            if (ctx.mounted) Navigator.pop(ctx);
                          },
                          icon: const Icon(Icons.delete_outline, size: 19, color: AppColors.danger),
                        ),
                      ],
                    ),
                  );
                }),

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

  /// Conferência de contagem real para um produto (calcula e registra diferença)
  Future<void> _showAuditProductSheet(Product product) async {
    int pad = product.qtyPadariaFechados;
    int bra = product.qtyReservaBranco;
    int vid = product.qtyReservaVidro;
    final prevTotal = pad + bra + vid;
    final noteCtrl = TextEditingController();

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) {
          final nextTotal = pad + bra + vid;
          final diff = nextTotal - prevTotal;
          final diffTxt = diff > 0 ? '+$diff' : '$diff';
          final diffColor = diff == 0
              ? AppColors.success
              : diff < 0
                  ? AppColors.danger
                  : AppColors.info;

          return Padding(
            padding: EdgeInsets.fromLTRB(16, 16, 16, MediaQuery.of(ctx).viewInsets.bottom + 16),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Conferir — ${product.name}',
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                  Text(
                    'Sistema: $prevTotal pct → Contado: $nextTotal pct (Dif.: $diffTxt)',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: diffColor),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Freezer Padaria', style: TextStyle(fontWeight: FontWeight.w600)),
                      AppThumbStepper(value: pad, min: 0, onChanged: (v) => setS(() => pad = v)),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Reserva Branco', style: TextStyle(fontWeight: FontWeight.w600)),
                      AppThumbStepper(value: bra, min: 0, onChanged: (v) => setS(() => bra = v)),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Reserva Vidro', style: TextStyle(fontWeight: FontWeight.w600)),
                      AppThumbStepper(value: vid, min: 0, onChanged: (v) => setS(() => vid = v)),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: noteCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Observação da diferença (ex: assado à tarde, falta CD)',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    height: 46,
                    child: FilledButton.icon(
                      onPressed: () async {
                        await ref.read(inventoryAuditServiceProvider).applyProductAuditCount(
                              product: product,
                              newPadaria: pad,
                              newBranco: bra,
                              newVidro: vid,
                              notes: noteCtrl.text,
                            );
                        if (ctx.mounted) Navigator.pop(ctx);
                      },
                      icon: const Icon(Icons.fact_check_outlined),
                      label: const Text('Registrar Contagem'),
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

  Future<void> _showAuditScheduleSheet() async {
    final current = ref.read(weeklyAuditScheduleProvider);
    int day = current.weekday;
    int hour = current.hour;

    await showModalBottomSheet(
      context: context,
      useSafeArea: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Agendar Lembrete Semanal de Inventário',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
              ),
              const SizedBox(height: 12),
              InputDecorator(
                decoration: const InputDecoration(
                  labelText: 'Dia da semana',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<int>(
                    value: day,
                    isExpanded: true,
                    items: kWeekdayNames.entries
                        .map((e) => DropdownMenuItem(value: e.key, child: Text(e.value)))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setS(() => day = v);
                    },
                  ),
                ),
              ),
              const SizedBox(height: 10),
              InputDecorator(
                decoration: const InputDecoration(
                  labelText: 'Horário do alarme',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<int>(
                    value: hour,
                    isExpanded: true,
                    items: List.generate(10, (i) => i + 6)
                        .map((h) => DropdownMenuItem(
                              value: h,
                              child: Text('${h.toString().padLeft(2, '0')}:00'),
                            ))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setS(() => hour = v);
                    },
                  ),
                ),
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                height: 46,
                child: FilledButton(
                  onPressed: () async {
                    await ref.read(appSettingsServiceProvider).setWeeklyAuditSchedule(
                          weekday: day,
                          hour: hour,
                        );
                    if (ctx.mounted) Navigator.pop(ctx);
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            'Lembrete semanal atualizado: ${kWeekdayNames[day]} às ${hour.toString().padLeft(2, '0')}:00.',
                          ),
                          backgroundColor: AppColors.success,
                        ),
                      );
                    }
                  },
                  child: const Text('Salvar Lembrete'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _sortChip(String key, String label) {
    final active = _sortBy == key;
    final arrow = active ? (_sortAsc ? ' ▲' : ' ▼') : '';
    return FilterChip(
      visualDensity: VisualDensity.compact,
      label: Text('$label$arrow', style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600)),
      selected: active,
      onSelected: (_) => _toggleSort(key),
    );
  }

  @override
  Widget build(BuildContext context) {
    final productsAsync = ref.watch(productsStreamProvider);
    final openPkgs = ref.watch(activeOpenPackagesStreamProvider).valueOrNull ?? [];
    final receipts = ref.watch(cdReceiptsStreamProvider).valueOrNull ?? [];
    final consumablesAsync = ref.watch(consumablesStreamProvider);
    final consumableOpenLogs = ref.watch(consumableOpenLogsStreamProvider).valueOrNull ?? [];
    final audits = ref.watch(inventoryAuditsStreamProvider).valueOrNull ?? [];
    final lastAuditIso = ref.watch(lastInventoryAuditDateProvider);
    final auditSchedule = ref.watch(weeklyAuditScheduleProvider);
    final shortFmt = DateFormat('dd/MM');

    final openByProd = <String, List<OpenPackage>>{};
    for (final pkg in openPkgs) {
      openByProd.putIfAbsent(pkg.productId, () => []).add(pkg);
    }
    final receiptsByProd = <String, List<CdReceipt>>{};
    for (final r in receipts) {
      receiptsByProd.putIfAbsent(r.productId, () => []).add(r);
    }
    final latestOpenByConsumable = <String, ConsumableOpenLog>{};
    for (final log in consumableOpenLogs) {
      final prev = latestOpenByConsumable[log.consumableId];
      if (prev == null || log.openedAt.isAfter(prev.openedAt)) {
        latestOpenByConsumable[log.consumableId] = log;
      }
    }

    final onConsumablesTab = _tabController.index == 1;

    return Column(
      children: [
        // Barra de PDFs + Botão Dinâmico (+ Produto / + Consumível)
        Container(
          color: AppColors.surface,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _exportingPdf ? null : () => _exportPdf(teamReport: false),
                  style: OutlinedButton.styleFrom(visualDensity: VisualDensity.compact),
                  icon: const Icon(Icons.picture_as_pdf_outlined, size: 16, color: AppColors.diaRed),
                  label: const Text('PDF Corp.', style: TextStyle(fontSize: 11.5)),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _exportingPdf ? null : () => _exportPdf(teamReport: true),
                  style: OutlinedButton.styleFrom(visualDensity: VisualDensity.compact),
                  icon: const Icon(Icons.kitchen_outlined, size: 16),
                  label: const Text('PDF 3F', style: TextStyle(fontSize: 11.5)),
                ),
              ),
              const SizedBox(width: 6),
              FilledButton.icon(
                onPressed: onConsumablesTab ? () => _showConsumableEditorSheet() : () => _showProductEditorSheet(),
                style: FilledButton.styleFrom(visualDensity: VisualDensity.compact),
                icon: const Icon(Icons.add, size: 16),
                label: Text(onConsumablesTab ? 'Consumível' : 'Produto', style: const TextStyle(fontSize: 11.5)),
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
              Tab(text: 'Produtos (3F)'),
              Tab(text: 'Consumíveis'),
              Tab(text: 'Conferência'),
            ],
          ),
        ),
        Expanded(
          child: TabBarView(
            controller: _tabController,
            children: [
              // ABA 1: Produtos (3 Freezers) — Abrir Pacote direto + Pílula Abertos + DV Reserva PVPS
              productsAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, _) => Center(child: Text('Erro: $e')),
                data: (products) {
                  final q = _searchCtrl.text.trim().toLowerCase();
                  final matched = products.where((p) {
                    if (!p.isActive) return false;
                    if (_categoryFilter != 'Todas' && p.category != _categoryFilter) return false;
                    if (q.isNotEmpty && !'${p.scaleCode} ${p.name} ${p.brand}'.toLowerCase().contains(q)) {
                      return false;
                    }
                    return true;
                  }).toList();

                  final filtered = sortProductsInStockFirst(
                    matched,
                    openByProd,
                    sortBy: _sortBy,
                    ascending: _sortAsc,
                  );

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
                      SizedBox(
                        height: 38,
                        child: ListView(
                          scrollDirection: Axis.horizontal,
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          children: ['Todas', ...kProductCategories]
                              .map(
                                (c) => Padding(
                                  padding: const EdgeInsets.only(right: 6),
                                  child: ChoiceChip(
                                    visualDensity: VisualDensity.compact,
                                    label: Text(c, style: const TextStyle(fontSize: 11.5)),
                                    selected: _categoryFilter == c,
                                    onSelected: (_) => setState(() => _categoryFilter = c),
                                  ),
                                ),
                              )
                              .toList(),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(12, 4, 12, 4),
                        child: Row(
                          children: [
                            const Text('Ordenar:',
                                style: TextStyle(fontSize: 11.5, color: AppColors.textSecondary)),
                            const SizedBox(width: 6),
                            _sortChip('closed', 'Fechados'),
                            const SizedBox(width: 6),
                            _sortChip('open', 'Abertos'),
                            const SizedBox(width: 6),
                            _sortChip('name', 'Nome'),
                          ],
                        ),
                      ),
                      Expanded(
                        child: filtered.isEmpty
                            ? const AppEmptyState(
                                icon: Icons.inventory_2_outlined,
                                title: 'Nenhum produto encontrado',
                                subtitle: 'Ajuste o filtro ou toque em "+ Produto" para cadastrar.',
                              )
                            : ListView.separated(
                                padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
                                itemCount: filtered.length,
                                separatorBuilder: (_, _) => const SizedBox(height: 8),
                                itemBuilder: (_, index) {
                                  final prod = filtered[index];
                                  final opens = openByProd[prod.id] ?? [];
                                  final prodReceipts = receiptsByProd[prod.id] ?? [];
                                  final fefoLots = sortActiveReceiptsFefo(prodReceipts);
                                  final nearestDvLot = fefoLots.where(
                                    (r) => r.expiryDate != null && r.expiryDate!.isNotEmpty,
                                  );
                                  final nearestDvIso =
                                      nearestDvLot.isNotEmpty ? nearestDvLot.first.expiryDate : null;

                                  final closedTotal = prod.qtyPadariaFechados +
                                      prod.qtyReservaBranco +
                                      prod.qtyReservaVidro;
                                  final inStock = !prod.isOutOfStock && (closedTotal > 0 || opens.isNotEmpty);
                                  final canOpenAny = closedTotal > 0;

                                  return Card(
                                    color: inStock ? AppColors.surface : const Color(0xFFFAFAFB),
                                    child: Padding(
                                      padding: const EdgeInsets.all(12),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          // Cabeçalho limpo: Código/Nome + Menu Mais
                                          Row(
                                            children: [
                                              Expanded(
                                                child: Text(
                                                  '${prod.scaleCode} | ${prod.name}',
                                                  style: TextStyle(
                                                    fontWeight: FontWeight.w700,
                                                    fontSize: 13.5,
                                                    color: prod.isOutOfStock
                                                        ? AppColors.textSecondary
                                                        : AppColors.textPrimary,
                                                  ),
                                                  overflow: TextOverflow.ellipsis,
                                                ),
                                              ),
                                              IconButton(
                                                tooltip: 'Mais opções (CD, DVs, Editar)',
                                                visualDensity: VisualDensity.compact,
                                                onPressed: () =>
                                                    _showProductActionsSheet(prod, opens, prodReceipts),
                                                icon: const Icon(Icons.more_horiz, size: 22),
                                              ),
                                            ],
                                          ),
                                          Text(
                                            '${prod.brand} • Total fechados: $closedTotal pct',
                                            style: const TextStyle(
                                              fontSize: 11.5,
                                              color: AppColors.textSecondary,
                                            ),
                                          ),
                                          const SizedBox(height: 8),

                                          // Linha de Ações Diretas: Abrir Pacote + Pílula Abertos + DV Reserva + Esgotado
                                          Wrap(
                                            spacing: 6,
                                            runSpacing: 6,
                                            crossAxisAlignment: WrapCrossAlignment.center,
                                            children: [
                                              FilledButton.icon(
                                                style: FilledButton.styleFrom(
                                                  visualDensity: VisualDensity.compact,
                                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                                ),
                                                onPressed: canOpenAny
                                                    ? () => _handleQuickOpenPackage(prod, prodReceipts)
                                                    : null,
                                                icon: const Icon(Icons.open_in_new, size: 15),
                                                label: const Text('Abrir Pacote', style: TextStyle(fontSize: 12)),
                                              ),
                                              if (opens.isNotEmpty)
                                                InkWell(
                                                  onTap: () => _showOpenPackagesSheet(prod, opens),
                                                  borderRadius: BorderRadius.circular(16),
                                                  child: AppStatusBadge(
                                                    label:
                                                        '${opens.length} aberto • vence ${shortFmt.format(opens.first.expiresAt)}',
                                                    color: opens.first.expiresAt.isBefore(DateTime.now())
                                                        ? AppColors.danger
                                                        : AppColors.info,
                                                    backgroundColor: opens.first.expiresAt.isBefore(DateTime.now())
                                                        ? AppColors.dangerSoft
                                                        : AppColors.infoSoft,
                                                    fontSize: 11,
                                                  ),
                                                ),
                                              InkWell(
                                                onTap: () => _showProductActionsSheet(prod, opens, prodReceipts),
                                                borderRadius: BorderRadius.circular(16),
                                                child: AppStatusBadge(
                                                  label: nearestDvIso != null
                                                      ? 'DV Reserva ${shortFmt.format(parseIsoDate(nearestDvIso))}'
                                                      : '+ DV Reserva',
                                                  color: nearestDvIso != null
                                                      ? AppColors.success
                                                      : AppColors.textSecondary,
                                                  backgroundColor: nearestDvIso != null
                                                      ? AppColors.successSoft
                                                      : AppColors.background,
                                                  fontSize: 11,
                                                ),
                                              ),
                                              InkWell(
                                                onTap: () => ref
                                                    .read(inventoryAuditServiceProvider)
                                                    .markProductOutOfStock(prod, outOfStock: !prod.isOutOfStock),
                                                borderRadius: BorderRadius.circular(16),
                                                child: AppStatusBadge(
                                                  label: prod.isOutOfStock ? 'ESGOTADO ✓' : 'Esgotado',
                                                  color: prod.isOutOfStock
                                                      ? AppColors.danger
                                                      : AppColors.textSecondary,
                                                  backgroundColor: prod.isOutOfStock
                                                      ? AppColors.dangerSoft
                                                      : AppColors.background,
                                                  fontSize: 11,
                                                ),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 10),

                                          // Steppers dos 3 Freezers
                                          Row(
                                            children: [
                                              Expanded(
                                                child: _freezerPillStepper(
                                                  label: 'Padaria',
                                                  value: prod.qtyPadariaFechados,
                                                  onMinus: () {
                                                    HapticFeedback.lightImpact();
                                                    ref
                                                        .read(inventoryServiceProvider)
                                                        .adjustFreezerQty(prod, deltaPadaria: -1);
                                                  },
                                                  onPlus: () async {
                                                    HapticFeedback.lightImpact();
                                                    await ref
                                                        .read(inventoryServiceProvider)
                                                        .adjustFreezerQty(prod, deltaPadaria: 1);
                                                    await ref
                                                        .read(inventoryAuditServiceProvider)
                                                        .syncOutOfStockFlagAfterRestock(prod.id);
                                                  },
                                                  onTapNumber: () => _promptDirectFreezerQty(
                                                    product: prod,
                                                    freezerLabel: 'Freezer Padaria',
                                                    currentQty: prod.qtyPadariaFechados,
                                                    onApplyDelta: (d) => ref
                                                        .read(inventoryServiceProvider)
                                                        .adjustFreezerQty(prod, deltaPadaria: d),
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(width: 6),
                                              Expanded(
                                                child: _freezerPillStepper(
                                                  label: 'Branco',
                                                  value: prod.qtyReservaBranco,
                                                  onMinus: () {
                                                    HapticFeedback.lightImpact();
                                                    ref
                                                        .read(inventoryServiceProvider)
                                                        .adjustFreezerQty(prod, deltaBranco: -1);
                                                  },
                                                  onPlus: () async {
                                                    HapticFeedback.lightImpact();
                                                    await ref
                                                        .read(inventoryServiceProvider)
                                                        .adjustFreezerQty(prod, deltaBranco: 1);
                                                    await ref
                                                        .read(inventoryAuditServiceProvider)
                                                        .syncOutOfStockFlagAfterRestock(prod.id);
                                                  },
                                                  onTapNumber: () => _promptDirectFreezerQty(
                                                    product: prod,
                                                    freezerLabel: 'Reserva Branco',
                                                    currentQty: prod.qtyReservaBranco,
                                                    onApplyDelta: (d) => ref
                                                        .read(inventoryServiceProvider)
                                                        .adjustFreezerQty(prod, deltaBranco: d),
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(width: 6),
                                              Expanded(
                                                child: _freezerPillStepper(
                                                  label: 'Vidro',
                                                  value: prod.qtyReservaVidro,
                                                  onMinus: () {
                                                    HapticFeedback.lightImpact();
                                                    ref
                                                        .read(inventoryServiceProvider)
                                                        .adjustFreezerQty(prod, deltaVidro: -1);
                                                  },
                                                  onPlus: () async {
                                                    HapticFeedback.lightImpact();
                                                    await ref
                                                        .read(inventoryServiceProvider)
                                                        .adjustFreezerQty(prod, deltaVidro: 1);
                                                    await ref
                                                        .read(inventoryAuditServiceProvider)
                                                        .syncOutOfStockFlagAfterRestock(prod.id);
                                                  },
                                                  onTapNumber: () => _promptDirectFreezerQty(
                                                    product: prod,
                                                    freezerLabel: 'Reserva Vidro',
                                                    currentQty: prod.qtyReservaVidro,
                                                    onApplyDelta: (d) => ref
                                                        .read(inventoryServiceProvider)
                                                        .adjustFreezerQty(prod, deltaVidro: d),
                                                  ),
                                                ),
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

              // ABA 2: Consumíveis (+ Novo Consumível, Abrir em 1 toque, EAN-13 e última abertura)
              consumablesAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, _) => Center(child: Text('Erro: $e')),
                data: (items) {
                  final filtered = (_consumableCat == 'Todos'
                          ? [...items]
                          : items.where((c) => c.category == _consumableCat).toList())
                    ..sort((a, b) {
                      final aHas = a.sealedQty > 0;
                      final bHas = b.sealedQty > 0;
                      if (aHas != bHas) return aHas ? -1 : 1;
                      return a.name.compareTo(b.name);
                    });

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
                          separatorBuilder: (_, _) => const SizedBox(height: 8),
                          itemBuilder: (_, index) {
                            final c = filtered[index];
                            final step = c.name.toLowerCase().contains('celofane') ? 0.5 : 1.0;
                            final lastOpen = latestOpenByConsumable[c.id];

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
                                            c.name,
                                            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
                                          ),
                                        ),
                                        IconButton(
                                          tooltip: 'Editar consumível / EAN',
                                          visualDensity: VisualDensity.compact,
                                          onPressed: () => _showConsumableEditorSheet(existing: c),
                                          icon: const Icon(Icons.edit_outlined, size: 19, color: AppColors.info),
                                        ),
                                      ],
                                    ),
                                    Text(
                                      '${c.category} • P${c.priorityTier}'
                                      '${c.barcode != null && c.barcode!.isNotEmpty ? " • EAN ${c.barcode}" : ""}'
                                      '${lastOpen != null ? " • Últ. aberto: ${shortFmt.format(lastOpen.openedAt)}" : ""}',
                                      style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
                                    ),
                                    const SizedBox(height: 8),
                                    Row(
                                      children: [
                                        OutlinedButton.icon(
                                          style: OutlinedButton.styleFrom(
                                            visualDensity: VisualDensity.compact,
                                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                          ),
                                          onPressed: () => _showLogConsumableOpenSheet(c),
                                          icon: const Icon(Icons.lock_open_outlined, size: 15, color: AppColors.diaRed),
                                          label: const Text('Abrir', style: TextStyle(fontSize: 12)),
                                        ),
                                        const Spacer(),
                                        IconButton(
                                          visualDensity: VisualDensity.compact,
                                          onPressed: c.sealedQty > 0
                                              ? () {
                                                  HapticFeedback.lightImpact();
                                                  ref.read(inventoryServiceProvider).adjustConsumableQty(c, -step);
                                                }
                                              : null,
                                          icon: const Icon(Icons.remove_circle_outline, size: 22),
                                        ),
                                        Text(
                                          '${_fmtQty(c.sealedQty)} ${c.unitLabel}',
                                          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
                                        ),
                                        IconButton(
                                          visualDensity: VisualDensity.compact,
                                          onPressed: () {
                                            HapticFeedback.lightImpact();
                                            ref.read(inventoryServiceProvider).adjustConsumableQty(c, step);
                                          },
                                          icon: const Icon(Icons.add_circle_outline, size: 22),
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

              // ABA 3: Conferência Semanal (Lembrete + Contagem com Log de Diferenças)
              ListView(
                padding: const EdgeInsets.all(12),
                children: [
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.fact_check_outlined, size: 20, color: AppColors.diaRed),
                              const SizedBox(width: 8),
                              const Expanded(
                                child: Text(
                                  'Conferência Semanal',
                                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                                ),
                              ),
                              TextButton.icon(
                                onPressed: _showAuditScheduleSheet,
                                icon: const Icon(Icons.notifications_outlined, size: 17),
                                label: Text(
                                  '${kWeekdayNames[auditSchedule.weekday]!.substring(0, 3)} ${auditSchedule.hour.toString().padLeft(2, '0')}h',
                                  style: const TextStyle(fontSize: 12),
                                ),
                              ),
                            ],
                          ),
                          Text(
                            lastAuditIso == null
                                ? 'Nenhuma conferência concluída ainda.'
                                : 'Última concluída: ${DateFormat('dd/MM/yyyy').format(parseIsoDate(lastAuditIso))}',
                            style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                          ),
                          const SizedBox(height: 10),
                          SizedBox(
                            width: double.infinity,
                            child: FilledButton.icon(
                              onPressed: () async {
                                await ref.read(inventoryAuditServiceProvider).completeWeeklyAuditSession();
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text('Conferência Semanal marcada como concluída!'),
                                      backgroundColor: AppColors.success,
                                    ),
                                  );
                                }
                              },
                              icon: const Icon(Icons.check_circle_outline, size: 18),
                              label: const Text('Concluir Conferência Semanal'),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'CONFERIR PRODUTOS (REGISTRA DIFERENÇAS)',
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: 6),
                  ...sortProductsInStockFirst(
                    (productsAsync.valueOrNull ?? []).where((p) => p.isActive).toList(),
                    openByProd,
                    sortBy: 'closed',
                    ascending: false,
                  ).map((prod) {
                    final total =
                        prod.qtyPadariaFechados + prod.qtyReservaBranco + prod.qtyReservaVidro;
                    return Card(
                      margin: const EdgeInsets.only(bottom: 6),
                      child: ListTile(
                        dense: true,
                        title: Text(
                          '${prod.scaleCode} | ${prod.name}',
                          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                        ),
                        subtitle: Text(
                          '${prod.brand} • Sistema: $total pct (P:${prod.qtyPadariaFechados} B:${prod.qtyReservaBranco} V:${prod.qtyReservaVidro})',
                          style: const TextStyle(fontSize: 11.5),
                        ),
                        trailing: OutlinedButton(
                          onPressed: () => _showAuditProductSheet(prod),
                          child: const Text('Contar'),
                        ),
                      ),
                    );
                  }),
                  const SizedBox(height: 14),
                  Text(
                    'HISTÓRICO DE DIVERGÊNCIAS (${audits.length})',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  if (audits.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 12),
                      child: Text(
                        'Nenhuma divergência registrada ainda.',
                        style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
                      ),
                    )
                  else
                    ...audits.take(25).map((a) {
                      final diffTxt = a.differenceQty > 0
                          ? '+${_fmtQty(a.differenceQty)}'
                          : _fmtQty(a.differenceQty);
                      final diffColor = a.differenceQty < 0
                          ? AppColors.danger
                          : a.differenceQty > 0
                              ? AppColors.info
                              : AppColors.success;
                      return Card(
                        margin: const EdgeInsets.only(bottom: 6),
                        child: ListTile(
                          dense: true,
                          title: Text(a.itemName, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                          subtitle: Text(
                            '${DateFormat('dd/MM/yyyy').format(parseIsoDate(a.auditDate))} • '
                            'Antes: ${_fmtQty(a.previousQty)} → Real: ${_fmtQty(a.countedQty)}'
                            '${a.notes != null ? "\nObs.: ${a.notes}" : ""}',
                            style: const TextStyle(fontSize: 11.5),
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              AppStatusBadge(
                                label: diffTxt,
                                color: diffColor,
                                backgroundColor: diffColor.withValues(alpha: 0.12),
                              ),
                              IconButton(
                                visualDensity: VisualDensity.compact,
                                onPressed: () async {
                                  final ok = await confirmDeleteDialog(
                                    context,
                                    title: 'Remover registro?',
                                    message: 'Apagar esta divergência de ${a.itemName}?',
                                  );
                                  if (ok) {
                                    await ref.read(inventoryAuditServiceProvider).deleteAuditLog(a.id);
                                  }
                                },
                                icon: const Icon(Icons.delete_outline, size: 18, color: AppColors.danger),
                              ),
                            ],
                          ),
                        ),
                      );
                    }),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _freezerPillStepper({
    required String label,
    required int value,
    required VoidCallback onMinus,
    required VoidCallback onPlus,
    required VoidCallback onTapNumber,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Text(
            label,
            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 2),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              SizedBox(
                width: 34,
                height: 36,
                child: IconButton(
                  padding: EdgeInsets.zero,
                  onPressed: value > 0 ? onMinus : null,
                  icon: const Icon(Icons.remove, size: 18),
                ),
              ),
              InkWell(
                onTap: onTapNumber,
                borderRadius: BorderRadius.circular(6),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                  child: Text(
                    '$value',
                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5),
                  ),
                ),
              ),
              SizedBox(
                width: 34,
                height: 36,
                child: IconButton(
                  padding: EdgeInsets.zero,
                  onPressed: onPlus,
                  icon: const Icon(Icons.add, size: 18),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}