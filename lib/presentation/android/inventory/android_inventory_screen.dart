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

  /// Fluxo estrito "Abrir Pacote" no card do produto (Padaria > 0 baixa direto;
  /// Padaria == 0 pergunta somente de qual Reserva com estoque > 0; grava/reordena só após Confirmar + Undo 30s)
  Future<void> _handleStrictOpenPackage(Product product, List<CdReceipt> productReceipts) async {
    final invService = ref.read(inventoryServiceProvider);
    final fefo = sortActiveReceiptsFefo(productReceipts);
    final nearestLot = fefo.isNotEmpty ? fefo.first : null;
    final brFmt = DateFormat('dd/MM');

    if (product.qtyPadariaFechados > 0) {
      HapticFeedback.mediumImpact();
      final token = await invService.openPackageWithUndo(
        product,
        sourceFreezer: 'padaria',
        cdReceiptId: nearestLot?.id,
        cdReceivedDateIso: nearestLot?.receivedDate,
        sealedExpiryDateIso: nearestLot?.expiryDate,
      );
      if (token != null && mounted) {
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
          onUndo: () => invService.undoOpenPackage(token),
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
              '${product.name} está zerado nos 3 freezers. Toque no item para atualizar o estoque primeiro.',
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
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Freezer Padaria está zerado para ${product.name}. Selecione a reserva:',
                style: AppTextStyles.bodySecondary,
              ),
              const SizedBox(height: 10),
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
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, selectedFreezer),
              child: const Text('Confirmar'),
            ),
          ],
        ),
      ),
    );

    if (confirmed == null || !mounted) return;
    HapticFeedback.mediumImpact();
    final token = await invService.openPackageWithUndo(product, sourceFreezer: confirmed);
    if (token != null && mounted) {
      showUndoSnackBar(
        context,
        message: 'Pacote aberto: ${product.name} (-1 ${_freezerName(confirmed)}).',
        undoConfirmedMessage: 'Abertura de ${product.name} desfeita.',
        backgroundColor: AppColors.success,
        onUndo: () => invService.undoOpenPackage(token),
      );
    }
  }

  /// Janela dedicada (AppBottomSheetShell — OnePlus 12R) ao tocar em um Produto na lista somente leitura:
  /// somente aqui as quantidades nos 3 freezers podem ser alteradas (+ trava de erro de digitação + Rendimento + DVs)
  Future<void> _showProductStockEditSheet({
    required Product product,
    required List<OpenPackage> opens,
    required List<CdReceipt> receipts,
    required ProductYieldInfo? yieldInfo,
  }) async {
    int pad = product.qtyPadariaFechados;
    int bra = product.qtyReservaBranco;
    int vid = product.qtyReservaVidro;
    bool countAsConsumption = true;
    final activeLots = sortActiveReceiptsFefo(receipts);
    final fmt = DateFormat('dd/MM/yyyy');

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) {
          final totalReduction = (product.qtyPadariaFechados - pad).clamp(0, 9999) +
              (product.qtyReservaBranco - bra).clamp(0, 9999) +
              (product.qtyReservaVidro - vid).clamp(0, 9999);
          final hasChanges = pad != product.qtyPadariaFechados ||
              bra != product.qtyReservaBranco ||
              vid != product.qtyReservaVidro;

          return AppBottomSheetShell(
            title: '${product.scaleCode} | ${product.name}',
            subtitle:
                '${product.brand} • Pós-Aberto: ${product.postOpenCode ?? "-"} (${product.postOpenValidityDays}d)',
            trailing: IconButton(
              tooltip: 'Editar cadastro do produto',
              onPressed: () {
                Navigator.pop(ctx);
                _showProductEditorSheet(existing: product);
              },
              icon: const Icon(Icons.edit_outlined, color: AppColors.info),
            ),
            footer: SizedBox(
              width: double.infinity,
              height: 48,
              child: FilledButton.icon(
                onPressed: hasChanges
                    ? () async {
                        await ref.read(inventoryServiceProvider).updateProductFreezerCounts(
                              product: product,
                              newPadaria: pad,
                              newBranco: bra,
                              newVidro: vid,
                              countReductionAsConsumption: countAsConsumption,
                            );
                        if (ctx.mounted) Navigator.pop(ctx);
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                totalReduction > 0 && countAsConsumption
                                    ? 'Estoque salvo (-$totalReduction pct contabilizado no Rendimento).'
                                    : 'Estoque de ${product.name} atualizado.',
                              ),
                              backgroundColor: AppColors.success,
                            ),
                          );
                        }
                      }
                    : null,
                icon: const Icon(Icons.save_outlined),
                label: const Text('Salvar Quantidades'),
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildYieldCard(yieldInfo),
                const SizedBox(height: 14),
                const Text('QUANTIDADE NOS 3 FREEZERS', style: AppTextStyles.microHeader),
                const SizedBox(height: 8),
                _freezerRowStepper('Freezer Padaria', pad, (v) => setS(() => pad = v)),
                const SizedBox(height: 8),
                _freezerRowStepper('Reserva Branco', bra, (v) => setS(() => bra = v)),
                const SizedBox(height: 8),
                _freezerRowStepper('Reserva Vidro', vid, (v) => setS(() => vid = v)),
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
                      value: countAsConsumption,
                      onChanged: (v) => setS(() => countAsConsumption = v),
                      title: const Text(
                        'Contar como consumo/saída',
                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                      ),
                      subtitle: Text(
                        'Redução de -$totalReduction pct entra no Rendimento. Desmarque para corrigir erro de digitação.',
                        style: AppTextStyles.bodySecondary.copyWith(fontSize: 11),
                      ),
                    ),
                  ),
                ],
                const Divider(height: 24),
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
                      onPressed: () {
                        Navigator.pop(ctx);
                        _showSealedLotEditorSheet(product: product, defaultAddToFreezer: true);
                      },
                    ),
                    AppTonalButton(
                      label: 'Anotar DV Reserva',
                      icon: Icons.event_note_outlined,
                      color: AppColors.info,
                      backgroundColor: AppColors.infoSoft,
                      compact: true,
                      onPressed: () {
                        Navigator.pop(ctx);
                        _showSealedLotEditorSheet(product: product, defaultAddToFreezer: false);
                      },
                    ),
                    AppTonalButton(
                      label: product.isOutOfStock ? 'Desmarcar Esgotado' : 'Marcar Esgotado',
                      icon: product.isOutOfStock ? Icons.check_box : Icons.check_box_outline_blank,
                      color: product.isOutOfStock ? AppColors.success : AppColors.danger,
                      backgroundColor: product.isOutOfStock ? AppColors.successSoft : AppColors.dangerSoft,
                      compact: true,
                      onPressed: () async {
                        await ref
                            .read(inventoryAuditServiceProvider)
                            .markProductOutOfStock(product, outOfStock: !product.isOutOfStock);
                        if (ctx.mounted) Navigator.pop(ctx);
                      },
                    ),
                  ],
                ),
                if (activeLots.isNotEmpty) ...[
                  const Divider(height: 22),
                  Text('VALIDADES FECHADOS (${activeLots.length})', style: AppTextStyles.microHeader),
                  const SizedBox(height: 4),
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
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            onPressed: () {
                              Navigator.pop(ctx);
                              _showSealedLotEditorSheet(product: product, existingLot: lot);
                            },
                            icon: const Icon(Icons.edit_outlined, size: 18, color: AppColors.info),
                          ),
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            onPressed: () async {
                              await ref.read(inventoryServiceProvider).deleteCdReceipt(lot.id);
                              if (ctx.mounted) Navigator.pop(ctx);
                            },
                            icon: const Icon(Icons.delete_outline, size: 18, color: AppColors.danger),
                          ),
                        ],
                      ),
                    );
                  }),
                ],
                if (opens.isNotEmpty) ...[
                  const Divider(height: 22),
                  Text('PACOTES ABERTOS (${opens.length})', style: AppTextStyles.microHeader),
                  const SizedBox(height: 4),
                  ...opens.map((pkg) {
                    final expired = pkg.expiresAt.isBefore(DateTime.now());
                    return ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      title: Text('Aberto ${fmt.format(pkg.openedAt)} • Vence ${fmt.format(pkg.expiresAt)}',
                          style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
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
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildYieldCard(ProductYieldInfo? yInfo) {
    final hasYield = yInfo != null && yInfo.bagsConsumed > 0 && yInfo.packsPerBag != null;
    final startTxt = (yInfo?.trackingStartIso != null)
        ? DateFormat('dd/MM').format(parseIsoDate(yInfo!.trackingStartIso!))
        : null;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: hasYield ? AppColors.metricVendaSoft : AppColors.surfaceSubtle,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: hasYield ? AppColors.metricVenda.withValues(alpha: 0.35) : AppColors.border,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('RENDIMENTO POR PACOTE RESERVA', style: AppTextStyles.microHeader),
          const SizedBox(height: 2),
          if (hasYield)
            Text(
              '${yInfo.packsPerBag!.toStringAsFixed(1).replaceAll('.', ',')} emb./pct'
              ' (${yInfo.packsBaked} assadas ÷ ${yInfo.bagsConsumed} pct${startTxt != null ? " desde $startTxt" : ""})',
              style: AppTextStyles.metricNumber(fontSize: 12.5, color: AppColors.metricVenda),
            )
          else
            Text(
              yInfo != null && yInfo.bagsConsumed > 0
                  ? '${yInfo.bagsConsumed} pct consumido(s) — aguardando fornadas para calcular.'
                  : 'Calculado automaticamente conforme pacotes fechados são abertos/reduzidos e assados.',
              style: AppTextStyles.bodySecondary.copyWith(fontSize: 11.5),
            ),
        ],
      ),
    );
  }

  Widget _freezerRowStepper(String label, int val, ValueChanged<int> onChanged) {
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
          Text(label, style: AppTextStyles.itemPrimary),
          AppThumbStepper(value: val, min: 0, label: label, onChanged: onChanged),
        ],
      ),
    );
  }

  /// Sheet dedicado para editar quantidade de um Consumível (lista somente leitura)
  Future<void> _showConsumableStockSheet(Consumable item) async {
    final step = item.name.toLowerCase().contains('celofane') ? 0.5 : 1.0;
    final qtyCtrl = TextEditingController(text: _fmtQty(item.sealedQty).replaceAll(',', '.'));

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) {
          final parsed = double.tryParse(qtyCtrl.text.replaceAll(',', '.'));
          final valid = parsed != null && parsed >= 0;

          void bump(double delta) {
            HapticFeedback.lightImpact();
            final cur = double.tryParse(qtyCtrl.text.replaceAll(',', '.')) ?? item.sealedQty;
            final next = (cur + delta).clamp(0.0, 99999.0);
            qtyCtrl.text = _fmtQty(next).replaceAll(',', '.');
            setS(() {});
          }

          return AppBottomSheetShell(
            title: item.name,
            subtitle: '${item.category} • Unidade: ${item.unitLabel}',
            trailing: IconButton(
              tooltip: 'Editar cadastro / EAN',
              onPressed: () {
                Navigator.pop(ctx);
                _showConsumableEditorSheet(existing: item);
              },
              icon: const Icon(Icons.edit_outlined, color: AppColors.info),
            ),
            footer: SizedBox(
              width: double.infinity,
              height: 48,
              child: FilledButton.icon(
                onPressed: valid
                    ? () async {
                        await ref.read(inventoryServiceProvider).setConsumableQty(item, parsed);
                        if (ctx.mounted) Navigator.pop(ctx);
                      }
                    : null,
                icon: const Icon(Icons.save_outlined),
                label: const Text('Salvar Quantidade'),
              ),
            ),
            child: Row(
              children: [
                IconButton.outlined(
                  onPressed: () => bump(-step),
                  icon: const Icon(Icons.remove),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: qtyCtrl,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    onChanged: (_) => setS(() {}),
                    decoration: InputDecoration(
                      labelText: 'Estoque fechado (${item.unitLabel}) *',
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
          );
        },
      ),
    );
  }

  Future<void> _showOpenPackagesSheet(Product product, List<OpenPackage> opens) async {
    final fmt = DateFormat('dd/MM/yyyy');
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => AppBottomSheetShell(
        title: 'Pacotes Abertos — ${product.name}',
        subtitle:
            'Cód. Pós-Aberto: ${product.postOpenCode ?? "A definir"} (${product.postOpenValidityDays}d inclusivo)',
        child: opens.isEmpty
            ? const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Text('Nenhum pacote aberto no momento.'),
              )
            : Column(
                mainAxisSize: MainAxisSize.min,
                children: opens.map((pkg) {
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
                    trailing: AppTonalButton(
                      label: 'Finalizar',
                      color: expired ? AppColors.danger : AppColors.success,
                      backgroundColor: expired ? AppColors.dangerSoft : AppColors.successSoft,
                      compact: true,
                      onPressed: () async {
                        HapticFeedback.lightImpact();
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
                }).toList(),
              ),
      ),
    );
  }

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

          return AppBottomSheetShell(
            title: existing == null ? 'Novo Produto da Padaria' : 'Editar Cadastro do Produto',
            footer: SizedBox(
              width: double.infinity,
              height: 48,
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
                              content: Text(existing == null ? 'Produto criado.' : 'Produto atualizado.'),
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
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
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
              ],
            ),
          );
        },
      ),
    );
  }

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
        : kConsumableCategories.last;
    int priorityTier = existing?.priorityTier ?? 2;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AppBottomSheetShell(
          title: existing == null ? 'Novo Consumível' : 'Editar Consumível',
          footer: SizedBox(
            width: double.infinity,
            height: 48,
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
                    }
                  : null,
              icon: const Icon(Icons.save_outlined),
              label: const Text('Salvar Consumível'),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: nameCtrl,
                onChanged: (_) => setS(() {}),
                decoration: const InputDecoration(
                  labelText: 'Nome *',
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
                        labelText: 'Unidade',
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
            ],
          ),
        ),
      ),
    );
  }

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
        builder: (ctx, setS) => AppBottomSheetShell(
          title: 'Abrir Consumível — ${item.name}',
          footer: SizedBox(
            width: double.infinity,
            height: 48,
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
            ],
          ),
        ),
      ),
    );
  }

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
        builder: (ctx, setS) => AppBottomSheetShell(
          title: existingLot == null
              ? (defaultAddToFreezer
                  ? 'Receber do CD — ${product.name}'
                  : 'Registrar Validade (DV) — ${product.name}')
              : 'Editar Lote DV — ${product.name}',
          footer: SizedBox(
            width: double.infinity,
            height: 48,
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
              },
              icon: const Icon(Icons.save_outlined),
              label: Text(existingLot == null ? 'Salvar Lote DV' : 'Atualizar Lote DV'),
            ),
          ),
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
                    child: Text('Pacotes neste lote:', style: AppTextStyles.itemPrimary),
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
                    'Desligue ao cadastrar DV de pacotes já contados na Reserva.',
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
            ],
          ),
        ),
      ),
    );
  }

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

          return AppBottomSheetShell(
            title: 'Conferir — ${product.name}',
            subtitle: 'Sistema: $prevTotal pct → Contado: $nextTotal pct (Dif.: $diffTxt)',
            trailing: AppStatusBadge(
              label: diffTxt,
              color: diffColor,
              backgroundColor: diffColor.withValues(alpha: 0.12),
            ),
            footer: SizedBox(
              width: double.infinity,
              height: 48,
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
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _freezerRowStepper('Freezer Padaria', pad, (v) => setS(() => pad = v)),
                const SizedBox(height: 8),
                _freezerRowStepper('Reserva Branco', bra, (v) => setS(() => bra = v)),
                const SizedBox(height: 8),
                _freezerRowStepper('Reserva Vidro', vid, (v) => setS(() => vid = v)),
                const SizedBox(height: 12),
                TextField(
                  controller: noteCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Observação da diferença (ex: assado à tarde, falta CD)',
                    border: OutlineInputBorder(),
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

  Future<void> _showAuditScheduleSheet() async {
    final current = ref.read(weeklyAuditScheduleProvider);
    int day = current.weekday;
    int hour = current.hour;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AppBottomSheetShell(
          title: 'Agendar Lembrete Semanal',
          footer: SizedBox(
            width: double.infinity,
            height: 48,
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
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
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
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _completeWeeklyAudit() async {
    await ref.read(inventoryAuditServiceProvider).completeWeeklyAuditSession();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Conferência Semanal marcada como concluída!'),
          backgroundColor: AppColors.success,
        ),
      );
    }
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

    final onConsumablesTab = _tabController.index == 1;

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
              // ABA 1: Produtos — Cards SOMENTE LEITURA (toque abre editor) + Abrir Pacote direto no card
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
                      SizedBox(
                        height: 38,
                        child: ListView(
                          scrollDirection: Axis.horizontal,
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppLayout.mobileHorizontalPadding,
                          ),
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
                        padding: const EdgeInsets.fromLTRB(
                          AppLayout.mobileHorizontalPadding,
                          4,
                          AppLayout.mobileHorizontalPadding,
                          4,
                        ),
                        child: Row(
                          children: [
                            const Text('Ordenar:', style: AppTextStyles.bodySecondary),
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
                                padding: const EdgeInsets.fromLTRB(
                                  AppLayout.mobileHorizontalPadding,
                                  0,
                                  AppLayout.mobileHorizontalPadding,
                                  24,
                                ),
                                itemCount: filtered.length,
                                separatorBuilder: (_, _) => const SizedBox(height: 8),
                                itemBuilder: (_, index) {
                                  final prod = filtered[index];
                                  final opens = openByProd[prod.id] ?? [];
                                  final prodReceipts = receiptsByProd[prod.id] ?? [];
                                  final yInfo = yieldMap[prod.id];
                                  final closedTotal = prod.qtyPadariaFechados +
                                      prod.qtyReservaBranco +
                                      prod.qtyReservaVidro;
                                  final inStock = !prod.isOutOfStock && (closedTotal > 0 || opens.isNotEmpty);

                                  return Card(
                                    color: inStock ? AppColors.surface : AppColors.surfaceSubtle,
                                    child: InkWell(
                                      borderRadius: BorderRadius.circular(12),
                                      onTap: () => _showProductStockEditSheet(
                                        product: prod,
                                        opens: opens,
                                        receipts: prodReceipts,
                                        yieldInfo: yInfo,
                                      ),
                                      child: Padding(
                                        padding: const EdgeInsets.all(12),
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              children: [
                                                AppCodeChip(code: prod.scaleCode, fontSize: 11),
                                                const SizedBox(width: 6),
                                                Expanded(
                                                  child: Text(
                                                    prod.name,
                                                    style: AppTextStyles.itemPrimary.copyWith(
                                                      fontSize: 13.5,
                                                      color: prod.isOutOfStock
                                                          ? AppColors.textMuted
                                                          : AppColors.textPrimary,
                                                    ),
                                                    overflow: TextOverflow.ellipsis,
                                                  ),
                                                ),
                                                const Icon(Icons.chevron_right, size: 19, color: AppColors.textMuted),
                                              ],
                                            ),
                                            const SizedBox(height: 3),
                                            Text(
                                              '${prod.brand} • Fechados: $closedTotal pct (P:${prod.qtyPadariaFechados} • B:${prod.qtyReservaBranco} • V:${prod.qtyReservaVidro})',
                                              style: AppTextStyles.bodySecondary.copyWith(fontSize: 11.5),
                                            ),
                                            const SizedBox(height: 8),
                                            Wrap(
                                              spacing: 6,
                                              runSpacing: 6,
                                              crossAxisAlignment: WrapCrossAlignment.center,
                                              children: [
                                                AppTonalButton(
                                                  label: 'Abrir Pacote',
                                                  icon: Icons.open_in_new,
                                                  color: AppColors.diaRed,
                                                  backgroundColor: AppColors.diaRedSoft,
                                                  compact: true,
                                                  onPressed: closedTotal > 0
                                                      ? () => _handleStrictOpenPackage(prod, prodReceipts)
                                                      : null,
                                                ),
                                                if (opens.isNotEmpty)
                                                  InkWell(
                                                    onTap: () => _showOpenPackagesSheet(prod, opens),
                                                    borderRadius: BorderRadius.circular(16),
                                                    child: AppStatusBadge(
                                                      label:
                                                          '${opens.length} ab. • ${shortFmt.format(opens.first.expiresAt)}',
                                                      color: opens.first.expiresAt.isBefore(DateTime.now())
                                                          ? AppColors.danger
                                                          : AppColors.info,
                                                      backgroundColor:
                                                          opens.first.expiresAt.isBefore(DateTime.now())
                                                              ? AppColors.dangerSoft
                                                              : AppColors.infoSoft,
                                                      fontSize: 10.5,
                                                    ),
                                                  ),
                                                if (yInfo != null &&
                                                    yInfo.bagsConsumed > 0 &&
                                                    yInfo.packsPerBag != null)
                                                  AppStatusBadge(
                                                    label:
                                                        'Rend. ${yInfo.packsPerBag!.toStringAsFixed(1).replaceAll('.', ',')} emb/pct',
                                                    color: AppColors.metricVenda,
                                                    backgroundColor: AppColors.metricVendaSoft,
                                                    fontSize: 10.5,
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
                                    ),
                                  );
                                },
                              ),
                      ),
                    ],
                  );
                },
              ),

              // ABA 2: Consumíveis — Cards somente leitura (toque edita quantidade) + Abrir no card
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
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppLayout.mobileHorizontalPadding,
                            vertical: 6,
                          ),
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
                          padding: const EdgeInsets.fromLTRB(
                            AppLayout.mobileHorizontalPadding,
                            4,
                            AppLayout.mobileHorizontalPadding,
                            24,
                          ),
                          itemCount: filtered.length,
                          separatorBuilder: (_, _) => const SizedBox(height: 8),
                          itemBuilder: (_, index) {
                            final c = filtered[index];
                            final lastOpen = latestOpenByConsumable[c.id];

                            return Card(
                              child: InkWell(
                                borderRadius: BorderRadius.circular(12),
                                onTap: () => _showConsumableStockSheet(c),
                                child: Padding(
                                  padding: const EdgeInsets.all(12),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(c.name, style: AppTextStyles.itemPrimary.copyWith(fontSize: 13.5)),
                                            const SizedBox(height: 2),
                                            Text(
                                              '${c.category} • P${c.priorityTier}'
                                              '${lastOpen != null ? " • Últ. aberto: ${shortFmt.format(lastOpen.openedAt)}" : ""}',
                                              style: AppTextStyles.bodySecondary.copyWith(fontSize: 11.5),
                                            ),
                                            const SizedBox(height: 6),
                                            AppStatusBadge(
                                              label: '${_fmtQty(c.sealedQty)} ${c.unitLabel}',
                                              color: c.sealedQty > 0
                                                  ? AppColors.metricVenda
                                                  : AppColors.textMuted,
                                              backgroundColor: c.sealedQty > 0
                                                  ? AppColors.metricVendaSoft
                                                  : AppColors.surfaceSubtle,
                                              fontSize: 11,
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      AppTonalButton(
                                        label: 'Abrir',
                                        icon: Icons.lock_open_outlined,
                                        color: AppColors.diaRed,
                                        backgroundColor: AppColors.diaRedSoft,
                                        compact: true,
                                        onPressed: () => _showLogConsumableOpenSheet(c),
                                      ),
                                      const SizedBox(width: 4),
                                      const Icon(Icons.chevron_right, size: 19, color: AppColors.textMuted),
                                    ],
                                  ),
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

              // ABA 3: Conferência Semanal (mantém contagem rápida)
              ListView(
                padding: const EdgeInsets.fromLTRB(
                  AppLayout.mobileHorizontalPadding,
                  12,
                  AppLayout.mobileHorizontalPadding,
                  24,
                ),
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
                                child: Text('Conferência Semanal', style: AppTextStyles.sectionTitle),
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
                            style: AppTextStyles.bodySecondary,
                          ),
                          const SizedBox(height: 10),
                          SizedBox(
                            width: double.infinity,
                            child: FilledButton.icon(
                              onPressed: _completeWeeklyAudit,
                              icon: const Icon(Icons.check_circle_outline, size: 18),
                              label: const Text('Concluir Conferência Semanal'),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text('CONFERIR PRODUTOS (REGISTRA DIFERENÇAS)', style: AppTextStyles.microHeader),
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
                          style: AppTextStyles.itemPrimary.copyWith(fontSize: 13),
                        ),
                        subtitle: Text(
                          '${prod.brand} • Sistema: $total pct (P:${prod.qtyPadariaFechados} B:${prod.qtyReservaBranco} V:${prod.qtyReservaVidro})',
                          style: AppTextStyles.bodySecondary.copyWith(fontSize: 11.5),
                        ),
                        trailing: AppTonalButton(
                          label: 'Contar',
                          color: AppColors.info,
                          backgroundColor: AppColors.infoSoft,
                          compact: true,
                          onPressed: () => _showAuditProductSheet(prod),
                        ),
                      ),
                    );
                  }),
                  const SizedBox(height: 14),
                  Text('HISTÓRICO DE DIVERGÊNCIAS (${audits.length})', style: AppTextStyles.microHeader),
                  const SizedBox(height: 6),
                  if (audits.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 12),
                      child: Text('Nenhuma divergência registrada ainda.', style: AppTextStyles.bodySecondary),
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
                          title: Text(a.itemName, style: AppTextStyles.itemPrimary.copyWith(fontSize: 13)),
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
}