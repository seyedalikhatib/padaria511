import 'dart:io';
import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/database/app_database.dart';
import '../../../data/database/database_provider.dart';
import '../../../domain/services/industrial_bread_service.dart';
import '../../../domain/services/inventory_service.dart';
import '../../../domain/services/production_service.dart';
import '../../shared/ui_kit.dart';

/// Scanner Inteligente Unificado (Android Câmera):
/// - pickerOnly = true: apenas retorna o código lido (usado no ícone de câmera dos formulários)
/// - pickerOnly = false: identifica automaticamente etiqueta de balança (Formato A),
///   EAN-13 de produto assado ou EAN-13 de Pão Industrial, com fluxo de vínculo/cadastro se desconhecido.
class AndroidSmartScannerScreen extends ConsumerStatefulWidget {
  final bool pickerOnly;

  const AndroidSmartScannerScreen({super.key, this.pickerOnly = false});

  @override
  ConsumerState<AndroidSmartScannerScreen> createState() => _AndroidSmartScannerScreenState();
}

class _AndroidSmartScannerScreenState extends ConsumerState<AndroidSmartScannerScreen> {
  final MobileScannerController _controller = MobileScannerController(
    detectionSpeed: DetectionSpeed.noDuplicates,
  );
  bool _handling = false;
  bool _torchOn = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _onDetect(BarcodeCapture capture) async {
    if (_handling) return;
    String? rawCode;
    for (final b in capture.barcodes) {
      final val = b.rawValue?.trim();
      if (val != null && val.isNotEmpty) {
        rawCode = val;
        break;
      }
    }
    if (rawCode == null) return;

    _handling = true;
    HapticFeedback.mediumImpact();

    if (widget.pickerOnly) {
      if (mounted) Navigator.pop(context, rawCode);
      return;
    }

    await _controller.stop();
    await _resolveScannedCode(rawCode);
    if (mounted) {
      _handling = false;
      await _controller.start();
    }
  }

  Future<void> _promptManualCode() async {
    final ctrl = TextEditingController();
    final typed = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Digitar Código de Barras'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
            labelText: 'Código EAN-13 ou Balança',
            border: OutlineInputBorder(),
          ),
          onSubmitted: (v) => Navigator.pop(ctx, v.trim()),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, ctrl.text.trim()),
            child: const Text('Confirmar'),
          ),
        ],
      ),
    );
    if (typed == null || typed.isEmpty) return;

    if (widget.pickerOnly) {
      if (mounted) Navigator.pop(context, typed);
      return;
    }

    _handling = true;
    await _controller.stop();
    await _resolveScannedCode(typed);
    if (mounted) {
      _handling = false;
      await _controller.start();
    }
  }

  Future<void> _resolveScannedCode(String code) async {
    final products = ref.read(productsStreamProvider).valueOrNull ?? [];
    final industrialService = ref.read(industrialBreadServiceProvider);

    // 1. Tenta identificar etiqueta de balança (Formato A: 13 dígitos começando com "2" -> 6 dígitos scaleCode)
    Product? matchedBaked;
    if (code.length == 13 && code.startsWith('2')) {
      final scale6 = code.substring(1, 7);
      for (final p in products) {
        if (p.scaleCode.trim() == scale6) {
          matchedBaked = p;
          break;
        }
      }
    }

    // 2. Tenta identificar Produto Assado por código de barras fixo (EAN-13) ou scaleCode direto
    if (matchedBaked == null) {
      for (final p in products) {
        if ((p.barcode != null && p.barcode!.trim() == code) || p.scaleCode.trim() == code) {
          matchedBaked = p;
          break;
        }
      }
    }

    if (matchedBaked != null) {
      await _showBakedProductActionSheet(matchedBaked, code);
      return;
    }

    // 3. Tenta identificar no Catálogo Permanente de Pães Industriais
    final matchedIndustrial = await industrialService.findCatalogByBarcode(code);
    if (matchedIndustrial != null) {
      await _showIndustrialBatchSheet(matchedIndustrial);
      return;
    }

    // 4. Código não cadastrado -> fluxo Vincular a existente ou Cadastrar Novo
    await _showUnknownBarcodeSheet(code);
  }

  /// Ação rápida para produto assado detectado (Fornada ou Perda)
  Future<void> _showBakedProductActionSheet(Product product, String code) async {
    int qty = 1;
    int bandejas = product.category == 'Pães Franceses' ? 1 : 0;
    String action = 'fornada'; // fornada | perda
    String cause = kCauseVencida;

    if (!mounted) return;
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
                Row(
                  children: [
                    const AppStatusBadge(
                      label: 'PRODUTO ASSADO',
                      color: AppColors.diaRed,
                      backgroundColor: AppColors.diaRedSoft,
                    ),
                    const SizedBox(width: 8),
                    Text('Cód: $code', style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary)),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  '${product.scaleCode} | ${product.name}',
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
                ),
                Text(product.brand, style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary)),
                const SizedBox(height: 14),
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(value: 'fornada', icon: Icon(Icons.local_fire_department, size: 17), label: Text('Fornada')),
                    ButtonSegment(value: 'perda', icon: Icon(Icons.delete_outline, size: 17), label: Text('Perda')),
                  ],
                  selected: {action},
                  onSelectionChanged: (s) => setS(() => action = s.first),
                ),
                const SizedBox(height: 14),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: Text(
                        action == 'fornada' ? 'Pacotes na vitrine:' : 'Pacotes descartados:',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                    AppThumbStepper(
                      value: qty,
                      min: 1,
                      label: product.name,
                      showQuickChips: true,
                      onChanged: (v) => setS(() => qty = v),
                    ),
                  ],
                ),
                if (action == 'fornada' && product.category == 'Pães Franceses') ...[
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Bandejas no forno:', style: TextStyle(fontWeight: FontWeight.w600)),
                      AppThumbStepper(
                        value: bandejas,
                        min: 0,
                        max: 4,
                        label: 'Bandejas',
                        onChanged: (v) => setS(() => bandejas = v),
                      ),
                    ],
                  ),
                ],
                if (action == 'perda') ...[
                  const SizedBox(height: 12),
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
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  height: 46,
                  child: FilledButton.icon(
                    onPressed: () async {
                      final now = DateTime.now();
                      final todayIso = formatIsoDate(now);
                      if (action == 'fornada') {
                        await ref.read(productionServiceProvider).logFornada(
                              product: product,
                              retailPacksQty: qty,
                              bandejasQty: bandejas,
                              entryDateIso: todayIso,
                            );
                      } else {
                        final isExp = cause == kCauseVencida;
                        await ref.read(productionServiceProvider).logPerda(
                              product: product,
                              originDateIso: isExp
                                  ? formatIsoDate(now.subtract(const Duration(days: 1)))
                                  : todayIso,
                              loggedDateIso: todayIso,
                              causeDateIso: todayIso,
                              retailPacksQty: qty,
                              cause: cause,
                            );
                      }
                      if (ctx.mounted) Navigator.pop(ctx);
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              action == 'fornada'
                                  ? 'Fornada registrada: +$qty pct de ${product.name}.'
                                  : 'Perda registrada: -$qty pct de ${product.name} ($cause).',
                            ),
                            backgroundColor: action == 'fornada' ? AppColors.success : AppColors.warning,
                          ),
                        );
                      }
                    },
                    icon: Icon(action == 'fornada' ? Icons.check : Icons.delete_outline),
                    label: Text(action == 'fornada' ? 'Confirmar Fornada' : 'Confirmar Perda'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Ação rápida para Pão Industrial já cadastrado (DV + Quantidade + Merge automático de DV)
  Future<void> _showIndustrialBatchSheet(IndustrialCatalogItem item) async {
    int qty = 1;
    DateTime dv = DateTime.now().add(const Duration(days: 7));
    final fmt = DateFormat('dd/MM/yyyy');

    if (!mounted) return;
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
              const AppStatusBadge(
                label: 'PÃO INDUSTRIAL',
                color: AppColors.info,
                backgroundColor: AppColors.infoSoft,
              ),
              const SizedBox(height: 8),
              Text(item.name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
              Text(
                '${item.brand} • EAN ${item.barcode}',
                style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: Text('DV: ${fmt.format(dv)}',
                        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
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
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 10),
                    child: Text('Quantidade:', style: TextStyle(fontWeight: FontWeight.w600)),
                  ),
                  AppThumbStepper(
                    value: qty,
                    min: 1,
                    label: item.name,
                    showQuickChips: true,
                    onChanged: (v) => setS(() => qty = v),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 46,
                child: FilledButton.icon(
                  onPressed: () async {
                    final service = ref.read(industrialBreadServiceProvider);
                    final dvIso = formatIsoDate(dv);
                    final dup = await service.findDuplicateActiveBatch(
                      catalogId: item.id,
                      name: item.name,
                      brand: item.brand,
                      expiryDateIso: dvIso,
                    );
                    bool merge = false;
                    if (dup != null && ctx.mounted) {
                      final choice = await showDialog<String>(
                        context: ctx,
                        builder: (dCtx) => AlertDialog(
                          title: const Text('Mesma DV já cadastrada'),
                          content: Text(
                            'Já existe um lote de ${item.name} com DV ${fmt.format(dv)} (${dup.quantity} un).\nSomar +$qty un nele?',
                          ),
                          actions: [
                            TextButton(onPressed: () => Navigator.pop(dCtx, 'cancel'), child: const Text('Cancelar')),
                            OutlinedButton(onPressed: () => Navigator.pop(dCtx, 'separate'), child: const Text('Separado')),
                            FilledButton(onPressed: () => Navigator.pop(dCtx, 'merge'), child: const Text('Somar')),
                          ],
                        ),
                      );
                      if (choice == null || choice == 'cancel') return;
                      merge = choice == 'merge';
                    }

                    await service.saveBatch(
                      catalogItem: item,
                      barcode: item.barcode,
                      name: item.name,
                      brand: item.brand,
                      quantity: qty,
                      expiryDateIso: dvIso,
                      mergeIntoExistingSameDv: merge,
                    );
                    if (ctx.mounted) Navigator.pop(ctx);
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Lote salvo: ${item.name} ($qty un • DV ${fmt.format(dv)}).'),
                          backgroundColor: AppColors.success,
                        ),
                      );
                    }
                  },
                  icon: const Icon(Icons.check),
                  label: const Text('Salvar Lote DV'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Fluxo inteligente quando o código ainda não está vinculado a nenhum item
  Future<void> _showUnknownBarcodeSheet(String code) async {
    if (!mounted) return;
    final choice = await showModalBottomSheet<String>(
      context: context,
      useSafeArea: true,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const AppStatusBadge(
              label: 'CÓDIGO NÃO CADASTRADO',
              color: AppColors.warning,
              backgroundColor: AppColors.warningSoft,
            ),
            const SizedBox(height: 10),
            Text('Código lido: $code', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
            const SizedBox(height: 6),
            const Text(
              'O que deseja fazer com este código de barras?',
              style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              height: 46,
              child: FilledButton.icon(
                onPressed: () => Navigator.pop(ctx, 'link_industrial'),
                icon: const Icon(Icons.link),
                label: const Text('Vincular a Pão Industrial Existente'),
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              height: 46,
              child: OutlinedButton.icon(
                onPressed: () => Navigator.pop(ctx, 'new_industrial'),
                icon: const Icon(Icons.add_box_outlined),
                label: const Text('Cadastrar Novo Pão Industrial'),
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              height: 46,
              child: OutlinedButton.icon(
                onPressed: () => Navigator.pop(ctx, 'link_baked'),
                icon: const Icon(Icons.local_fire_department_outlined),
                label: const Text('Vincular a Produto Assado Existente'),
              ),
            ),
          ],
        ),
      ),
    );

    if (choice == 'link_industrial') {
      await _linkToExistingIndustrial(code);
    } else if (choice == 'new_industrial') {
      await _createNewIndustrialWithBarcode(code);
    } else if (choice == 'link_baked') {
      await _linkToExistingBaked(code);
    }
  }

  Future<void> _linkToExistingIndustrial(String code) async {
    final catalog = ref.read(industrialCatalogStreamProvider).valueOrNull ?? [];
    if (catalog.isEmpty) {
      await _createNewIndustrialWithBarcode(code);
      return;
    }

    final searchCtrl = TextEditingController();
    IndustrialCatalogItem? picked;
    if (!mounted) return;
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) {
          final q = searchCtrl.text.trim().toLowerCase();
          final list = catalog.where((c) => q.isEmpty || '${c.brand} ${c.name}'.toLowerCase().contains(q)).toList();
          return SizedBox(
            height: MediaQuery.of(ctx).size.height * 0.7,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Vincular EAN $code', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15.5)),
                  const SizedBox(height: 10),
                  AppSearchBar(
                    controller: searchCtrl,
                    hintText: 'Filtrar marca ou nome...',
                    onChanged: (_) => setS(() {}),
                  ),
                  const SizedBox(height: 10),
                  Expanded(
                    child: ListView.separated(
                      itemCount: list.length,
                      separatorBuilder: (_, _) => const Divider(height: 1),
                      itemBuilder: (_, i) {
                        final item = list[i];
                        return ListTile(
                          title: Text(item.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                          subtitle: Text(item.brand),
                          onTap: () {
                            picked = item;
                            Navigator.pop(ctx);
                          },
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
    );

    if (picked != null) {
      await ref.read(industrialBreadServiceProvider).linkBarcodeToCatalogItem(picked!.id, code);
      final updated = IndustrialCatalogItem(
        id: picked!.id,
        barcode: code,
        name: picked!.name,
        brand: picked!.brand,
        isActive: true,
        updatedAt: DateTime.now(),
      );
      await _showIndustrialBatchSheet(updated);
    }
  }

  Future<void> _createNewIndustrialWithBarcode(String code) async {
    final nameCtrl = TextEditingController();
    final brandCtrl = TextEditingController();
    final brands = ref.read(industrialBrandsProvider);
    IndustrialCatalogItem? created;

    if (!mounted) return;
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
                Text('Novo Pão Industrial (EAN $code)',
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15.5)),
                const SizedBox(height: 12),
                TextField(
                  controller: brandCtrl,
                  textCapitalization: TextCapitalization.characters,
                  onChanged: (_) => setS(() {}),
                  decoration: const InputDecoration(labelText: 'Marca *', border: OutlineInputBorder(), isDense: true),
                ),
                if (brands.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    children: brands
                        .take(6)
                        .map(
                          (b) => ActionChip(
                            visualDensity: VisualDensity.compact,
                            label: Text(b, style: const TextStyle(fontSize: 11.5)),
                            onPressed: () {
                              brandCtrl.text = b;
                              setS(() {});
                            },
                          ),
                        )
                        .toList(),
                  ),
                ],
                const SizedBox(height: 10),
                TextField(
                  controller: nameCtrl,
                  onChanged: (_) => setS(() {}),
                  decoration: const InputDecoration(labelText: 'Nome do Produto *', border: OutlineInputBorder(), isDense: true),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  height: 46,
                  child: FilledButton(
                    onPressed: (nameCtrl.text.trim().isNotEmpty && brandCtrl.text.trim().isNotEmpty)
                        ? () async {
                            created = await ref.read(industrialBreadServiceProvider).saveCatalogItem(
                                  name: nameCtrl.text,
                                  brand: brandCtrl.text,
                                  barcode: code,
                                );
                            if (ctx.mounted) Navigator.pop(ctx);
                          }
                        : null,
                    child: const Text('Cadastrar e Continuar'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    if (created != null) {
      await _showIndustrialBatchSheet(created!);
    }
  }

  Future<void> _linkToExistingBaked(String code) async {
    final products = (ref.read(productsStreamProvider).valueOrNull ?? []).where((p) => p.isActive).toList();
    final searchCtrl = TextEditingController();
    Product? picked;

    if (!mounted) return;
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) {
          final q = searchCtrl.text.trim().toLowerCase();
          final list = products
              .where((p) => q.isEmpty || '${p.scaleCode} ${p.name} ${p.brand}'.toLowerCase().contains(q))
              .toList();
          return SizedBox(
            height: MediaQuery.of(ctx).size.height * 0.7,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Vincular EAN $code a Produto Assado',
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15.5)),
                  const SizedBox(height: 10),
                  AppSearchBar(
                    controller: searchCtrl,
                    hintText: 'Buscar código, nome ou marca...',
                    onChanged: (_) => setS(() {}),
                  ),
                  const SizedBox(height: 10),
                  Expanded(
                    child: ListView.separated(
                      itemCount: list.length,
                      separatorBuilder: (_, _) => const Divider(height: 1),
                      itemBuilder: (_, i) {
                        final p = list[i];
                        return ListTile(
                          title: Text('${p.scaleCode} | ${p.name}',
                              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5)),
                          subtitle: Text(p.brand),
                          onTap: () {
                            picked = p;
                            Navigator.pop(ctx);
                          },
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
    );

    if (picked != null) {
      final db = ref.read(appDatabaseProvider);
      await (db.update(db.products)..where((t) => t.id.equals(picked!.id))).write(
        ProductsCompanion(
          barcode: Value(code),
          updatedAt: Value(DateTime.now()),
        ),
      );
      await ref.read(itemFileManagerProvider).exportDatabaseToFile();
      await _showBakedProductActionSheet(picked!, code);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = Platform.isAndroid || Platform.isIOS;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.diaRed,
        foregroundColor: Colors.white,
        title: Text(widget.pickerOnly ? 'Escanear Código de Barras' : 'Scanner Inteligente'),
        actions: [
          if (isMobile) ...[
            IconButton(
              tooltip: 'Lanterna',
              onPressed: () async {
                await _controller.toggleTorch();
                setState(() => _torchOn = !_torchOn);
              },
              icon: Icon(_torchOn ? Icons.flash_on : Icons.flash_off),
            ),
            IconButton(
              tooltip: 'Trocar câmera',
              onPressed: () => _controller.switchCamera(),
              icon: const Icon(Icons.cameraswitch_outlined),
            ),
          ],
          IconButton(
            tooltip: 'Digitar código',
            onPressed: _promptManualCode,
            icon: const Icon(Icons.keyboard_outlined),
          ),
        ],
      ),
      body: !isMobile
          ? AppEmptyState(
              icon: Icons.qr_code_scanner,
              title: 'Câmera disponível apenas no Android',
              subtitle: 'No Windows, use o módulo Leitor de Etiquetas ou digite o código manualmente.',
              actionLabel: 'Digitar Código',
              onAction: _promptManualCode,
            )
          : Stack(
              children: [
                MobileScanner(
                  controller: _controller,
                  onDetect: _onDetect,
                ),
                // Mira visual central
                Center(
                  child: Container(
                    width: 270,
                    height: 150,
                    decoration: BoxDecoration(
                      border: Border.all(color: AppColors.diaRed, width: 3),
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
                Positioned(
                  left: 16,
                  right: 16,
                  bottom: 24,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.72),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      widget.pickerOnly
                          ? 'Aponte a câmera para o código de barras EAN-13'
                          : 'Aponte para qualquer Pão Industrial ou Produto Assado\n(etiqueta de balança ou EAN-13)',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.white, fontSize: 12.5, fontWeight: FontWeight.w500),
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}