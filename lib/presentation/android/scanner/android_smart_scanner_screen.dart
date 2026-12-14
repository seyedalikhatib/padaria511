import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/database/app_database.dart';
import '../../../data/database/database_provider.dart';
import '../../../domain/services/industrial_bread_service.dart';
import '../../../domain/services/inventory_audit_service.dart';
import '../../../domain/services/inventory_service.dart';
import '../../../domain/services/production_service.dart';
import '../../shared/ui_kit.dart';
import '../../shared/weekday_guardrail_banner.dart';

class AndroidSmartScannerScreen extends ConsumerStatefulWidget {
  final bool pickerOnly;

  const AndroidSmartScannerScreen({
    super.key,
    this.pickerOnly = false,
  });

  @override
  ConsumerState<AndroidSmartScannerScreen> createState() => _AndroidSmartScannerScreenState();
}

class _AndroidSmartScannerScreenState extends ConsumerState<AndroidSmartScannerScreen> {
  final MobileScannerController _controller = MobileScannerController(
    detectionSpeed: DetectionSpeed.normal,
  );
  bool _handling = false;
  bool _torchOn = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// Reconhece etiqueta Pós-Aberto da balança DIA: 13 dígitos começando com '2' + código zero-padded (6 dígitos) + peso (5 dígitos) + DV
  (Product product, String weightLabel)? _matchPostOpenScaleLabel(
    String raw,
    List<Product> activeProducts,
  ) {
    if (raw.length != 13 || !raw.startsWith('2')) return null;
    final codeChunk = raw.substring(1, 7);
    final strippedCode = int.tryParse(codeChunk)?.toString() ?? codeChunk;
    final grams = int.tryParse(raw.substring(7, 12));
    final weightTxt = (grams != null && grams > 0)
        ? '${(grams / 1000.0).toStringAsFixed(3).replaceAll('.', ',')} kg'
        : '';

    for (final p in activeProducts) {
      final po = p.postOpenCode?.trim();
      if (po == null || po.isEmpty) continue;
      final poNorm = int.tryParse(po)?.toString() ?? po;
      if (poNorm == strippedCode && codeChunk.endsWith(po.padLeft(po.length, '0'))) {
        return (p, weightTxt);
      }
    }
    return null;
  }

  Future<void> _onBarcodeDetected(BarcodeCapture capture) async {
    if (_handling) return;
    final raw = capture.barcodes
        .map((b) => b.rawValue?.trim() ?? '')
        .firstWhere((v) => v.isNotEmpty, orElse: () => '');
    if (raw.isEmpty) return;

    _handling = true;
    HapticFeedback.mediumImpact();

    try {
      if (widget.pickerOnly) {
        if (mounted) Navigator.of(context).pop<String>(raw);
        return;
      }

      final db = ref.read(appDatabaseProvider);
      final allProducts = await db.select(db.products).get();
      final activeProducts = allProducts.where((p) => p.isActive).toList();
      final allIndCat = await db.select(db.industrialCatalog).get();
      final activeIndCat = allIndCat.where((c) => c.isActive).toList();
      final allConsumables = await db.select(db.consumables).get();

      // 1. Catálogo Industrial (EAN-13)
      IndustrialCatalogItem? matchedInd;
      for (final c in activeIndCat) {
        if (c.barcode.trim() == raw) {
          matchedInd = c;
          break;
        }
      }
      if (matchedInd != null) {
        await _showMatchedIndustrialSheet(matchedInd);
        return;
      }

      // 2. Consumíveis (EAN-13)
      Consumable? matchedCons;
      for (final c in allConsumables) {
        if (c.barcode != null && c.barcode!.trim() == raw) {
          matchedCons = c;
          break;
        }
      }
      if (matchedCons != null) {
        await _showMatchedConsumableSheet(matchedCons);
        return;
      }

      // 3. Etiqueta Pós-Aberto da Balança DIA
      final postOpenMatch = _matchPostOpenScaleLabel(raw, activeProducts);
      if (postOpenMatch != null) {
        await _showMatchedPostOpenSheet(postOpenMatch.$1, postOpenMatch.$2);
        return;
      }

      // 4. Produtos Assados (EAN-13, etiqueta de balança 2... ou scaleCode)
      Product? matchedBaked;
      for (final p in activeProducts) {
        if (p.barcode != null && p.barcode!.trim() == raw) {
          matchedBaked = p;
          break;
        }
      }
      if (matchedBaked == null) {
        for (final p in activeProducts) {
          if (p.scaleCode.isNotEmpty &&
              (raw == p.scaleCode ||
                  (raw.length == 13 && raw.startsWith('2') && raw.substring(1, 8).contains(p.scaleCode)))) {
            matchedBaked = p;
            break;
          }
        }
      }
      if (matchedBaked != null) {
        await _showMatchedBakedSheet(matchedBaked);
        return;
      }

      // 5. Código não encontrado -> Vincular ou Criar
      await _showUnknownBarcodeSheet(
        barcode: raw,
        bakedProducts: activeProducts,
        industrialCatalog: activeIndCat,
        consumables: allConsumables,
      );
    } finally {
      await Future.delayed(const Duration(milliseconds: 500));
      if (mounted) _handling = false;
    }
  }

  /// Consumível reconhecido por EAN-13
  Future<void> _showMatchedConsumableSheet(Consumable item) async {
    final amountCtrl = TextEditingController(text: '1 ${item.unitLabel}');
    bool decrementSealed = item.sealedQty >= 1.0;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AppBottomSheetShell(
          title: item.name,
          subtitle:
              'EAN: ${item.barcode ?? "-"} • Fechados: ${item.sealedQty == item.sealedQty.roundToDouble() ? item.sealedQty.toInt() : item.sealedQty} ${item.unitLabel}',
          trailing: AppStatusBadge(
            label: item.category,
            color: AppColors.info,
            backgroundColor: AppColors.infoSoft,
            fontSize: 10.5,
          ),
          footer: Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 46,
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      await ref.read(inventoryServiceProvider).adjustConsumableQty(item, 1.0);
                      if (ctx.mounted) Navigator.pop(ctx);
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('+1 ${item.unitLabel} adicionado a ${item.name}.'),
                            backgroundColor: AppColors.success,
                          ),
                        );
                      }
                    },
                    icon: const Icon(Icons.add, size: 17),
                    label: const Text('+1 Fechado'),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: SizedBox(
                  height: 46,
                  child: FilledButton.icon(
                    onPressed: () async {
                      await ref.read(inventoryServiceProvider).logConsumableOpen(
                            item,
                            contentAmount: amountCtrl.text,
                            decrementSealed: decrementSealed,
                          );
                      if (ctx.mounted) Navigator.pop(ctx);
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Abertura registrada: ${item.name} (${amountCtrl.text.trim()}).'),
                            backgroundColor: AppColors.success,
                          ),
                        );
                      }
                    },
                    icon: const Icon(Icons.lock_open_outlined, size: 17),
                    label: const Text('Abrir Agora'),
                  ),
                ),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: amountCtrl,
                decoration: const InputDecoration(
                  labelText: 'Conteúdo / Volume aberto (ex: 1 L, 5 L)',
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

  /// Fluxo estrito de Abrir Pacote (Padaria > 0 baixa direto; Padaria == 0 pergunta somente de qual Reserva)
  Future<void> _triggerStrictOpenPackage(Product product) async {
    final invService = ref.read(inventoryServiceProvider);

    if (product.qtyPadariaFechados > 0) {
      final token = await invService.openPackageWithUndo(product, sourceFreezer: 'padaria');
      if (token != null && mounted) {
        showUndoSnackBar(
          context,
          message: 'Pacote aberto de ${product.name} (-1 Freezer Padaria).',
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
              '${product.name} está zerado nos 3 freezers. Atualize o estoque no Inventário primeiro.',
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
      builder: (dCtx) => StatefulBuilder(
        builder: (dCtx, setD) => AlertDialog(
          title: const Text('De qual freezer você pegou o pacote?'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Freezer Padaria está zerado para ${product.name}. Escolha a reserva:',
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
          actions: [
            TextButton(onPressed: () => Navigator.pop(dCtx), child: const Text('Cancelar')),
            FilledButton(
              onPressed: () => Navigator.pop(dCtx, selectedFreezer),
              child: const Text('Confirmar'),
            ),
          ],
        ),
      ),
    );

    if (confirmed == null || !mounted) return;
    final token = await invService.openPackageWithUndo(product, sourceFreezer: confirmed);
    if (token != null && mounted) {
      final fName = confirmed == 'branco' ? 'Reserva Branco' : 'Reserva Vidro';
      showUndoSnackBar(
        context,
        message: 'Pacote aberto de ${product.name} (-1 $fName).',
        undoConfirmedMessage: 'Abertura de ${product.name} desfeita.',
        backgroundColor: AppColors.success,
        onUndo: () => invService.undoOpenPackage(token),
      );
    }
  }

  /// Etiqueta Pós-Aberto da balança DIA reconhecida
  Future<void> _showMatchedPostOpenSheet(Product product, String weightLabel) async {
    final activeOpens = (ref.read(activeOpenPackagesStreamProvider).valueOrNull ?? [])
        .where((o) => o.productId == product.id)
        .toList();
    final fmt = DateFormat('dd/MM/yyyy');

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => AppBottomSheetShell(
        title: '${product.scaleCode} | ${product.name}',
        subtitle:
            '${product.brand} • Padaria: ${product.qtyPadariaFechados} • Branco: ${product.qtyReservaBranco} • Vidro: ${product.qtyReservaVidro}',
        trailing: AppStatusBadge(
          label: 'Pós-Aberto ${product.postOpenCode ?? "-"}${weightLabel.isNotEmpty ? " • $weightLabel" : ""}',
          color: AppColors.warning,
          backgroundColor: AppColors.warningSoft,
          fontSize: 10,
        ),
        footer: Row(
          children: [
            Expanded(
              child: SizedBox(
                height: 46,
                child: FilledButton.icon(
                  onPressed: () async {
                    Navigator.pop(ctx);
                    await _triggerStrictOpenPackage(product);
                  },
                  icon: const Icon(Icons.open_in_new, size: 17),
                  label: const Text('Abrir Pacote'),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: SizedBox(
                height: 46,
                child: OutlinedButton.icon(
                  onPressed: () {
                    Navigator.pop(ctx);
                    _showMatchedBakedSheet(product);
                  },
                  icon: const Icon(Icons.local_fire_department_outlined, size: 17),
                  label: const Text('Fornada / Perda'),
                ),
              ),
            ),
          ],
        ),
        child: activeOpens.isNotEmpty
            ? Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.surfaceSubtle,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Aberto em ${fmt.format(activeOpens.first.openedAt)} • Vence ${fmt.format(activeOpens.first.expiresAt)}',
                        style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                      ),
                    ),
                    AppTonalButton(
                      label: 'Finalizar',
                      color: AppColors.success,
                      backgroundColor: AppColors.successSoft,
                      compact: true,
                      onPressed: () async {
                        final pkgId = activeOpens.first.id;
                        await ref.read(inventoryServiceProvider).finishOpenPackage(pkgId);
                        if (ctx.mounted) Navigator.pop(ctx);
                        if (mounted) {
                          showUndoSnackBar(
                            context,
                            message: 'Pacote aberto de ${product.name} finalizado.',
                            undoConfirmedMessage: 'Pacote aberto restaurado.',
                            onUndo: () =>
                                ref.read(inventoryServiceProvider).reopenFinishedPackage(pkgId),
                          );
                        }
                      },
                    ),
                  ],
                ),
              )
            : const Text(
                'Nenhum pacote aberto ativo no momento para este produto.',
                style: AppTextStyles.bodySecondary,
              ),
      ),
    );
  }

  /// Pão Industrial reconhecido por EAN-13 (v3.0: Receber Caminhão | Contar Lote Ativo | Pré-App | Perda Ind.)
  Future<void> _showMatchedIndustrialSheet(IndustrialCatalogItem item) async {
    final allBreads = ref.read(industrialBreadsStreamProvider).valueOrNull ?? [];
    final shelfLots = allBreads.where((b) {
      if (isIndustrialBatchClosed(b.status)) return false;
      final sameCat = b.catalogId != null && b.catalogId == item.id;
      final sameName = b.brand.toUpperCase() == item.brand.toUpperCase() &&
          b.name.toLowerCase() == item.name.toLowerCase();
      return sameCat || sameName;
    }).toList();

    // 0 = Receber Caminhão, 1 = Contar Prateleira (lote existente), 2 = Pré-App, 3 = Perda Ind.
    int actionMode = shelfLots.isNotEmpty ? 1 : 0;
    IndustrialBread? selectedLot = shelfLots.isNotEmpty ? shelfLots.first : null;
    DateTime receiptDate = DateTime.now();
    int qty = actionMode == 1 ? (selectedLot?.quantity ?? 1) : 10;
    DateTime dv = DateTime.now().add(const Duration(days: 20));
    String cause = kIndustrialCauseVencido;
    final fmt = DateFormat('dd/MM/yyyy');

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) {
          final todayIso = formatIsoDate(DateTime.now());
          final yesterdayIso = formatIsoDate(DateTime.now().subtract(const Duration(days: 1)));
          final recIso = formatIsoDate(receiptDate);

          final isCheckInRecebimento =
              selectedLot != null && selectedLot!.batchOrigin == kIndustrialOriginRecebimento;
          final maxCheckIn = isCheckInRecebimento
              ? (selectedLot!.receivedQty ?? selectedLot!.initialQty ?? selectedLot!.quantity)
              : 9999;

          final ctaLabel = switch (actionMode) {
            0 => 'Confirmar Recebimento (Caminhão)',
            1 => qty == 0 ? 'Encerrar (100% Vendido)' : 'Salvar Contagem na Prateleira',
            2 => 'Salvar Estoque Pré-App',
            _ => 'Confirmar Perda Ind.',
          };

          return AppBottomSheetShell(
            title: item.name,
            subtitle: '${item.brand} • EAN: ${item.barcode}',
            trailing: const AppStatusBadge(
              label: 'INDUSTRIAL',
              color: AppColors.diaRed,
              backgroundColor: AppColors.diaRedSoft,
              fontSize: 10,
            ),
            footer: SizedBox(
              width: double.infinity,
              height: 48,
              child: FilledButton(
                onPressed: (actionMode != 1 || selectedLot != null)
                    ? () async {
                        final service = ref.read(industrialBreadServiceProvider);
                        if (actionMode == 0) {
                          await service.receiveTruckDelivery(
                            receivedDateIso: formatIsoDate(receiptDate),
                            items: [
                              TruckDeliveryItemInput(
                                catalogItem: item,
                                barcode: item.barcode,
                                name: item.name,
                                brand: item.brand,
                                quantity: qty.clamp(1, 9999),
                                expiryDateIso: formatIsoDate(dv),
                              ),
                            ],
                          );
                          if (ctx.mounted) Navigator.pop(ctx);
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  'Caminhão: +$qty un. de ${item.name} (DV ${fmt.format(dv)}).',
                                ),
                                backgroundColor: AppColors.success,
                              ),
                            );
                          }
                        } else if (actionMode == 1 && selectedLot != null) {
                          final prev = selectedLot!;
                          await service.recordShelfCheckIn(
                            batch: prev,
                            countedQty: qty.clamp(0, maxCheckIn),
                          );
                          if (ctx.mounted) Navigator.pop(ctx);
                          if (mounted) {
                            showUndoSnackBar(
                              context,
                              message: qty == 0
                                  ? '${item.name}: 0 restantes — encerrado como Vendido!'
                                  : isCheckInRecebimento
                                      ? '${item.name}: $qty na prateleira (${(maxCheckIn - qty).clamp(0, maxCheckIn)} vendidos).'
                                      : '${item.name}: contagem atualizada para $qty un.',
                              undoConfirmedMessage: 'Contagem desfeita.',
                              onUndo: () => service.restoreBatchSnapshot(prev),
                            );
                          }
                        } else if (actionMode == 2) {
                          await service.registerInitialShelfBatch(
                            catalogItem: item,
                            barcode: item.barcode,
                            name: item.name,
                            brand: item.brand,
                            quantity: qty.clamp(1, 9999),
                            expiryDateIso: formatIsoDate(dv),
                          );
                          if (ctx.mounted) Navigator.pop(ctx);
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('Pré-App salvo: $qty un. de ${item.name} (DV ${fmt.format(dv)}).'),
                                backgroundColor: AppColors.success,
                              ),
                            );
                          }
                        } else {
                          await service.logIndustrialPerda(
                            catalogItem: item,
                            quantity: qty.clamp(1, 9999),
                            cause: cause,
                          );
                          if (ctx.mounted) Navigator.pop(ctx);
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('Perda Ind. registrada: -$qty un. de ${item.name}.'),
                                backgroundColor: AppColors.warning,
                              ),
                            );
                          }
                        }
                      }
                    : null,
                child: Text(ctaLabel),
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    ChoiceChip(
                      visualDensity: VisualDensity.compact,
                      label: const Text('Receber Caminhão', style: TextStyle(fontSize: 12)),
                      selected: actionMode == 0,
                      onSelected: (_) => setS(() {
                        actionMode = 0;
                        qty = 10;
                      }),
                    ),
                    if (shelfLots.isNotEmpty)
                      ChoiceChip(
                        visualDensity: VisualDensity.compact,
                        label: const Text('Contar Prateleira', style: TextStyle(fontSize: 12)),
                        selected: actionMode == 1,
                        onSelected: (_) => setS(() {
                          actionMode = 1;
                          selectedLot ??= shelfLots.first;
                          qty = selectedLot!.quantity;
                        }),
                      ),
                    ChoiceChip(
                      visualDensity: VisualDensity.compact,
                      label: const Text('Pré-App', style: TextStyle(fontSize: 12)),
                      selected: actionMode == 2,
                      onSelected: (_) => setS(() {
                        actionMode = 2;
                        qty = 1;
                      }),
                    ),
                    ChoiceChip(
                      visualDensity: VisualDensity.compact,
                      label: const Text('Perda Ind.', style: TextStyle(fontSize: 12)),
                      selected: actionMode == 3,
                      onSelected: (_) => setS(() {
                        actionMode = 3;
                        qty = 1;
                      }),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                if (actionMode == 0) ...[
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      const Text('Chegada:', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                      ChoiceChip(
                        visualDensity: VisualDensity.compact,
                        label: const Text('Hoje', style: TextStyle(fontSize: 11.5)),
                        selected: recIso == todayIso,
                        onSelected: (_) => setS(() => receiptDate = DateTime.now()),
                      ),
                      ChoiceChip(
                        visualDensity: VisualDensity.compact,
                        label: const Text('Ontem', style: TextStyle(fontSize: 11.5)),
                        selected: recIso == yesterdayIso,
                        onSelected: (_) => setS(
                          () => receiptDate = DateTime.now().subtract(const Duration(days: 1)),
                        ),
                      ),
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(visualDensity: VisualDensity.compact),
                        onPressed: () async {
                          final picked = await showDatePicker(
                            context: ctx,
                            initialDate: receiptDate,
                            firstDate: DateTime.now().subtract(const Duration(days: 30)),
                            lastDate: DateTime.now(),
                            locale: const Locale('pt', 'BR'),
                          );
                          if (picked != null) setS(() => receiptDate = picked);
                        },
                        icon: const Icon(Icons.calendar_today, size: 14),
                        label: Text(fmt.format(receiptDate), style: const TextStyle(fontSize: 11.5)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                ],

                if (actionMode == 1 && shelfLots.isNotEmpty) ...[
                  const Text('Selecione o lote na prateleira:', style: AppTextStyles.microHeader),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: shelfLots.map((lot) {
                      final isSel = selectedLot?.id == lot.id;
                      return ChoiceChip(
                        visualDensity: VisualDensity.compact,
                        label: Text(
                          'DV ${fmt.format(parseIsoDate(lot.expiryDate))} (${lot.quantity} un.)',
                          style: const TextStyle(fontSize: 11.5),
                        ),
                        selected: isSel,
                        onSelected: (_) => setS(() {
                          selectedLot = lot;
                          qty = lot.quantity;
                        }),
                      );
                    }).toList(),
                  ),
                  if (isCheckInRecebimento) ...[
                    const SizedBox(height: 10),
                    Text(
                      'Recebido: $maxCheckIn un. • Vendido até hoje: ${(maxCheckIn - qty).clamp(0, maxCheckIn)} un.',
                      style: AppTextStyles.metricNumber(fontSize: 12.5, color: AppColors.metricVenda),
                    ),
                  ],
                  const SizedBox(height: 10),
                ],

                if (actionMode == 0 || actionMode == 2) ...[
                  Row(
                    children: [
                      Expanded(
                        child: Text('DV: ${fmt.format(dv)}', style: AppTextStyles.itemPrimary),
                      ),
                      OutlinedButton.icon(
                        onPressed: () async {
                          final picked = await showDatePicker(
                            context: ctx,
                            initialDate: dv,
                            firstDate: DateTime.now().subtract(const Duration(days: 15)),
                            lastDate: DateTime.now().add(const Duration(days: 365)),
                            locale: const Locale('pt', 'BR'),
                          );
                          if (picked != null) setS(() => dv = picked);
                        },
                        icon: const Icon(Icons.calendar_today, size: 16),
                        label: const Text('Escolher DV'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                ],

                if (actionMode == 3) ...[
                  InputDecorator(
                    decoration: const InputDecoration(
                      labelText: 'Causa da Perda Ind.',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: cause,
                        isExpanded: true,
                        items: kIndustrialPerdaCauses
                            .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setS(() => cause = v);
                        },
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                ],

                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: Text(
                        actionMode == 0
                            ? 'Qtd Recebida:'
                            : actionMode == 1
                                ? 'Qtd Prateleira:'
                                : 'Quantidade:',
                        style: AppTextStyles.itemPrimary,
                      ),
                    ),
                    AppThumbStepper(
                      value: qty.clamp(actionMode == 1 ? 0 : 1, actionMode == 1 ? maxCheckIn : 9999),
                      min: actionMode == 1 ? 0 : 1,
                      max: actionMode == 1 ? maxCheckIn : 9999,
                      showQuickChips: actionMode != 1,
                      onChanged: (v) => setS(() => qty = v),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _showMatchedBakedSheet(Product product) async {
    final isPF = isPaoFrancesProduct(product);
    int qty = 1;
    int bandejas = isPF ? 1 : 0;
    int unitsPerPack = isPF ? 3 : product.unitsPerPack;
    bool isPerda = false;
    String promoType = kPromoNormal;
    String cause = kCauseVencida;
    final today = DateTime.now();

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AppBottomSheetShell(
          title: '${product.scaleCode} | ${product.name}',
          subtitle: 'Padaria Fp • ${product.brand}',
          footer: SizedBox(
            width: double.infinity,
            height: 48,
            child: FilledButton(
              onPressed: () async {
                final prodSvc = ref.read(productionServiceProvider);
                final todayIso = formatIsoDate(today);
                if (!isPerda) {
                  await prodSvc.logFornada(
                    product: product,
                    retailPacksQty: qty,
                    bandejasQty: isPF ? bandejas : 0,
                    unitsPerPack: isPF ? unitsPerPack : null,
                    entryDateIso: todayIso,
                    promoType: promoType,
                  );
                } else {
                  final shelfDays = (product.shelfLifeHours / 24).round().clamp(1, 7);
                  final origin = cause == kCauseVencida
                      ? formatIsoDate(today.subtract(Duration(days: shelfDays)))
                      : todayIso;
                  await prodSvc.logPerda(
                    product: product,
                    originDateIso: origin,
                    loggedDateIso: todayIso,
                    causeDateIso: todayIso,
                    retailPacksQty: qty,
                    unitsPerPack: isPF ? unitsPerPack : null,
                    cause: cause,
                  );
                }
                if (ctx.mounted) Navigator.pop(ctx);
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(!isPerda
                          ? 'Fornada: $qty pct de ${product.name}.'
                          : 'Perda: -$qty pct de ${product.name}.'),
                      backgroundColor: !isPerda ? AppColors.success : AppColors.warning,
                    ),
                  );
                }
              },
              child: Text(!isPerda ? 'Registrar Fornada' : 'Confirmar Perda'),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (!isPerda)
                WeekdayGuardrailBanner(
                  product: product,
                  entryDate: today,
                  typedPacks: qty,
                ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                children: [
                  ChoiceChip(
                    label: const Text('Lançar Fornada'),
                    selected: !isPerda,
                    onSelected: (_) => setS(() => isPerda = false),
                  ),
                  ChoiceChip(
                    label: const Text('Lançar Perda'),
                    selected: isPerda,
                    onSelected: (_) => setS(() => isPerda = true),
                  ),
                ],
              ),
              if (isPF) ...[
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  children: kPaoFrancesPackOptions.map((opt) {
                    return ChoiceChip(
                      label: Text('$opt un./emb.'),
                      selected: unitsPerPack == opt,
                      onSelected: (_) => setS(() => unitsPerPack = opt),
                    );
                  }).toList(),
                ),
              ],
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 10),
                    child: Text('Pacotes:', style: AppTextStyles.itemPrimary),
                  ),
                  AppThumbStepper(
                    value: qty,
                    min: 1,
                    showQuickChips: true,
                    onChanged: (v) => setS(() => qty = v),
                  ),
                ],
              ),
              if (!isPerda && isPF) ...[
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Bandejas (máx. 4):', style: AppTextStyles.itemPrimary),
                    AppThumbStepper(
                      value: bandejas,
                      min: 0,
                      max: 4,
                      onChanged: (v) => setS(() => bandejas = v),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 12),
              if (!isPerda)
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: kPromoLabels.entries.map((e) {
                    return ChoiceChip(
                      visualDensity: VisualDensity.compact,
                      label: Text(e.value, style: const TextStyle(fontSize: 12)),
                      selected: promoType == e.key,
                      onSelected: (_) => setS(() => promoType = e.key),
                    );
                  }).toList(),
                )
              else
                InputDecorator(
                  decoration: const InputDecoration(
                    labelText: 'Causa da Perda',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: cause,
                      isExpanded: true,
                      items: kPerdaCauses.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
                      onChanged: (v) {
                        if (v != null) setS(() => cause = v);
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

  /// Código desconhecido: Vincular a existente OU Criar novo
  Future<void> _showUnknownBarcodeSheet({
    required String barcode,
    required List<Product> bakedProducts,
    required List<IndustrialCatalogItem> industrialCatalog,
    required List<Consumable> consumables,
  }) async {
    int mode = 0; // 0 = Vincular Existente, 1 = Criar Novo
    String targetType = 'industrial'; // 'industrial' | 'baked' | 'consumable'
    String? selectedIndId = industrialCatalog.isNotEmpty ? industrialCatalog.first.id : null;
    String? selectedBakedId = bakedProducts.isNotEmpty ? bakedProducts.first.id : null;
    String? selectedConsId = consumables.isNotEmpty ? consumables.first.id : null;

    final brandCtrl = TextEditingController();
    final nameCtrl = TextEditingController();
    final scaleCtrl = TextEditingController();
    final unitCtrl = TextEditingController(text: 'frasco');
    String category = kProductCategories.first;
    String consCategory = kConsumableCategories.last;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) {
          final canLink = switch (targetType) {
            'industrial' => selectedIndId != null,
            'baked' => selectedBakedId != null,
            _ => selectedConsId != null,
          };
          final canCreate = switch (targetType) {
            'industrial' => brandCtrl.text.trim().isNotEmpty && nameCtrl.text.trim().isNotEmpty,
            'baked' => scaleCtrl.text.trim().isNotEmpty &&
                brandCtrl.text.trim().isNotEmpty &&
                nameCtrl.text.trim().isNotEmpty,
            _ => nameCtrl.text.trim().isNotEmpty,
          };

          return AppBottomSheetShell(
            title: 'Código de Barras Não Cadastrado',
            subtitle: 'EAN: $barcode',
            footer: SizedBox(
              width: double.infinity,
              height: 48,
              child: mode == 0
                  ? FilledButton.icon(
                      onPressed: canLink
                          ? () async {
                              if (targetType == 'industrial') {
                                await ref
                                    .read(industrialBreadServiceProvider)
                                    .linkBarcodeToCatalogItem(selectedIndId!, barcode);
                                final linked = industrialCatalog.firstWhere((c) => c.id == selectedIndId);
                                if (ctx.mounted) Navigator.pop(ctx);
                                if (mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text('EAN $barcode vinculado a ${linked.name}!'),
                                      backgroundColor: AppColors.success,
                                    ),
                                  );
                                }
                              } else if (targetType == 'baked') {
                                await ref
                                    .read(inventoryAuditServiceProvider)
                                    .linkBarcodeToBakedProduct(selectedBakedId!, barcode);
                                final linked = bakedProducts.firstWhere((p) => p.id == selectedBakedId);
                                if (ctx.mounted) Navigator.pop(ctx);
                                if (mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text('EAN $barcode vinculado a ${linked.name}!'),
                                      backgroundColor: AppColors.success,
                                    ),
                                  );
                                }
                              } else {
                                await ref
                                    .read(inventoryServiceProvider)
                                    .linkBarcodeToConsumable(selectedConsId!, barcode);
                                final linked = consumables.firstWhere((c) => c.id == selectedConsId);
                                if (ctx.mounted) Navigator.pop(ctx);
                                if (mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text('EAN $barcode vinculado a ${linked.name}!'),
                                      backgroundColor: AppColors.success,
                                    ),
                                  );
                                }
                              }
                            }
                          : null,
                      icon: const Icon(Icons.link),
                      label: const Text('Vincular Código de Barras'),
                    )
                  : FilledButton.icon(
                      onPressed: canCreate
                          ? () async {
                              if (targetType == 'industrial') {
                                final created =
                                    await ref.read(industrialBreadServiceProvider).saveCatalogItem(
                                          name: nameCtrl.text,
                                          brand: brandCtrl.text,
                                          barcode: barcode,
                                        );
                                if (ctx.mounted) Navigator.pop(ctx);
                                if (mounted) {
                                  await _showMatchedIndustrialSheet(created);
                                }
                              } else if (targetType == 'baked') {
                                await ref.read(inventoryAuditServiceProvider).saveProductUnified(
                                      scaleCode: scaleCtrl.text,
                                      name: nameCtrl.text,
                                      brand: brandCtrl.text,
                                      category: category,
                                      barcode: barcode,
                                    );
                                if (ctx.mounted) Navigator.pop(ctx);
                                if (mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text('Produto "${nameCtrl.text.trim()}" criado com EAN $barcode!'),
                                      backgroundColor: AppColors.success,
                                    ),
                                  );
                                }
                              } else {
                                final created = await ref.read(inventoryServiceProvider).createConsumable(
                                      name: nameCtrl.text,
                                      category: consCategory,
                                      priorityTier: 2,
                                      sealedQty: 0,
                                      unitLabel: unitCtrl.text,
                                      barcode: barcode,
                                    );
                                if (ctx.mounted) Navigator.pop(ctx);
                                if (mounted) {
                                  await _showMatchedConsumableSheet(created);
                                }
                              }
                            }
                          : null,
                      icon: const Icon(Icons.add),
                      label: const Text('Criar e Salvar'),
                    ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SegmentedButton<int>(
                  showSelectedIcon: false,
                  segments: const [
                    ButtonSegment(value: 0, label: Text('Vincular Existente')),
                    ButtonSegment(value: 1, label: Text('Criar Novo')),
                  ],
                  selected: {mode},
                  onSelectionChanged: (sel) => setS(() => mode = sel.first),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    ChoiceChip(
                      visualDensity: VisualDensity.compact,
                      label: const Text('Industrial', style: TextStyle(fontSize: 12)),
                      selected: targetType == 'industrial',
                      onSelected: (_) => setS(() => targetType = 'industrial'),
                    ),
                    ChoiceChip(
                      visualDensity: VisualDensity.compact,
                      label: const Text('Padaria Fp', style: TextStyle(fontSize: 12)),
                      selected: targetType == 'baked',
                      onSelected: (_) => setS(() => targetType = 'baked'),
                    ),
                    ChoiceChip(
                      visualDensity: VisualDensity.compact,
                      label: const Text('Consumível', style: TextStyle(fontSize: 12)),
                      selected: targetType == 'consumable',
                      onSelected: (_) => setS(() => targetType = 'consumable'),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (mode == 0) ...[
                  if (targetType == 'industrial') ...[
                    if (industrialCatalog.isEmpty)
                      const Text(
                        'Catálogo industrial vazio. Troque para "Criar Novo" acima.',
                        style: AppTextStyles.bodySecondary,
                      )
                    else
                      InputDecorator(
                        decoration: const InputDecoration(
                          labelText: 'Selecionar Pão Industrial',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            value: selectedIndId,
                            isExpanded: true,
                            items: industrialCatalog
                                .map((c) => DropdownMenuItem(
                                      value: c.id,
                                      child: Text('${c.brand} • ${c.name}', overflow: TextOverflow.ellipsis),
                                    ))
                                .toList(),
                            onChanged: (v) => setS(() => selectedIndId = v),
                          ),
                        ),
                      ),
                  ] else if (targetType == 'baked') ...[
                    InputDecorator(
                      decoration: const InputDecoration(
                        labelText: 'Selecionar Produto da Padaria',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: selectedBakedId,
                          isExpanded: true,
                          items: bakedProducts
                              .map((p) => DropdownMenuItem(
                                    value: p.id,
                                    child: Text(
                                      '${p.scaleCode} | ${p.name} (${p.brand})',
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ))
                              .toList(),
                          onChanged: (v) => setS(() => selectedBakedId = v),
                        ),
                      ),
                    ),
                  ] else ...[
                    InputDecorator(
                      decoration: const InputDecoration(
                        labelText: 'Selecionar Consumível',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: selectedConsId,
                          isExpanded: true,
                          items: consumables
                              .map((c) => DropdownMenuItem(
                                    value: c.id,
                                    child: Text('${c.name} (${c.category})', overflow: TextOverflow.ellipsis),
                                  ))
                              .toList(),
                          onChanged: (v) => setS(() => selectedConsId = v),
                        ),
                      ),
                    ),
                  ],
                ] else ...[
                  if (targetType == 'baked') ...[
                    TextField(
                      controller: scaleCtrl,
                      keyboardType: TextInputType.number,
                      onChanged: (_) => setS(() {}),
                      decoration: const InputDecoration(
                        labelText: 'Código Balança *',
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
                  ],
                  if (targetType == 'consumable') ...[
                    InputDecorator(
                      decoration: const InputDecoration(
                        labelText: 'Categoria do Consumível',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: consCategory,
                          isExpanded: true,
                          items: kConsumableCategories
                              .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                              .toList(),
                          onChanged: (v) {
                            if (v != null) setS(() => consCategory = v);
                          },
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: unitCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Unidade (frasco, galão, pacote...)',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                    ),
                    const SizedBox(height: 10),
                  ] else ...[
                    TextField(
                      controller: brandCtrl,
                      textCapitalization: TextCapitalization.characters,
                      onChanged: (_) => setS(() {}),
                      decoration: const InputDecoration(
                        labelText: 'Marca * (ex: WICKBOLD, PULLMAN)',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                    ),
                    const SizedBox(height: 10),
                  ],
                  TextField(
                    controller: nameCtrl,
                    onChanged: (_) => setS(() {}),
                    decoration: const InputDecoration(
                      labelText: 'Nome do Item *',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.diaRed,
        foregroundColor: Colors.white,
        title: Text(widget.pickerOnly ? 'Ler Código de Barras' : 'Scanner Inteligente'),
        actions: [
          IconButton(
            tooltip: 'Lanterna',
            onPressed: () {
              _controller.toggleTorch();
              setState(() => _torchOn = !_torchOn);
            },
            icon: Icon(_torchOn ? Icons.flash_on : Icons.flash_off),
          ),
          IconButton(
            tooltip: 'Trocar câmera',
            onPressed: _controller.switchCamera,
            icon: const Icon(Icons.cameraswitch_outlined),
          ),
        ],
      ),
      body: Stack(
        children: [
          MobileScanner(
            controller: _controller,
            onDetect: _onBarcodeDetected,
          ),
          Center(
            child: Container(
              width: 260,
              height: 150,
              decoration: BoxDecoration(
                border: Border.all(color: Colors.white, width: 2.5),
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
          Positioned(
            left: AppLayout.mobileHorizontalPadding,
            right: AppLayout.mobileHorizontalPadding,
            bottom: 32,
            child: SafeArea(
              top: false,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.65),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  widget.pickerOnly
                      ? 'Aponte para o código de barras EAN-13 para capturar.'
                      : 'Aponte para EAN-13 (Industriais, Consumíveis ou Donuts) ou etiqueta de balança / Pós-Aberto.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white, fontSize: 12.5),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}