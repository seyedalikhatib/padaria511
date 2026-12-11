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
  /// Ex: 2000107020503 -> código '107', peso '2,050 kg'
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
      if (poNorm == strippedCode || codeChunk.endsWith(po.padLeft(po.length, '0'))) {
        if (poNorm == strippedCode) {
          return (p, weightTxt);
        }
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

      // 1. Verifica Catálogo Industrial (EAN-13 exato)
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

      // 2. Verifica Consumíveis (EAN-13 exato — ex: Lava Louças DIA 8480017170323)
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

      // 3. Verifica Etiqueta Pós-Aberto da Balança DIA (ex: 2000107020503)
      final postOpenMatch = _matchPostOpenScaleLabel(raw, activeProducts);
      if (postOpenMatch != null) {
        await _showMatchedPostOpenSheet(postOpenMatch.$1, postOpenMatch.$2);
        return;
      }

      // 4. Verifica Produtos Assados (EAN-13 exato, etiqueta de balança 2... ou scaleCode)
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

      // 5. Código não encontrado -> Vincular a existente OU Criar novo (Industrial, Padaria Fp ou Consumível)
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

  /// Consumível reconhecido por EAN-13 -> Abrir em 1 toque ou ajustar estoque
  Future<void> _showMatchedConsumableSheet(Consumable item) async {
    final amountCtrl = TextEditingController(text: '1 ${item.unitLabel}');
    bool decrementSealed = item.sealedQty >= 1.0;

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
              AppStatusBadge(
                label: 'CONSUMÍVEL • ${item.category.toUpperCase()}',
                color: AppColors.info,
                backgroundColor: AppColors.infoSoft,
              ),
              const SizedBox(height: 6),
              Text(item.name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
              Text(
                'EAN: ${item.barcode ?? "-"} • Estoque fechado: ${item.sealedQty == item.sealedQty.roundToDouble() ? item.sealedQty.toInt() : item.sealedQty} ${item.unitLabel}',
                style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 12),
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
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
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
                  const SizedBox(width: 8),
                  Expanded(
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
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Etiqueta Pós-Aberto da balança DIA reconhecida (ex: 2000107020503)
  Future<void> _showMatchedPostOpenSheet(Product product, String weightLabel) async {
    final activeOpens = (ref.read(activeOpenPackagesStreamProvider).valueOrNull ?? [])
        .where((o) => o.productId == product.id)
        .toList();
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
            AppStatusBadge(
              label: 'ETIQUETA PÓS-ABERTO • CÓD. ${product.postOpenCode ?? "-"}${weightLabel.isNotEmpty ? " • $weightLabel" : ""}',
              color: AppColors.warning,
              backgroundColor: AppColors.warningSoft,
            ),
            const SizedBox(height: 6),
            Text(
              '${product.scaleCode} | ${product.name}',
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
            ),
            Text(
              '${product.brand} • Padaria fechados: ${product.qtyPadariaFechados} • Abertos: ${activeOpens.length}',
              style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 14),
            if (activeOpens.isNotEmpty) ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.background,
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
                    OutlinedButton(
                      onPressed: () async {
                        await ref.read(inventoryServiceProvider).finishOpenPackage(activeOpens.first.id);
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
                  ],
                ),
              ),
              const SizedBox(height: 12),
            ],
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: product.qtyPadariaFechados > 0
                        ? () async {
                            await ref.read(inventoryServiceProvider).openPackage(product);
                            if (ctx.mounted) Navigator.pop(ctx);
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('Novo pacote aberto para ${product.name}.'),
                                  backgroundColor: AppColors.success,
                                ),
                              );
                            }
                          }
                        : null,
                    icon: const Icon(Icons.open_in_new, size: 17),
                    label: const Text('Abrir Pacote'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      Navigator.pop(ctx);
                      _showMatchedBakedSheet(product);
                    },
                    icon: const Icon(Icons.local_fire_department_outlined, size: 17),
                    label: const Text('Fornada / Perda'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// Pão Industrial reconhecido por EAN-13 -> lista lotes ativos na prateleira para editar ou adicionar nova DV
  Future<void> _showMatchedIndustrialSheet(IndustrialCatalogItem item) async {
    final allBreads = ref.read(industrialBreadsStreamProvider).valueOrNull ?? [];
    final shelfLots = allBreads.where((b) {
      if (b.status == kIndustrialStatusRetirado) return false;
      final sameCat = b.catalogId != null && b.catalogId == item.id;
      final sameName = b.brand.toUpperCase() == item.brand.toUpperCase() &&
          b.name.toLowerCase() == item.name.toLowerCase();
      return sameCat || sameName;
    }).toList();

    IndustrialBread? editingLot;
    int qty = 1;
    DateTime dv = DateTime.now().add(const Duration(days: 7));
    bool logAsLoss = false;
    String cause = kIndustrialCauseVencido;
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
                AppStatusBadge(
                  label: 'PÃO INDUSTRIAL • ${item.brand}',
                  color: AppColors.diaRed,
                  backgroundColor: AppColors.diaRedSoft,
                ),
                const SizedBox(height: 6),
                Text(item.name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                Text('EAN: ${item.barcode}',
                    style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  children: [
                    ChoiceChip(
                      label: const Text('Lote DV'),
                      selected: !logAsLoss,
                      onSelected: (_) => setS(() => logAsLoss = false),
                    ),
                    ChoiceChip(
                      label: const Text('Perda Ind.'),
                      selected: logAsLoss,
                      onSelected: (_) => setS(() => logAsLoss = true),
                    ),
                  ],
                ),
                if (!logAsLoss && shelfLots.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  const Text(
                    'Lotes já na prateleira (toque para editar ou deixe desmarcado para nova DV):',
                    style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: shelfLots.map((lot) {
                      final isSel = editingLot?.id == lot.id;
                      return ChoiceChip(
                        visualDensity: VisualDensity.compact,
                        label: Text(
                          'DV ${fmt.format(parseIsoDate(lot.expiryDate))} (${lot.quantity} un.)',
                          style: const TextStyle(fontSize: 11.5),
                        ),
                        selected: isSel,
                        onSelected: (_) => setS(() {
                          if (isSel) {
                            editingLot = null;
                            qty = 1;
                            dv = DateTime.now().add(const Duration(days: 7));
                          } else {
                            editingLot = lot;
                            qty = lot.quantity;
                            dv = parseIsoDate(lot.expiryDate);
                          }
                        }),
                      );
                    }).toList(),
                  ),
                ],
                const SizedBox(height: 12),
                if (!logAsLoss)
                  Row(
                    children: [
                      Expanded(
                        child: Text('DV: ${fmt.format(dv)}',
                            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5)),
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
                  )
                else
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
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Quantidade:', style: TextStyle(fontWeight: FontWeight.w600)),
                    AppThumbStepper(
                      value: qty,
                      min: 1,
                      showQuickChips: true,
                      onChanged: (v) => setS(() => qty = v),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  height: 46,
                  child: FilledButton(
                    onPressed: () async {
                      final service = ref.read(industrialBreadServiceProvider);
                      if (!logAsLoss) {
                        await service.saveBatch(
                          existingBatchId: editingLot?.id,
                          catalogItem: item,
                          barcode: item.barcode,
                          name: item.name,
                          brand: item.brand,
                          quantity: qty,
                          expiryDateIso: formatIsoDate(dv),
                          status: editingLot?.status ?? kIndustrialStatusAtivo,
                          mergeIntoExistingSameDv: editingLot == null,
                        );
                      } else {
                        await service.logIndustrialPerda(
                          catalogItem: item,
                          quantity: qty,
                          cause: cause,
                        );
                      }
                      if (ctx.mounted) Navigator.pop(ctx);
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(!logAsLoss
                                ? '${editingLot == null ? "Lote salvo" : "Lote atualizado"}: $qty un. de ${item.name} (DV ${fmt.format(dv)}).'
                                : 'Perda Ind. registrada: -$qty un. de ${item.name}.'),
                            backgroundColor: !logAsLoss ? AppColors.success : AppColors.warning,
                          ),
                        );
                      }
                    },
                    child: Text(!logAsLoss
                        ? (editingLot == null ? 'Salvar Novo Lote DV' : 'Atualizar Lote DV')
                        : 'Confirmar Perda Ind.'),
                  ),
                ),
              ],
            ),
          ),
        ),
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
        builder: (ctx, setS) => Padding(
          padding: EdgeInsets.fromLTRB(16, 16, 16, MediaQuery.of(ctx).viewInsets.bottom + 16),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppStatusBadge(
                  label: 'PADARIA FP • ${product.brand}',
                  color: AppColors.info,
                  backgroundColor: AppColors.infoSoft,
                ),
                const SizedBox(height: 6),
                Text(
                  '${product.scaleCode} | ${product.name}',
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
                ),
                if (!isPerda)
                  WeekdayGuardrailBanner(
                    product: product,
                    entryDate: today,
                    typedPacks: qty,
                  ),
                const SizedBox(height: 12),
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
                  children: [
                    const Text('Pacotes:', style: TextStyle(fontWeight: FontWeight.w600)),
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
                      const Text('Bandejas (máx. 4):', style: TextStyle(fontWeight: FontWeight.w600)),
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
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  height: 46,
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
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Código desconhecido: Vincular a produto existente OU Criar novo (Industrial, Padaria Fp ou Consumível)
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

          return Padding(
            padding: EdgeInsets.fromLTRB(16, 16, 16, MediaQuery.of(ctx).viewInsets.bottom + 16),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Código de Barras Não Cadastrado',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
                  ),
                  const SizedBox(height: 4),
                  AppStatusBadge(
                    label: 'EAN: $barcode',
                    color: AppColors.info,
                    backgroundColor: AppColors.infoSoft,
                  ),
                  const SizedBox(height: 12),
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
                          style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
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
                    const SizedBox(height: 14),
                    SizedBox(
                      width: double.infinity,
                      height: 46,
                      child: FilledButton.icon(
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
                      ),
                    ),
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
                          labelText: 'Marca * (ex: WICKBOLD, PULLMAN, ULTRA PÃO)',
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
                    const SizedBox(height: 14),
                    SizedBox(
                      width: double.infinity,
                      height: 46,
                      child: FilledButton.icon(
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
                  ],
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
            left: 16,
            right: 16,
            bottom: 28,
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
        ],
      ),
    );
  }
}