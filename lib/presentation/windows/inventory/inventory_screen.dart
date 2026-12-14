import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/database/app_database.dart';
import '../../../domain/services/alerts_service.dart';
import '../../../domain/services/app_settings_service.dart';
import '../../../domain/services/inventory_audit_service.dart';
import '../../../domain/services/inventory_service.dart';
import '../../../domain/services/production_service.dart';
import '../../shared/confirm_delete_dialog.dart';
import '../../shared/ui_kit.dart';

class InventoryScreen extends ConsumerStatefulWidget {
  final int initialTab; // 0 = Produtos, 1 = Consumíveis, 2 = Conferência
  final int switchTick;

  const InventoryScreen({
    super.key,
    this.initialTab = 0,
    this.switchTick = 0,
  });

  @override
  ConsumerState<InventoryScreen> createState() => _InventoryScreenState();
}

class _InventoryScreenState extends ConsumerState<InventoryScreen> with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  final _searchCtrl = TextEditingController();
  final _searchFocus = FocusNode();

  String _categoryFilter = 'Todas';
  String _stockFilter = 'ativos'; // ativos, em_estoque, acabando, sem_estoque, esgotado, inativos
  String _sortBy = 'closed'; // 'closed', 'open', 'name'
  bool _sortAsc = false;
  String _consumableCatFilter = 'Todos';

  // Estado do Inspetor Split-Pane (Windows)
  String? _selectedProductId;
  int _draftPad = 0;
  int _draftBra = 0;
  int _draftVid = 0;
  bool _countReductionAsConsumption = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: 3,
      vsync: this,
      initialIndex: widget.initialTab.clamp(0, 2),
    );
  }

  @override
  void didUpdateWidget(covariant InventoryScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.switchTick != oldWidget.switchTick) {
      _tabController.animateTo(widget.initialTab.clamp(0, 2));
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchCtrl.dispose();
    _searchFocus.dispose();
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

  void _selectProductForInspector(Product prod) {
    setState(() {
      _selectedProductId = prod.id;
      _draftPad = prod.qtyPadariaFechados;
      _draftBra = prod.qtyReservaBranco;
      _draftVid = prod.qtyReservaVidro;
      _countReductionAsConsumption = true;
    });
  }

  void _toggleSort(String column) {
    setState(() {
      if (_sortBy == column) {
        _sortAsc = !_sortAsc;
      } else {
        _sortBy = column;
        _sortAsc = column == 'name';
      }
    });
  }

  Widget _sortableHeader(String label, String key, {bool center = false}) {
    final active = _sortBy == key;
    return InkWell(
      onTap: () => _toggleSort(key),
      borderRadius: BorderRadius.circular(6),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
        child: Row(
          mainAxisAlignment: center ? MainAxisAlignment.center : MainAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.4,
                  color: active ? AppColors.diaRed : AppColors.textMuted,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 4),
            Icon(
              active ? (_sortAsc ? Icons.arrow_upward : Icons.arrow_downward) : Icons.unfold_more,
              size: 14,
              color: active ? AppColors.diaRed : AppColors.textMuted,
            ),
          ],
        ),
      ),
    );
  }

  /// Fluxo estrito "Abrir Pacote" diretamente na linha:
  /// - Padaria > 0: deduz 1 direto + Undo 30s.
  /// - Padaria == 0: pergunta somente de qual Reserva (Branco/Vidro com estoque > 0),
  ///   sem "abrir sem baixar" e sem transferir extras; grava/reordena só após Confirmar + Undo 30s.
  Future<void> _handleStrictOpenPackage(Product product, List<CdReceipt> productReceipts) async {
    final invService = ref.read(inventoryServiceProvider);
    final fefo = sortActiveReceiptsFefo(productReceipts);
    final nearestLot = fefo.isNotEmpty ? fefo.first : null;
    final brFmt = DateFormat('dd/MM');

    if (product.qtyPadariaFechados > 0) {
      final token = await invService.openPackageWithUndo(
        product,
        sourceFreezer: 'padaria',
        cdReceiptId: nearestLot?.id,
        cdReceivedDateIso: nearestLot?.receivedDate,
        sealedExpiryDateIso: nearestLot?.expiryDate,
      );
      if (token != null && mounted) {
        if (_selectedProductId == product.id) {
          setState(() => _draftPad = (product.qtyPadariaFechados - 1).clamp(0, 9999));
        }
        final exp = invService.computePostOpenExpiry(
          openedAt: DateTime.now(),
          postOpenValidityDays: product.postOpenValidityDays,
          sealedExpiryDateIso: nearestLot?.expiryDate,
        );
        showUndoSnackBar(
          context,
          message: 'Pacote aberto: ${product.name} (-1 Padaria • Vence ${brFmt.format(exp)}).',
          undoConfirmedMessage: 'Abertura de ${product.name} desfeita.',
          backgroundColor: AppColors.success,
          onUndo: () async {
            await invService.undoOpenPackage(token);
            if (_selectedProductId == product.id && mounted) {
              setState(() => _draftPad = product.qtyPadariaFechados);
            }
          },
        );
      }
      return;
    }

    final hasBranco = product.qtyReservaBranco > 0;
    final hasVidro = product.qtyReservaVidro > 0;
    if (!hasBranco && !hasVidro) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '${product.name} está zerado nos 3 freezers. Clique no item para atualizar o estoque primeiro.',
            ),
            backgroundColor: AppColors.warning,
          ),
        );
      }
      return;
    }

    String selectedFreezer = hasBranco ? 'branco' : 'vidro';
    final confirmed = await showDialog<String>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          title: const Text('De qual freezer você pegou o pacote?'),
          content: SizedBox(
            width: 420,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Freezer da Padaria está zerado para ${product.name}. Escolha o freezer de reserva:',
                  style: AppTextStyles.bodySecondary,
                ),
                const SizedBox(height: 12),
                RadioGroup<String>(
                  groupValue: selectedFreezer,
                  onChanged: (v) {
                    if (v != null) setD(() => selectedFreezer = v);
                  },
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (hasBranco)
                        RadioListTile<String>(
                          contentPadding: EdgeInsets.zero,
                          value: 'branco',
                          title: Text('Reserva Branco (${product.qtyReservaBranco} fechados)'),
                        ),
                      if (hasVidro)
                        RadioListTile<String>(
                          contentPadding: EdgeInsets.zero,
                          value: 'vidro',
                          title: Text('Reserva Vidro (${product.qtyReservaVidro} fechados)'),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          actions: [
            OutlinedButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, selectedFreezer),
              child: const Text('Confirmar'),
            ),
          ],
        ),
      ),
    );

    if (confirmed == null || !mounted) return;

    final token = await invService.openPackageWithUndo(product, sourceFreezer: confirmed);
    if (token != null && mounted) {
      if (_selectedProductId == product.id) {
        setState(() {
          if (confirmed == 'branco') _draftBra = (product.qtyReservaBranco - 1).clamp(0, 9999);
          if (confirmed == 'vidro') _draftVid = (product.qtyReservaVidro - 1).clamp(0, 9999);
        });
      }
      showUndoSnackBar(
        context,
        message: 'Pacote aberto: ${product.name} (-1 ${_freezerName(confirmed)}).',
        undoConfirmedMessage: 'Abertura de ${product.name} desfeita.',
        backgroundColor: AppColors.success,
        onUndo: () async {
          await invService.undoOpenPackage(token);
          if (_selectedProductId == product.id && mounted) {
            setState(() {
              _draftBra = product.qtyReservaBranco;
              _draftVid = product.qtyReservaVidro;
            });
          }
        },
      );
    }
  }

  /// Salva as alterações de quantidade dos 3 freezers do Inspetor (com trava de erro de digitação)
  Future<void> _saveInspectorCounts(Product product) async {
    final totalReduction = (product.qtyPadariaFechados - _draftPad).clamp(0, 9999) +
        (product.qtyReservaBranco - _draftBra).clamp(0, 9999) +
        (product.qtyReservaVidro - _draftVid).clamp(0, 9999);
    final changed = _draftPad != product.qtyPadariaFechados ||
        _draftBra != product.qtyReservaBranco ||
        _draftVid != product.qtyReservaVidro;
    if (!changed) return;

    await ref.read(inventoryServiceProvider).updateProductFreezerCounts(
          product: product,
          newPadaria: _draftPad,
          newBranco: _draftBra,
          newVidro: _draftVid,
          countReductionAsConsumption: _countReductionAsConsumption,
        );
    if (mounted) {
      setState(() => _countReductionAsConsumption = true);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            totalReduction > 0 && _countReductionAsConsumption
                ? 'Estoque de ${product.name} atualizado (-$totalReduction pct registrado no Rendimento).'
                : 'Estoque de ${product.name} atualizado.',
          ),
          backgroundColor: AppColors.success,
        ),
      );
    }
  }

  /// Diálogo dedicado para editar estoque quando a tela estiver estreita (< 980px)
  Future<void> _showCompactProductStockDialog(
    Product product,
    List<OpenPackage> opens,
    List<CdReceipt> receipts,
    ProductYieldInfo? yieldInfo,
  ) async {
    int pad = product.qtyPadariaFechados;
    int bra = product.qtyReservaBranco;
    int vid = product.qtyReservaVidro;
    bool countAsConsumption = true;

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) {
          final red = (product.qtyPadariaFechados - pad).clamp(0, 9999) +
              (product.qtyReservaBranco - bra).clamp(0, 9999) +
              (product.qtyReservaVidro - vid).clamp(0, 9999);

          return AlertDialog(
            title: Text('Editar Estoque — ${product.name}'),
            content: SizedBox(
              width: 540,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${product.scaleCode} | ${product.brand}', style: AppTextStyles.bodySecondary),
                    const SizedBox(height: 12),
                    _buildYieldInfoCard(yieldInfo),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(child: _freezerAdjustBox('Padaria', pad, (v) => setD(() => pad = v))),
                        const SizedBox(width: 8),
                        Expanded(child: _freezerAdjustBox('Branco', bra, (v) => setD(() => bra = v))),
                        const SizedBox(width: 8),
                        Expanded(child: _freezerAdjustBox('Vidro', vid, (v) => setD(() => vid = v))),
                      ],
                    ),
                    if (red > 0) ...[
                      const SizedBox(height: 10),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        dense: true,
                        value: countAsConsumption,
                        onChanged: (v) => setD(() => countAsConsumption = v),
                        title: const Text(
                          'Contar como consumo/saída (para Rendimento)',
                          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(
                          'Redução de -$red pct. Desmarque se estiver apenas corrigindo erro de digitação.',
                          style: AppTextStyles.bodySecondary.copyWith(fontSize: 11.5),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            actions: [
              OutlinedButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
              FilledButton.icon(
                onPressed: () async {
                  await ref.read(inventoryServiceProvider).updateProductFreezerCounts(
                        product: product,
                        newPadaria: pad,
                        newBranco: bra,
                        newVidro: vid,
                        countReductionAsConsumption: countAsConsumption,
                      );
                  if (ctx.mounted) Navigator.pop(ctx);
                },
                icon: const Icon(Icons.save_outlined, size: 17),
                label: const Text('Salvar Estoque'),
              ),
            ],
          );
        },
      ),
    );
  }

  /// Diálogo dedicado para alterar quantidade de um Consumível (lista é somente leitura)
  Future<void> _showConsumableStockDialog(Consumable item) async {
    final step = item.name.toLowerCase().contains('celofane') ? 0.5 : 1.0;
    final qtyCtrl = TextEditingController(text: _fmtQty(item.sealedQty).replaceAll(',', '.'));

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) {
          final parsed = double.tryParse(qtyCtrl.text.replaceAll(',', '.'));
          final valid = parsed != null && parsed >= 0;

          void bump(double delta) {
            final cur = double.tryParse(qtyCtrl.text.replaceAll(',', '.')) ?? item.sealedQty;
            final next = (cur + delta).clamp(0.0, 99999.0);
            qtyCtrl.text = _fmtQty(next).replaceAll(',', '.');
            setD(() {});
          }

          Future<void> submit() async {
            if (!valid) return;
            await ref.read(inventoryServiceProvider).setConsumableQty(item, parsed);
            if (ctx.mounted) Navigator.pop(ctx);
          }

          return AlertDialog(
            title: Text('Editar Estoque — ${item.name}'),
            content: SizedBox(
              width: 420,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${item.category} • Unidade: ${item.unitLabel}', style: AppTextStyles.bodySecondary),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      IconButton.outlined(
                        onPressed: () => bump(-step),
                        icon: const Icon(Icons.remove),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: qtyCtrl,
                          autofocus: true,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          onChanged: (_) => setD(() {}),
                          onSubmitted: (_) => submit(),
                          decoration: InputDecoration(
                            labelText: 'Quantidade fechada (${item.unitLabel}) *',
                            border: const OutlineInputBorder(),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      IconButton.outlined(
                        onPressed: () => bump(step),
                        icon: const Icon(Icons.add),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            actions: [
              TextButton.icon(
                onPressed: () {
                  Navigator.pop(ctx);
                  _showConsumableDialog(existing: item);
                },
                icon: const Icon(Icons.edit_outlined, size: 16),
                label: const Text('Editar Cadastro'),
              ),
              OutlinedButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
              FilledButton.icon(
                onPressed: valid ? submit : null,
                icon: const Icon(Icons.save_outlined, size: 17),
                label: const Text('Salvar'),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _showOpenPackagesDialog(Product product, List<OpenPackage> opens) async {
    final fmt = DateFormat('dd/MM/yyyy');
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Pacotes Abertos — ${product.name}'),
        content: SizedBox(
          width: 460,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Cód. Pós-Aberto: ${product.postOpenCode ?? "A definir"} (${product.postOpenValidityDays}d inclusivo)',
                style: AppTextStyles.bodySecondary,
              ),
              const Divider(height: 18),
              if (opens.isEmpty)
                const Text('Nenhum pacote aberto no momento.')
              else
                ...opens.map((pkg) {
                  final expired = pkg.expiresAt.isBefore(DateTime.now());
                  return ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    title: Text('Aberto ${fmt.format(pkg.openedAt)} • Vence ${fmt.format(pkg.expiresAt)}'),
                    subtitle: Text(
                      pkg.cdReceivedDate != null
                          ? 'CD ${fmt.format(parseIsoDate(pkg.cdReceivedDate!))}'
                          : 'Sem data CD',
                      style: TextStyle(
                        fontSize: 12,
                        color: expired ? AppColors.danger : AppColors.textSecondary,
                      ),
                    ),
                    trailing: AppTonalButton(
                      label: 'Finalizar',
                      color: expired ? AppColors.danger : AppColors.success,
                      backgroundColor: expired ? AppColors.dangerSoft : AppColors.successSoft,
                      compact: true,
                      onPressed: () async {
                        await ref.read(inventoryServiceProvider).finishOpenPackage(pkg.id);
                        if (ctx.mounted) Navigator.pop(ctx);
                        if (mounted) {
                          showUndoSnackBar(
                            context,
                            message: 'Pacote aberto de ${product.name} finalizado.',
                            undoConfirmedMessage: 'Pacote aberto restaurado.',
                            onUndo: () => ref.read(inventoryServiceProvider).reopenFinishedPackage(pkg.id),
                          );
                        }
                      },
                    ),
                  );
                }),
            ],
          ),
        ),
        actions: [
          OutlinedButton(onPressed: () => Navigator.pop(ctx), child: const Text('Fechar')),
        ],
      ),
    );
  }

  Future<void> _showSealedLotDialog({
    required Product product,
    CdReceipt? existingLot,
    bool defaultAddToFreezer = false,
  }) async {
    String freezer = existingLot?.destinationFreezer ?? 'branco';
    final qtyCtrl = TextEditingController(
      text:
          '${existingLot?.remainingSealedQty ?? (defaultAddToFreezer ? 1 : (product.qtyReservaBranco > 0 ? product.qtyReservaBranco : 1))}',
    );
    DateTime receivedDate = existingLot != null ? parseIsoDate(existingLot.receivedDate) : DateTime.now();
    DateTime? expiryDate = (existingLot?.expiryDate != null && existingLot!.expiryDate!.isNotEmpty)
        ? parseIsoDate(existingLot.expiryDate!)
        : DateTime.now().add(const Duration(days: 90));
    bool addToFreezerCount = existingLot == null ? defaultAddToFreezer : false;
    final noteCtrl = TextEditingController(text: existingLot?.batchNote ?? '');
    final fmt = DateFormat('dd/MM/yyyy');

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) {
          final qty = int.tryParse(qtyCtrl.text) ?? 0;
          return AlertDialog(
            title: Text(
              existingLot == null
                  ? (defaultAddToFreezer
                      ? 'Receber do CD (+DV) — ${product.name}'
                      : 'Registrar DV Reserva — ${product.name}')
                  : 'Editar Lote DV — ${product.name}',
            ),
            content: SizedBox(
              width: 480,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            expiryDate != null
                                ? 'Validade (DV): ${fmt.format(expiryDate!)}'
                                : 'Validade (DV): Não informada',
                            style: const TextStyle(
                                fontWeight: FontWeight.w700, fontSize: 14, color: AppColors.diaRed),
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
                            if (picked != null) setD(() => expiryDate = picked);
                          },
                          icon: const Icon(Icons.event, size: 16),
                          label: const Text('Escolher DV'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: qtyCtrl,
                            keyboardType: TextInputType.number,
                            onChanged: (_) => setD(() {}),
                            decoration: const InputDecoration(
                              labelText: 'Pacotes neste lote *',
                              border: OutlineInputBorder(),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: InputDecorator(
                            decoration: const InputDecoration(
                              labelText: 'Freezer',
                              border: OutlineInputBorder(),
                              contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            ),
                            child: DropdownButtonHideUnderline(
                              child: DropdownButton<String>(
                                value: freezer,
                                isExpanded: true,
                                items: const [
                                  DropdownMenuItem(value: 'padaria', child: Text('Padaria')),
                                  DropdownMenuItem(value: 'branco', child: Text('Reserva Branco')),
                                  DropdownMenuItem(value: 'vidro', child: Text('Reserva Vidro')),
                                ],
                                onChanged: (v) {
                                  if (v != null) setD(() => freezer = v);
                                },
                              ),
                            ),
                          ),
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
                            if (picked != null) setD(() => receivedDate = picked);
                          },
                          child: const Text('Alterar'),
                        ),
                      ],
                    ),
                    if (existingLot == null)
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        dense: true,
                        title: const Text('Somar no estoque do freezer'),
                        subtitle: const Text(
                          'Desligue ao anotar DV de pacotes que já estão contados na Reserva.',
                          style: TextStyle(fontSize: 11.5),
                        ),
                        value: addToFreezerCount,
                        onChanged: (v) => setD(() => addToFreezerCount = v),
                      ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: noteCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Observação / Lote (opcional)',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              OutlinedButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
              FilledButton.icon(
                onPressed: (existingLot != null || qty > 0)
                    ? () async {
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
                          await ref
                              .read(inventoryAuditServiceProvider)
                              .syncOutOfStockFlagAfterRestock(product.id);
                          if (_selectedProductId == product.id && mounted) {
                            setState(() {
                              if (freezer == 'padaria') _draftPad += qty;
                              if (freezer == 'branco') _draftBra += qty;
                              if (freezer == 'vidro') _draftVid += qty;
                            });
                          }
                        }
                        if (ctx.mounted) Navigator.pop(ctx);
                      }
                    : null,
                icon: const Icon(Icons.save_outlined, size: 17),
                label: Text(existingLot == null ? 'Salvar Lote DV' : 'Atualizar Lote DV'),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _showProductDialog({Product? existing}) async {
    final scaleCtrl = TextEditingController(text: existing?.scaleCode ?? '');
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final brandCtrl = TextEditingController(text: existing?.brand ?? '');
    final subCatCtrl = TextEditingController(text: existing?.subCategory ?? '');
    final postOpenCtrl = TextEditingController(text: existing?.postOpenCode ?? '');
    final postOpenDaysCtrl = TextEditingController(text: '${existing?.postOpenValidityDays ?? 15}');
    final shelfDaysCtrl = TextEditingController(text: '${(existing?.shelfLifeHours ?? 24) ~/ 24}');
    final unitsCtrl = TextEditingController(text: '${existing?.unitsPerPack ?? 1}');
    final barcodeCtrl = TextEditingController(text: existing?.barcode ?? '');

    String category = existing != null && kProductCategories.contains(existing.category)
        ? existing.category
        : kProductCategories.first;
    String packagingType = existing != null && kPackagingLabels.containsKey(existing.packagingType)
        ? existing.packagingType
        : 'salgados';
    double packFraction = existing?.packagingFraction ?? 1.0;
    bool isActive = existing?.isActive ?? true;

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) {
          final canSave = scaleCtrl.text.trim().isNotEmpty &&
              nameCtrl.text.trim().isNotEmpty &&
              brandCtrl.text.trim().isNotEmpty;

          return AlertDialog(
            title: Text(existing == null ? 'Novo Produto da Padaria' : 'Editar Cadastro do Produto'),
            content: SizedBox(
              width: 520,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: scaleCtrl,
                            onChanged: (_) => setD(() {}),
                            decoration: const InputDecoration(
                              labelText: 'Código Balança *',
                              border: OutlineInputBorder(),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: brandCtrl,
                            textCapitalization: TextCapitalization.characters,
                            onChanged: (_) => setD(() {}),
                            decoration: const InputDecoration(
                              labelText: 'Marca *',
                              border: OutlineInputBorder(),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: nameCtrl,
                      onChanged: (_) => setD(() {}),
                      decoration: const InputDecoration(
                        labelText: 'Nome do Produto *',
                        border: OutlineInputBorder(),
                      ),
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
                                items: kProductCategories
                                    .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                                    .toList(),
                                onChanged: (v) {
                                  if (v != null) setD(() => category = v);
                                },
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: subCatCtrl,
                            decoration: const InputDecoration(
                              labelText: 'Subcategoria',
                              border: OutlineInputBorder(),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: postOpenCtrl,
                            decoration: const InputDecoration(
                              labelText: 'Código Pós-Aberto',
                              border: OutlineInputBorder(),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: postOpenDaysCtrl,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'Val. Pós-Aberto (d)',
                              border: OutlineInputBorder(),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: shelfDaysCtrl,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'Val. Prateleira (dias)',
                              border: OutlineInputBorder(),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: unitsCtrl,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'Unid./Pacote',
                              border: OutlineInputBorder(),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          flex: 2,
                          child: InputDecorator(
                            decoration: const InputDecoration(
                              labelText: 'Embalagem (baixa auto)',
                              border: OutlineInputBorder(),
                              contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 4),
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
                                    setD(() {
                                      packagingType = v;
                                      packFraction = (v == 'celofane' && category == 'Baguetes') ? 0.5 : 1.0;
                                    });
                                  }
                                },
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: InputDecorator(
                            decoration: const InputDecoration(
                              labelText: 'Fração Emb.',
                              border: OutlineInputBorder(),
                              contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                            ),
                            child: DropdownButtonHideUnderline(
                              child: DropdownButton<double>(
                                value: packFraction == 0.5 ? 0.5 : 1.0,
                                isExpanded: true,
                                items: const [
                                  DropdownMenuItem(value: 1.0, child: Text('1,0')),
                                  DropdownMenuItem(value: 0.5, child: Text('0,5')),
                                ],
                                onChanged: (v) {
                                  if (v != null) setD(() => packFraction = v);
                                },
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: barcodeCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Código de Barras (EAN-13)',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 6),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Produto Ativo no Catálogo'),
                      value: isActive,
                      onChanged: (v) => setD(() => isActive = v),
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              OutlinedButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
              FilledButton.icon(
                onPressed: canSave
                    ? () async {
                        final shelfDays = (int.tryParse(shelfDaysCtrl.text) ?? 1).clamp(1, 30);
                        await ref.read(inventoryAuditServiceProvider).saveProductUnified(
                              existingId: existing?.id,
                              scaleCode: scaleCtrl.text,
                              name: nameCtrl.text,
                              brand: brandCtrl.text,
                              category: category,
                              subCategory: subCatCtrl.text,
                              postOpenCode: postOpenCtrl.text,
                              postOpenValidityDays: (int.tryParse(postOpenDaysCtrl.text) ?? 15).clamp(1, 90),
                              shelfLifeHours: shelfDays * 24,
                              unitsPerPack: (int.tryParse(unitsCtrl.text) ?? 1).clamp(1, 50),
                              packagingType: packagingType,
                              packagingFraction: packFraction,
                              barcode: barcodeCtrl.text,
                              isActive: isActive,
                            );
                        if (ctx.mounted) Navigator.pop(ctx);
                      }
                    : null,
                icon: const Icon(Icons.save_outlined, size: 18),
                label: const Text('Salvar Produto'),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildYieldInfoCard(ProductYieldInfo? yInfo) {
    final hasYield = yInfo != null && yInfo.bagsConsumed > 0 && yInfo.packsPerBag != null;
    final startTxt = (yInfo?.trackingStartIso != null)
        ? DateFormat('dd/MM').format(parseIsoDate(yInfo!.trackingStartIso!))
        : null;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: hasYield ? AppColors.metricVendaSoft : AppColors.surfaceSubtle,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: hasYield ? AppColors.metricVenda.withValues(alpha: 0.35) : AppColors.border,
        ),
      ),
      child: Row(
        children: [
          Icon(
            Icons.auto_graph_outlined,
            size: 18,
            color: hasYield ? AppColors.metricVenda : AppColors.textMuted,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('RENDIMENTO POR PACOTE RESERVA', style: AppTextStyles.microHeader),
                const SizedBox(height: 2),
                if (hasYield)
                  Text(
                    '${yInfo.packsPerBag!.toStringAsFixed(1).replaceAll('.', ',')} emb. vitrine / pct freezer'
                    '  (${yInfo.packsBaked} assadas ÷ ${yInfo.bagsConsumed} pct${startTxt != null ? " desde $startTxt" : ""})',
                    style: AppTextStyles.metricNumber(fontSize: 12.5, color: AppColors.metricVenda),
                  )
                else
                  Text(
                    yInfo != null && yInfo.bagsConsumed > 0
                        ? '${yInfo.bagsConsumed} pct consumido(s) — aguardando fornadas para calcular rendimento.'
                        : 'Calculado automaticamente conforme pacotes fechados são abertos/reduzidos e assados.',
                    style: AppTextStyles.bodySecondary.copyWith(fontSize: 11.5),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _freezerAdjustBox(String label, int val, ValueChanged<int> onChanged) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.surfaceSubtle,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Text(label, style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          AppThumbStepper(value: val, min: 0, onChanged: onChanged),
        ],
      ),
    );
  }

  /// Painel direito fixo (Split-Pane Windows) para editar quantidades, ver Rendimento e gerir DVs/Abertos
  Widget _buildProductInspectorPane({
    required Product product,
    required List<OpenPackage> opens,
    required List<CdReceipt> receipts,
    required ProductYieldInfo? yieldInfo,
  }) {
    final fmt = DateFormat('dd/MM/yyyy');
    final activeLots = sortActiveReceiptsFefo(receipts);
    final totalReduction = (product.qtyPadariaFechados - _draftPad).clamp(0, 9999) +
        (product.qtyReservaBranco - _draftBra).clamp(0, 9999) +
        (product.qtyReservaVidro - _draftVid).clamp(0, 9999);
    final hasPendingChanges = _draftPad != product.qtyPadariaFechados ||
        _draftBra != product.qtyReservaBranco ||
        _draftVid != product.qtyReservaVidro;

    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.enter): () {
          if (hasPendingChanges) _saveInspectorCounts(product);
        },
        const SingleActivator(LogicalKeyboardKey.escape): () {
          setState(() => _selectedProductId = null);
        },
      },
      child: Card(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Cabeçalho do Inspetor
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 8, 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            AppCodeChip(code: product.scaleCode),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                product.name,
                                style: AppTextStyles.sectionTitle,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '${product.brand} • ${product.category} • Pós-Aberto: ${product.postOpenCode ?? "-"} (${product.postOpenValidityDays}d)',
                          style: AppTextStyles.bodySecondary,
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Editar cadastro completo',
                    onPressed: () => _showProductDialog(existing: product),
                    icon: const Icon(Icons.edit_outlined, size: 19, color: AppColors.info),
                  ),
                  IconButton(
                    tooltip: 'Fechar painel (Esc)',
                    onPressed: () => setState(() => _selectedProductId = null),
                    icon: const Icon(Icons.close, size: 19),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),

            // Conteúdo rolável do Inspetor
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(14),
                children: [
                  _buildYieldInfoCard(yieldInfo),
                  const SizedBox(height: 14),

                  const Text('EDITAR QUANTIDADES NOS 3 FREEZERS', style: AppTextStyles.microHeader),
                  const SizedBox(height: 8),
                  _freezerRowEditor('Freezer Padaria', _draftPad, (v) => setState(() => _draftPad = v)),
                  const SizedBox(height: 8),
                  _freezerRowEditor('Reserva Branco', _draftBra, (v) => setState(() => _draftBra = v)),
                  const SizedBox(height: 8),
                  _freezerRowEditor('Reserva Vidro', _draftVid, (v) => setState(() => _draftVid = v)),

                  if (totalReduction > 0) ...[
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: AppColors.warningSoft,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: AppColors.warning.withValues(alpha: 0.35)),
                      ),
                      child: SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        dense: true,
                        value: _countReductionAsConsumption,
                        onChanged: (v) => setState(() => _countReductionAsConsumption = v),
                        title: const Text(
                          'Contar como consumo/saída',
                          style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(
                          'Redução de -$totalReduction pct entra no Rendimento. Desmarque para corrigir erro de digitação.',
                          style: AppTextStyles.bodySecondary.copyWith(fontSize: 11),
                        ),
                      ),
                    ),
                  ],

                  const SizedBox(height: 12),
                  Row(
                    children: [
                      if (hasPendingChanges)
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => _selectProductForInspector(product),
                            child: const Text('Descartar'),
                          ),
                        ),
                      if (hasPendingChanges) const SizedBox(width: 8),
                      Expanded(
                        flex: 2,
                        child: FilledButton.icon(
                          onPressed: hasPendingChanges ? () => _saveInspectorCounts(product) : null,
                          icon: const Icon(Icons.save_outlined, size: 17),
                          label: const Text('Salvar Estoque (Enter)'),
                        ),
                      ),
                    ],
                  ),
                  const Divider(height: 24),

                  // Transferências rápidas & Recebimento CD
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      AppTonalButton(
                        label: 'Receber CD (+DV)',
                        icon: Icons.local_shipping_outlined,
                        color: AppColors.success,
                        backgroundColor: AppColors.successSoft,
                        compact: true,
                        onPressed: () => _showSealedLotDialog(product: product, defaultAddToFreezer: true),
                      ),
                      AppTonalButton(
                        label: 'Anotar DV Reserva',
                        icon: Icons.event_note_outlined,
                        color: AppColors.info,
                        backgroundColor: AppColors.infoSoft,
                        compact: true,
                        onPressed: () => _showSealedLotDialog(product: product, defaultAddToFreezer: false),
                      ),
                      if (product.qtyReservaBranco > 0)
                        AppTonalButton(
                          label: '1 Branco → Padaria',
                          icon: Icons.swap_horiz,
                          color: AppColors.textPrimary,
                          backgroundColor: AppColors.surfaceSubtle,
                          compact: true,
                          onPressed: () async {
                            await ref
                                .read(inventoryServiceProvider)
                                .transferToPadaria(product, fromFreezer: 'branco', qty: 1);
                            if (mounted) {
                              setState(() {
                                _draftBra = (product.qtyReservaBranco - 1).clamp(0, 9999);
                                _draftPad = product.qtyPadariaFechados + 1;
                              });
                            }
                          },
                        ),
                      if (product.qtyReservaVidro > 0)
                        AppTonalButton(
                          label: '1 Vidro → Padaria',
                          icon: Icons.swap_horiz,
                          color: AppColors.textPrimary,
                          backgroundColor: AppColors.surfaceSubtle,
                          compact: true,
                          onPressed: () async {
                            await ref
                                .read(inventoryServiceProvider)
                                .transferToPadaria(product, fromFreezer: 'vidro', qty: 1);
                            if (mounted) {
                              setState(() {
                                _draftVid = (product.qtyReservaVidro - 1).clamp(0, 9999);
                                _draftPad = product.qtyPadariaFechados + 1;
                              });
                            }
                          },
                        ),
                    ],
                  ),

                  // Lotes Fechados (PVPS / FEFO)
                  const Divider(height: 24),
                  Text('VALIDADES FECHADOS / RESERVA (${activeLots.length})', style: AppTextStyles.microHeader),
                  const SizedBox(height: 6),
                  if (activeLots.isEmpty)
                    const Text('Nenhuma DV cadastrada.', style: AppTextStyles.bodySecondary)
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
                          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12.5),
                        ),
                        subtitle: Text(
                          'CD ${fmt.format(parseIsoDate(lot.receivedDate))}'
                          '${lot.batchNote != null ? " • ${lot.batchNote}" : ""}',
                          style: AppTextStyles.bodySecondary.copyWith(fontSize: 11.5),
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              visualDensity: VisualDensity.compact,
                              onPressed: () => _showSealedLotDialog(product: product, existingLot: lot),
                              icon: const Icon(Icons.edit_outlined, size: 17, color: AppColors.info),
                            ),
                            IconButton(
                              visualDensity: VisualDensity.compact,
                              onPressed: () => ref.read(inventoryServiceProvider).deleteCdReceipt(lot.id),
                              icon: const Icon(Icons.delete_outline, size: 17, color: AppColors.danger),
                            ),
                          ],
                        ),
                      );
                    }),

                  if (opens.isNotEmpty) ...[
                    const Divider(height: 24),
                    Text('PACOTES ABERTOS (${opens.length})', style: AppTextStyles.microHeader),
                    const SizedBox(height: 6),
                    ...opens.map((pkg) {
                      final expired = pkg.expiresAt.isBefore(DateTime.now());
                      return ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        title: Text('Aberto ${fmt.format(pkg.openedAt)} • Vence ${fmt.format(pkg.expiresAt)}',
                            style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
                        subtitle: Text(
                          pkg.cdReceivedDate != null ? 'CD ${pkg.cdReceivedDate}' : 'Sem data CD',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: expired ? AppColors.danger : AppColors.textSecondary,
                          ),
                        ),
                        trailing: AppTonalButton(
                          label: 'Finalizar',
                          color: expired ? AppColors.danger : AppColors.success,
                          backgroundColor: expired ? AppColors.dangerSoft : AppColors.successSoft,
                          compact: true,
                          onPressed: () async {
                            await ref.read(inventoryServiceProvider).finishOpenPackage(pkg.id);
                            if (mounted) {
                              showUndoSnackBar(
                                context,
                                message: 'Pacote aberto de ${product.name} finalizado.',
                                undoConfirmedMessage: 'Pacote aberto restaurado.',
                                onUndo: () => ref.read(inventoryServiceProvider).reopenFinishedPackage(pkg.id),
                              );
                            }
                          },
                        ),
                      );
                    }),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _freezerRowEditor(String label, int value, ValueChanged<int> onChanged) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.surfaceSubtle,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: AppTextStyles.itemPrimary.copyWith(fontSize: 13.5)),
          AppThumbStepper(value: value, min: 0, label: label, onChanged: onChanged),
        ],
      ),
    );
  }

  Future<void> _showAuditProductDialog(Product product) async {
    int pad = product.qtyPadariaFechados;
    int bra = product.qtyReservaBranco;
    int vid = product.qtyReservaVidro;
    final prevTotal = pad + bra + vid;
    final noteCtrl = TextEditingController();

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) {
          final nextTotal = pad + bra + vid;
          final diff = nextTotal - prevTotal;
          final diffTxt = diff > 0 ? '+$diff' : '$diff';
          final diffColor = diff == 0
              ? AppColors.success
              : diff < 0
                  ? AppColors.danger
                  : AppColors.info;

          return AlertDialog(
            title: Text('Conferência — ${product.name}'),
            content: SizedBox(
              width: 500,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Sistema: $prevTotal pct  →  Contado: $nextTotal pct  (Diferença: $diffTxt)',
                    style: AppTextStyles.metricNumber(color: diffColor),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(child: _freezerAdjustBox('Padaria', pad, (v) => setD(() => pad = v))),
                      const SizedBox(width: 8),
                      Expanded(child: _freezerAdjustBox('Branco', bra, (v) => setD(() => bra = v))),
                      const SizedBox(width: 8),
                      Expanded(child: _freezerAdjustBox('Vidro', vid, (v) => setD(() => vid = v))),
                    ],
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: noteCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Observação da diferença (ex: assado sem lançar, falta CD)',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              OutlinedButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
              FilledButton.icon(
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
                icon: const Icon(Icons.fact_check_outlined, size: 17),
                label: const Text('Registrar Contagem'),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _showConsumableDialog({Consumable? existing}) async {
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final qtyCtrl = TextEditingController(
      text: existing != null ? _fmtQty(existing.sealedQty).replaceAll(',', '.') : '0',
    );
    final unitCtrl = TextEditingController(text: existing?.unitLabel ?? 'frasco');
    final barcodeCtrl = TextEditingController(text: existing?.barcode ?? '');
    final postOpenCodeCtrl = TextEditingController(text: existing?.postOpenCode ?? '');
    final postOpenDaysCtrl =
        TextEditingController(text: existing?.postOpenValidityDays?.toString() ?? '');
    String cat = existing != null && kConsumableCategories.contains(existing.category)
        ? existing.category
        : kConsumableCategories.last;
    int tier = existing?.priorityTier ?? 2;

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          title: Text(existing == null ? 'Novo Consumível / Embalagem' : 'Editar Consumível'),
          content: SizedBox(
            width: 460,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: nameCtrl,
                    onChanged: (_) => setD(() {}),
                    decoration: const InputDecoration(labelText: 'Nome *', border: OutlineInputBorder()),
                  ),
                  const SizedBox(height: 10),
                  InputDecorator(
                    decoration: const InputDecoration(
                      labelText: 'Categoria',
                      border: OutlineInputBorder(),
                      contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: cat,
                        isExpanded: true,
                        items: kConsumableCategories
                            .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setD(() => cat = v);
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
                          decoration: const InputDecoration(labelText: 'Qtd. Fechados', border: OutlineInputBorder()),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: unitCtrl,
                          decoration: const InputDecoration(labelText: 'Unidade', border: OutlineInputBorder()),
                        ),
                      ),
                      const SizedBox(width: 8),
                      DropdownButton<int>(
                        value: tier,
                        items: const [
                          DropdownMenuItem(value: 1, child: Text('P1')),
                          DropdownMenuItem(value: 2, child: Text('P2')),
                        ],
                        onChanged: (v) {
                          if (v != null) setD(() => tier = v);
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: barcodeCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Código de Barras (EAN-13)',
                      border: OutlineInputBorder(),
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
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          actions: [
            OutlinedButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
            FilledButton(
              onPressed: nameCtrl.text.trim().isNotEmpty
                  ? () async {
                      final qty = double.tryParse(qtyCtrl.text.replaceAll(',', '.')) ?? 0.0;
                      final valDays = int.tryParse(postOpenDaysCtrl.text.trim());
                      final svc = ref.read(inventoryServiceProvider);
                      if (existing == null) {
                        await svc.createConsumable(
                          name: nameCtrl.text,
                          category: cat,
                          priorityTier: tier,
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
                          category: cat,
                          priorityTier: tier,
                          sealedQty: qty,
                          unitLabel: unitCtrl.text,
                          postOpenCode: postOpenCodeCtrl.text,
                          postOpenValidityDays: valDays,
                          barcode: barcodeCtrl.text,
                        );
                      }
                      if (ctx.mounted) Navigator.pop(ctx);
                    }
                  : null,
              child: const Text('Salvar'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showLogConsumableOpenDialog(Consumable item) async {
    final amountCtrl = TextEditingController(text: '1 ${item.unitLabel}');
    final notesCtrl = TextEditingController();
    DateTime openedDate = DateTime.now();
    bool decrementSealed = item.sealedQty >= 1.0;
    final fmt = DateFormat('dd/MM/yyyy');

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          title: Text('Abrir Consumível — ${item.name}'),
          content: SizedBox(
            width: 440,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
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
                        if (picked != null) setD(() => openedDate = picked);
                      },
                      child: const Text('Alterar Data'),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: amountCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Conteúdo / Volume (ex: 1 L, 5 L, 100 unid)',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: notesCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Observação (opcional)',
                    border: OutlineInputBorder(),
                  ),
                ),
                if (item.sealedQty >= 1.0)
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    title: const Text('Descontar -1 do estoque fechado'),
                    value: decrementSealed,
                    onChanged: (v) => setD(() => decrementSealed = v),
                  ),
              ],
            ),
          ),
          actions: [
            OutlinedButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
            FilledButton.icon(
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
              icon: const Icon(Icons.lock_open_outlined, size: 17),
              label: const Text('Registrar Abertura'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showScheduleAuditDialog() async {
    final current = ref.read(weeklyAuditScheduleProvider);
    int day = current.weekday;
    int hour = current.hour;

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          title: const Text('Lembrete Semanal de Inventário (Android)'),
          content: SizedBox(
            width: 380,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                InputDecorator(
                  decoration: const InputDecoration(
                    labelText: 'Dia da semana',
                    border: OutlineInputBorder(),
                    contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<int>(
                      value: day,
                      isExpanded: true,
                      items: kWeekdayNames.entries
                          .map((e) => DropdownMenuItem(value: e.key, child: Text(e.value)))
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setD(() => day = v);
                      },
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                InputDecorator(
                  decoration: const InputDecoration(
                    labelText: 'Horário do alarme',
                    border: OutlineInputBorder(),
                    contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 4),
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
                        if (v != null) setD(() => hour = v);
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            OutlinedButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
            FilledButton(
              onPressed: () async {
                await ref.read(appSettingsServiceProvider).setWeeklyAuditSchedule(weekday: day, hour: hour);
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('Salvar'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _completeWeeklyAudit() async {
    await ref.read(inventoryAuditServiceProvider).completeWeeklyAuditSession();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Conferência Semanal concluída!'),
          backgroundColor: AppColors.success,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final productsAsync = ref.watch(productsStreamProvider);
    final openPkgs = ref.watch(activeOpenPackagesStreamProvider).valueOrNull ?? [];
    final receipts = ref.watch(cdReceiptsStreamProvider).valueOrNull ?? [];
    final consumablesAsync = ref.watch(consumablesStreamProvider);
    final consumableOpenLogs = ref.watch(consumableOpenLogsStreamProvider).valueOrNull ?? [];
    final audits = ref.watch(inventoryAuditsStreamProvider).valueOrNull ?? [];
    final yieldMap = ref.watch(productYieldMapProvider);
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

    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.keyF, control: true): () {
          _searchFocus.requestFocus();
        },
        const SingleActivator(LogicalKeyboardKey.escape): () {
          if (_searchCtrl.text.isNotEmpty) {
            _searchCtrl.clear();
            setState(() {});
          } else if (_selectedProductId != null) {
            setState(() => _selectedProductId = null);
          }
        },
      },
      child: Focus(
        autofocus: false,
        child: Column(
          children: [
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
                  Tab(text: 'Produtos da Padaria (3 Freezers & Rendimento)'),
                  Tab(text: 'Consumíveis, Embalagens & Químicos'),
                  Tab(text: 'Conferência Semanal'),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  // ABA 1: Produtos (Lista somente leitura -> Split-Pane à direita para editar estoque + Abrir Pacote direto)
                  productsAsync.when(
                    loading: () => const Center(child: CircularProgressIndicator()),
                    error: (e, _) => Center(child: Text('Erro: $e')),
                    data: (products) {
                      final q = _searchCtrl.text.trim().toLowerCase();
                      final matched = products.where((p) {
                        final closed = p.qtyPadariaFechados + p.qtyReservaBranco + p.qtyReservaVidro;
                        final opensCount = (openByProd[p.id] ?? const []).length;
                        if (_stockFilter == 'ativos' && !p.isActive) return false;
                        if (_stockFilter == 'em_estoque' &&
                            (!p.isActive || p.isOutOfStock || (closed == 0 && opensCount == 0))) {
                          return false;
                        }
                        if (_stockFilter == 'acabando' && (!p.isActive || closed < 1 || closed > 2)) return false;
                        if (_stockFilter == 'sem_estoque' && (!p.isActive || closed > 0 || opensCount > 0)) {
                          return false;
                        }
                        if (_stockFilter == 'esgotado' && (!p.isActive || !p.isOutOfStock)) return false;
                        if (_stockFilter == 'inativos' && p.isActive) return false;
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

                      Product? selectedProduct;
                      if (_selectedProductId != null) {
                        for (final p in products) {
                          if (p.id == _selectedProductId) {
                            selectedProduct = p;
                            break;
                          }
                        }
                      }

                      return LayoutBuilder(
                        builder: (context, constraints) {
                          final useSplitPane = constraints.maxWidth >= AppLayout.desktopSplitBreakpoint &&
                              selectedProduct != null;

                          return Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                flex: 6,
                                child: Column(
                                  children: [
                                    Row(
                                      children: [
                                        Expanded(
                                          child: AppSearchBar(
                                            controller: _searchCtrl,
                                            focusNode: _searchFocus,
                                            hintText: 'Buscar por Código, Nome ou Marca (Ctrl+F)...',
                                            onChanged: (_) => setState(() {}),
                                          ),
                                        ),
                                        const SizedBox(width: 10),
                                        SizedBox(
                                          width: 195,
                                          child: InputDecorator(
                                            decoration: const InputDecoration(
                                              border: OutlineInputBorder(),
                                              isDense: true,
                                              contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                            ),
                                            child: DropdownButtonHideUnderline(
                                              child: DropdownButton<String>(
                                                value: _categoryFilter,
                                                isExpanded: true,
                                                items: ['Todas', ...kProductCategories]
                                                    .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                                                    .toList(),
                                                onChanged: (v) {
                                                  if (v != null) setState(() => _categoryFilter = v);
                                                },
                                              ),
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 10),
                                        FilledButton.icon(
                                          onPressed: () => _showProductDialog(),
                                          icon: const Icon(Icons.add, size: 18),
                                          label: const Text('Novo Produto'),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Wrap(
                                            spacing: 6,
                                            runSpacing: 6,
                                            children: [
                                              ChoiceChip(
                                                visualDensity: VisualDensity.compact,
                                                label: const Text('Ativos'),
                                                selected: _stockFilter == 'ativos',
                                                onSelected: (_) => setState(() => _stockFilter = 'ativos'),
                                              ),
                                              ChoiceChip(
                                                visualDensity: VisualDensity.compact,
                                                label: const Text('Em estoque'),
                                                selected: _stockFilter == 'em_estoque',
                                                onSelected: (_) => setState(() => _stockFilter = 'em_estoque'),
                                              ),
                                              ChoiceChip(
                                                visualDensity: VisualDensity.compact,
                                                label: const Text('Acabando (1–2)'),
                                                selected: _stockFilter == 'acabando',
                                                onSelected: (_) => setState(() => _stockFilter = 'acabando'),
                                              ),
                                              ChoiceChip(
                                                visualDensity: VisualDensity.compact,
                                                label: const Text('Sem estoque'),
                                                selected: _stockFilter == 'sem_estoque',
                                                onSelected: (_) => setState(() => _stockFilter = 'sem_estoque'),
                                              ),
                                              ChoiceChip(
                                                visualDensity: VisualDensity.compact,
                                                label: const Text('Esgotados'),
                                                selected: _stockFilter == 'esgotado',
                                                onSelected: (_) => setState(() => _stockFilter = 'esgotado'),
                                              ),
                                              ChoiceChip(
                                                visualDensity: VisualDensity.compact,
                                                label: const Text('Inativos'),
                                                selected: _stockFilter == 'inativos',
                                                onSelected: (_) => setState(() => _stockFilter = 'inativos'),
                                              ),
                                            ],
                                          ),
                                        ),
                                        Text(
                                          '${filtered.length} itens • Clique no item para editar estoque',
                                          style: AppTextStyles.bodySecondary.copyWith(fontSize: 11.5),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 8),

                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                                      decoration: BoxDecoration(
                                        color: AppColors.surfaceSubtle,
                                        borderRadius: BorderRadius.circular(8),
                                        border: Border.all(color: AppColors.border),
                                      ),
                                      child: Row(
                                        children: [
                                          Expanded(
                                            flex: 4,
                                            child: _sortableHeader('CÓDIGO | PRODUTO | MARCA', 'name'),
                                          ),
                                          Expanded(
                                            flex: 3,
                                            child: _sortableHeader('FECHADOS (3F) & REND.', 'closed'),
                                          ),
                                          Expanded(
                                            flex: 2,
                                            child: _sortableHeader('ABERTOS', 'open', center: true),
                                          ),
                                          const SizedBox(
                                            width: 190,
                                            child: Align(
                                              alignment: Alignment.centerRight,
                                              child: Text('ABRIR / ESGOTADO', style: AppTextStyles.microHeader),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(height: 8),

                                    Expanded(
                                      child: filtered.isEmpty
                                          ? const AppEmptyState(
                                              icon: Icons.inventory_2_outlined,
                                              title: 'Nenhum produto neste filtro',
                                            )
                                          : ListView.separated(
                                              itemCount: filtered.length,
                                              separatorBuilder: (_, _) => const SizedBox(height: 6),
                                              itemBuilder: (_, index) {
                                                final prod = filtered[index];
                                                final opens = openByProd[prod.id] ?? [];
                                                final prodReceipts = receiptsByProd[prod.id] ?? [];
                                                final yInfo = yieldMap[prod.id];
                                                final closed = prod.qtyPadariaFechados +
                                                    prod.qtyReservaBranco +
                                                    prod.qtyReservaVidro;
                                                final inStock =
                                                    !prod.isOutOfStock && (closed > 0 || opens.isNotEmpty);
                                                final isSelected = _selectedProductId == prod.id;

                                                final (badgeColor, badgeBg) = closed == 0
                                                    ? (AppColors.textSecondary, AppColors.surfaceSubtle)
                                                    : closed <= 2
                                                        ? (AppColors.warning, AppColors.warningSoft)
                                                        : (AppColors.metricVenda, AppColors.metricVendaSoft);

                                                return Card(
                                                  color: isSelected
                                                      ? AppColors.diaRedSoft.withValues(alpha: 0.45)
                                                      : (inStock ? AppColors.surface : AppColors.surfaceSubtle),
                                                  shape: RoundedRectangleBorder(
                                                    borderRadius: BorderRadius.circular(12),
                                                    side: BorderSide(
                                                      color: isSelected ? AppColors.diaRed : AppColors.border,
                                                      width: isSelected ? 1.5 : 1,
                                                    ),
                                                  ),
                                                  child: InkWell(
                                                    borderRadius: BorderRadius.circular(12),
                                                    onTap: () {
                                                      if (constraints.maxWidth >= AppLayout.desktopSplitBreakpoint) {
                                                        _selectProductForInspector(prod);
                                                      } else {
                                                        _showCompactProductStockDialog(
                                                          prod,
                                                          opens,
                                                          prodReceipts,
                                                          yInfo,
                                                        );
                                                      }
                                                    },
                                                    child: Padding(
                                                      padding:
                                                          const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                                                      child: Row(
                                                        children: [
                                                          Expanded(
                                                            flex: 4,
                                                            child: Column(
                                                              crossAxisAlignment: CrossAxisAlignment.start,
                                                              children: [
                                                                Row(
                                                                  children: [
                                                                    AppCodeChip(code: prod.scaleCode),
                                                                    const SizedBox(width: 8),
                                                                    Expanded(
                                                                      child: Text(
                                                                        prod.name,
                                                                        style: AppTextStyles.itemPrimary.copyWith(
                                                                          color: prod.isOutOfStock
                                                                              ? AppColors.textMuted
                                                                              : AppColors.textPrimary,
                                                                        ),
                                                                        overflow: TextOverflow.ellipsis,
                                                                      ),
                                                                    ),
                                                                  ],
                                                                ),
                                                                const SizedBox(height: 3),
                                                                Wrap(
                                                                  spacing: 6,
                                                                  crossAxisAlignment: WrapCrossAlignment.center,
                                                                  children: [
                                                                    Text(
                                                                      '${prod.brand} • ${prod.category}',
                                                                      style: AppTextStyles.bodySecondary
                                                                          .copyWith(fontSize: 11.5),
                                                                    ),
                                                                    if (prod.isOutOfStock)
                                                                      const AppStatusBadge(
                                                                        label: 'ESGOTADO',
                                                                        color: AppColors.danger,
                                                                        backgroundColor: AppColors.dangerSoft,
                                                                        fontSize: 10,
                                                                      ),
                                                                  ],
                                                                ),
                                                              ],
                                                            ),
                                                          ),
                                                          Expanded(
                                                            flex: 3,
                                                            child: Column(
                                                              crossAxisAlignment: CrossAxisAlignment.start,
                                                              children: [
                                                                Wrap(
                                                                  spacing: 6,
                                                                  runSpacing: 4,
                                                                  children: [
                                                                    AppStatusBadge(
                                                                      label: '$closed pct',
                                                                      color: badgeColor,
                                                                      backgroundColor: badgeBg,
                                                                    ),
                                                                    if (yInfo != null &&
                                                                        yInfo.bagsConsumed > 0 &&
                                                                        yInfo.packsPerBag != null)
                                                                      AppStatusBadge(
                                                                        label:
                                                                            '${yInfo.packsPerBag!.toStringAsFixed(1).replaceAll('.', ',')} emb/pct',
                                                                        color: AppColors.info,
                                                                        backgroundColor: AppColors.infoSoft,
                                                                        fontSize: 10,
                                                                      ),
                                                                  ],
                                                                ),
                                                                const SizedBox(height: 4),
                                                                Text(
                                                                  'P: ${prod.qtyPadariaFechados} • B: ${prod.qtyReservaBranco} • V: ${prod.qtyReservaVidro}',
                                                                  style: AppTextStyles.bodySecondary
                                                                      .copyWith(fontSize: 11.5),
                                                                ),
                                                              ],
                                                            ),
                                                          ),
                                                          Expanded(
                                                            flex: 2,
                                                            child: Center(
                                                              child: opens.isEmpty
                                                                  ? const AppStatusBadge(
                                                                      label: '0 ab.',
                                                                      color: AppColors.textMuted,
                                                                      backgroundColor: AppColors.surfaceSubtle,
                                                                    )
                                                                  : InkWell(
                                                                      onTap: () =>
                                                                          _showOpenPackagesDialog(prod, opens),
                                                                      borderRadius: BorderRadius.circular(14),
                                                                      child: AppStatusBadge(
                                                                        label:
                                                                            '${opens.length} ab. • ${shortFmt.format(opens.first.expiresAt)}',
                                                                        color: opens.first.expiresAt
                                                                                .isBefore(DateTime.now())
                                                                            ? AppColors.danger
                                                                            : AppColors.info,
                                                                        backgroundColor: opens.first.expiresAt
                                                                                .isBefore(DateTime.now())
                                                                            ? AppColors.dangerSoft
                                                                            : AppColors.infoSoft,
                                                                        fontSize: 10.5,
                                                                      ),
                                                                    ),
                                                            ),
                                                          ),
                                                          SizedBox(
                                                            width: 190,
                                                            child: Row(
                                                              mainAxisAlignment: MainAxisAlignment.end,
                                                              children: [
                                                                AppTonalButton(
                                                                  label: 'Abrir Pacote',
                                                                  icon: Icons.open_in_new,
                                                                  color: AppColors.diaRed,
                                                                  backgroundColor: AppColors.diaRedSoft,
                                                                  compact: true,
                                                                  onPressed: closed > 0
                                                                      ? () => _handleStrictOpenPackage(
                                                                          prod, prodReceipts)
                                                                      : null,
                                                                ),
                                                                const SizedBox(width: 4),
                                                                Tooltip(
                                                                  message: prod.isOutOfStock
                                                                      ? 'Desmarcar Esgotado'
                                                                      : 'Marcar como Esgotado',
                                                                  child: Checkbox(
                                                                    value: prod.isOutOfStock,
                                                                    activeColor: AppColors.danger,
                                                                    onChanged: (v) => ref
                                                                        .read(inventoryAuditServiceProvider)
                                                                        .markProductOutOfStock(
                                                                          prod,
                                                                          outOfStock: v ?? false,
                                                                        ),
                                                                  ),
                                                                ),
                                                              ],
                                                            ),
                                                          ),
                                                        ],
                                                      ),
                                                    ),
                                                  ),
                                                );
                                              },
                                            ),
                                    ),
                                  ],
                                ),
                              ),

                              // Painel Direito Fixo (Split-Pane Inspector)
                              if (useSplitPane) ...[
                                const SizedBox(width: 14),
                                SizedBox(
                                  width: 390,
                                  child: _buildProductInspectorPane(
                                    product: selectedProduct,
                                    opens: openByProd[selectedProduct.id] ?? [],
                                    receipts: receiptsByProd[selectedProduct.id] ?? [],
                                    yieldInfo: yieldMap[selectedProduct.id],
                                  ),
                                ),
                              ],
                            ],
                          );
                        },
                      );
                    },
                  ),

                  // ABA 2: Consumíveis (Somente leitura na lista -> clique no item abre editor dedicado; Abrir fica na linha)
                  consumablesAsync.when(
                    loading: () => const Center(child: CircularProgressIndicator()),
                    error: (e, _) => Center(child: Text('Erro: $e')),
                    data: (items) {
                      final filtered = (_consumableCatFilter == 'Todos'
                              ? [...items]
                              : items.where((c) => c.category == _consumableCatFilter).toList())
                        ..sort((a, b) {
                          final aHas = a.sealedQty > 0;
                          final bHas = b.sealedQty > 0;
                          if (aHas != bHas) return aHas ? -1 : 1;
                          return a.name.compareTo(b.name);
                        });

                      return Column(
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Wrap(
                                  spacing: 6,
                                  children: ['Todos', ...kConsumableCategories].map((c) {
                                    return ChoiceChip(
                                      label: Text(c),
                                      selected: _consumableCatFilter == c,
                                      onSelected: (_) => setState(() => _consumableCatFilter = c),
                                    );
                                  }).toList(),
                                ),
                              ),
                              const Text(
                                'Clique em um item para alterar a quantidade',
                                style: AppTextStyles.bodySecondary,
                              ),
                              const SizedBox(width: 12),
                              FilledButton.icon(
                                onPressed: () => _showConsumableDialog(),
                                icon: const Icon(Icons.add, size: 17),
                                label: const Text('Novo Consumível'),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Expanded(
                            child: ListView.separated(
                              itemCount: filtered.length,
                              separatorBuilder: (_, _) => const SizedBox(height: 6),
                              itemBuilder: (_, i) {
                                final c = filtered[i];
                                final lastOpen = latestOpenByConsumable[c.id];
                                final eanSuffix = (c.barcode != null && c.barcode!.isNotEmpty)
                                    ? ' • EAN ${c.barcode}'
                                    : '';
                                final openSuffix = lastOpen != null
                                    ? ' • Últ. aberto: ${shortFmt.format(lastOpen.openedAt)}'
                                    : '';

                                return Card(
                                  child: ListTile(
                                    onTap: () => _showConsumableStockDialog(c),
                                    title: Text(c.name, style: AppTextStyles.itemPrimary),
                                    subtitle: Text(
                                      '${c.category} • Prioridade ${c.priorityTier}$eanSuffix$openSuffix',
                                      style: AppTextStyles.bodySecondary,
                                    ),
                                    trailing: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        AppStatusBadge(
                                          label: '${_fmtQty(c.sealedQty)} ${c.unitLabel}',
                                          color: c.sealedQty > 0 ? AppColors.metricVenda : AppColors.textMuted,
                                          backgroundColor: c.sealedQty > 0
                                              ? AppColors.metricVendaSoft
                                              : AppColors.surfaceSubtle,
                                        ),
                                        const SizedBox(width: 10),
                                        AppTonalButton(
                                          label: 'Abrir',
                                          icon: Icons.lock_open_outlined,
                                          color: AppColors.diaRed,
                                          backgroundColor: AppColors.diaRedSoft,
                                          compact: true,
                                          onPressed: () => _showLogConsumableOpenDialog(c),
                                        ),
                                        const SizedBox(width: 4),
                                        const Icon(Icons.chevron_right, color: AppColors.textMuted),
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

                  // ABA 3: Conferência Semanal (mantém contagem rápida com steppers)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        flex: 3,
                        child: Card(
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    const Icon(Icons.fact_check_outlined, size: 20, color: AppColors.diaRed),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          const Text('Conferência Semanal de Inventário',
                                              style: AppTextStyles.sectionTitle),
                                          Text(
                                            lastAuditIso == null
                                                ? 'Nenhuma conferência concluída ainda'
                                                : 'Última concluída: ${DateFormat('dd/MM/yyyy').format(parseIsoDate(lastAuditIso))}',
                                            style: AppTextStyles.bodySecondary,
                                          ),
                                        ],
                                      ),
                                    ),
                                    OutlinedButton.icon(
                                      onPressed: _showScheduleAuditDialog,
                                      icon: const Icon(Icons.notifications_outlined, size: 17),
                                      label: Text(
                                        'Lembrete: ${kWeekdayNames[auditSchedule.weekday]} ${auditSchedule.hour.toString().padLeft(2, '0')}h',
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    FilledButton.icon(
                                      onPressed: _completeWeeklyAudit,
                                      icon: const Icon(Icons.check, size: 17),
                                      label: const Text('Concluir Semana'),
                                    ),
                                  ],
                                ),
                                const Divider(height: 18),
                                Expanded(
                                  child: Builder(
                                    builder: (_) {
                                      final sorted = sortProductsInStockFirst(
                                        (productsAsync.valueOrNull ?? []).where((p) => p.isActive).toList(),
                                        openByProd,
                                        sortBy: 'closed',
                                        ascending: false,
                                      );
                                      return ListView.separated(
                                        itemCount: sorted.length,
                                        separatorBuilder: (_, _) => const Divider(height: 1),
                                        itemBuilder: (_, idx) {
                                          final prod = sorted[idx];
                                          final total = prod.qtyPadariaFechados +
                                              prod.qtyReservaBranco +
                                              prod.qtyReservaVidro;
                                          return ListTile(
                                            dense: true,
                                            leading: AppCodeChip(code: prod.scaleCode),
                                            title: Text('${prod.name} (${prod.brand})',
                                                style: AppTextStyles.itemPrimary.copyWith(fontSize: 13)),
                                            subtitle: Text(
                                              'Sistema: $total pct (P: ${prod.qtyPadariaFechados} • B: ${prod.qtyReservaBranco} • V: ${prod.qtyReservaVidro})',
                                              style: AppTextStyles.bodySecondary,
                                            ),
                                            trailing: AppTonalButton(
                                              label: 'Conferir',
                                              color: AppColors.info,
                                              backgroundColor: AppColors.infoSoft,
                                              compact: true,
                                              onPressed: () => _showAuditProductDialog(prod),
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
                      const SizedBox(width: 14),
                      Expanded(
                        flex: 2,
                        child: Card(
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Divergências Registradas (${audits.length})',
                                    style: AppTextStyles.sectionTitle),
                                const Divider(height: 18),
                                Expanded(
                                  child: audits.isEmpty
                                      ? const AppEmptyState(
                                          icon: Icons.check_circle_outline,
                                          title: 'Nenhuma divergência registrada',
                                          subtitle: 'Ao contar um item com diferença, ela aparecerá aqui.',
                                        )
                                      : ListView.separated(
                                          itemCount: audits.length,
                                          separatorBuilder: (_, _) => const Divider(height: 1),
                                          itemBuilder: (_, idx) {
                                            final a = audits[idx];
                                            final diffTxt = a.differenceQty > 0
                                                ? '+${_fmtQty(a.differenceQty)}'
                                                : _fmtQty(a.differenceQty);
                                            final diffColor = a.differenceQty < 0
                                                ? AppColors.danger
                                                : a.differenceQty > 0
                                                    ? AppColors.info
                                                    : AppColors.success;
                                            return ListTile(
                                              dense: true,
                                              contentPadding: EdgeInsets.zero,
                                              title: Text(
                                                a.itemName,
                                                style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12.5),
                                              ),
                                              subtitle: Text(
                                                '${DateFormat('dd/MM/yyyy').format(parseIsoDate(a.auditDate))} • '
                                                'Antes: ${_fmtQty(a.previousQty)} → Real: ${_fmtQty(a.countedQty)}'
                                                '${a.notes != null ? "\nObs.: ${a.notes}" : ""}',
                                                style: AppTextStyles.bodySecondary.copyWith(fontSize: 11.5),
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
                                                        message: 'Apagar divergência de ${a.itemName}?',
                                                      );
                                                      if (ok) {
                                                        await ref
                                                            .read(inventoryAuditServiceProvider)
                                                            .deleteAuditLog(a.id);
                                                      }
                                                    },
                                                    icon: const Icon(Icons.delete_outline,
                                                        size: 17, color: AppColors.danger),
                                                  ),
                                                ],
                                              ),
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
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}