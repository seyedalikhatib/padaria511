import 'dart:io';
import 'package:desktop_drop/desktop_drop.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../domain/services/industrial_bread_service.dart';
import '../../../domain/services/inventory_service.dart';
import '../../../domain/services/label_scanner_service.dart';
import '../../../domain/services/production_service.dart';
import '../../shared/confirm_delete_dialog.dart';

class LabelScannerScreen extends ConsumerStatefulWidget {
  const LabelScannerScreen({super.key});

  @override
  ConsumerState<LabelScannerScreen> createState() => _LabelScannerScreenState();
}

class _LabelScannerScreenState extends ConsumerState<LabelScannerScreen> {
  final List<ScannedLabelItem> _queue = [];
  final _quickCodeCtrl = TextEditingController();
  final _quickQtyCtrl = TextEditingController(text: '1');
  LabelTargetModule _defaultTarget = LabelTargetModule.fornada;
  String _defaultPerdaCause = kCauseVencida;
  DateTime _targetDate = DateTime.now();
  bool _isProcessing = false;
  bool _isCommitting = false;
  bool _isDragging = false;

  static const Set<String> _imageExtensions = {
    '.jpg',
    '.jpeg',
    '.png',
    '.bmp',
    '.webp',
    '.gif',
    '.tif',
    '.tiff',
  };

  @override
  void dispose() {
    _quickCodeCtrl.dispose();
    _quickQtyCtrl.dispose();
    super.dispose();
  }

  int get _currentQuickQty => (int.tryParse(_quickQtyCtrl.text.trim()) ?? 1).clamp(1, 9999);

  Future<void> _processImagePaths(List<String> paths) async {
    if (paths.isEmpty) return;

    final products = ref.read(productsStreamProvider).valueOrNull ?? [];
    final industrial = ref.read(industrialBreadsStreamProvider).valueOrNull ?? [];
    final service = ref.read(labelScannerServiceProvider);
    final qty = _currentQuickQty;

    setState(() => _isProcessing = true);
    try {
      final parsed = <ScannedLabelItem>[];
      for (final path in paths) {
        final item = await service.analyzeImageFile(
          imagePath: path,
          products: products,
          industrialBreads: industrial,
          defaultTarget: _defaultTarget,
          initialQuantity: qty,
        );
        parsed.add(item);
      }
      if (mounted) {
        setState(() => _queue.insertAll(0, parsed));
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${parsed.length} foto(s) processada(s) e adicionada(s) à fila de revisão.'),
            backgroundColor: AppColors.info,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  Future<void> _pickSinglePhoto() async {
    final file = await FilePicker.pickFile(type: FileType.image);
    final path = file?.path;
    if (path == null) return;
    await _processImagePaths([path]);
  }

  Future<void> _pickBatchPhotos() async {
    final files = await FilePicker.pickFiles(type: FileType.image);
    if (files.isEmpty) return;
    final paths = files.map((f) => f.path).whereType<String>().toList();
    await _processImagePaths(paths);
  }

  Future<void> _handleDrop(DropDoneDetails details) async {
    setState(() => _isDragging = false);
    final imagePaths = <String>[];

    for (final file in details.files) {
      final ext = p.extension(file.path.isNotEmpty ? file.path : file.name).toLowerCase();
      if (ext.isNotEmpty && !_imageExtensions.contains(ext)) continue;

      final localPath = file.path;
      if (localPath.isNotEmpty && File(localPath).existsSync()) {
        imagePaths.add(localPath);
      } else {
        final bytes = await file.readAsBytes();
        final tmpDir = await getTemporaryDirectory();
        final safeName = file.name.isNotEmpty ? file.name : 'etiqueta.png';
        final tmpFile = File(p.join(tmpDir.path, 'drop_${DateTime.now().millisecondsSinceEpoch}_$safeName'));
        await tmpFile.writeAsBytes(bytes);
        imagePaths.add(tmpFile.path);
      }
    }

    if (imagePaths.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Arraste arquivos de imagem (JPG, PNG, WEBP, BMP).'),
            backgroundColor: AppColors.warning,
          ),
        );
      }
      return;
    }

    await _processImagePaths(imagePaths);
  }

  void _parseQuickCodes() {
    final raw = _quickCodeCtrl.text.trim();
    if (raw.isEmpty) return;

    final products = ref.read(productsStreamProvider).valueOrNull ?? [];
    final industrial = ref.read(industrialBreadsStreamProvider).valueOrNull ?? [];
    final service = ref.read(labelScannerServiceProvider);
    final qty = _currentQuickQty;

    final lines = raw.split(RegExp(r'[\r\n,;]+')).map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
    final added = <ScannedLabelItem>[];
    for (final line in lines) {
      added.add(
        service.parseRawText(
          rawText: line,
          sourceLabel: 'Leitura direta: $line',
          products: products,
          industrialBreads: industrial,
          defaultTarget: _defaultTarget,
          initialQuantity: qty,
        ),
      );
    }

    setState(() {
      _queue.insertAll(0, added);
      _quickCodeCtrl.clear();
      _quickQtyCtrl.text = '1';
    });
  }

  Future<void> _editIndustrialDetails(int index) async {
    final item = _queue[index];
    final nameCtrl = TextEditingController(
      text: item.customIndustrialName ?? item.matchedIndustrial?.name ?? '',
    );
    final brandCtrl = TextEditingController(
      text: item.customIndustrialBrand ?? item.matchedIndustrial?.brand ?? '',
    );
    final qtyCtrl = TextEditingController(text: '${item.quantity}');
    DateTime dvDate = item.detectedExpiryIso != null
        ? parseIsoDate(item.detectedExpiryIso!)
        : _targetDate.add(const Duration(days: 7));
    final fmt = DateFormat('dd/MM/yyyy');

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Detalhes — Pão Industrial (DV)'),
          content: SizedBox(
            width: 440,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (item.detectedCode != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Text(
                      'Código de Barras (EAN): ${item.detectedCode}',
                      style: const TextStyle(fontFamily: 'Consolas', fontWeight: FontWeight.w700),
                    ),
                  ),
                TextField(
                  controller: nameCtrl,
                  autofocus: true,
                  decoration: const InputDecoration(
                    labelText: 'Nome do Pão Industrial *',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: TextField(
                        controller: brandCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Marca (ex: Wickbold, Pullman)',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: qtyCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Qtd. *',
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
                      child: Text(
                        'Data de Validade (DV): ${fmt.format(dvDate)}',
                        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
                      ),
                    ),
                    OutlinedButton(
                      onPressed: () async {
                        final picked = await showDatePicker(
                          context: ctx,
                          initialDate: dvDate,
                          firstDate: DateTime.now().subtract(const Duration(days: 15)),
                          lastDate: DateTime.now().add(const Duration(days: 365)),
                          locale: const Locale('pt', 'BR'),
                        );
                        if (picked != null) setDialogState(() => dvDate = picked);
                      },
                      child: const Text('Alterar DV'),
                    ),
                  ],
                ),
              ],
            ),
          ),
          actions: [
            OutlinedButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
            FilledButton(
              onPressed: () {
                final nextQty = (int.tryParse(qtyCtrl.text.trim()) ?? item.quantity).clamp(1, 9999);
                setState(() {
                  _queue[index] = item.copyWith(
                    customIndustrialName: nameCtrl.text.trim(),
                    customIndustrialBrand: brandCtrl.text.trim().toUpperCase(),
                    quantity: nextQty,
                    detectedExpiryIso: formatIsoDate(dvDate),
                  );
                });
                Navigator.pop(ctx);
              },
              child: const Text('Aplicar'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _commitQueue() async {
    final ready = _queue.where((item) => item.isReadyToCommit).toList();
    if (ready.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Associe ao menos um produto ou código industrial válido na fila antes de confirmar.'),
          backgroundColor: AppColors.warning,
        ),
      );
      return;
    }

    setState(() => _isCommitting = true);
    final prodService = ref.read(productionServiceProvider);
    final indService = ref.read(industrialBreadServiceProvider);
    final dateIso = formatIsoDate(_targetDate);

    int fornadaCount = 0;
    int perdaCount = 0;
    int industrialCount = 0;

    try {
      for (final item in ready) {
        if (item.targetModule == LabelTargetModule.fornada && item.matchedProduct != null) {
          await prodService.logFornada(
            product: item.matchedProduct!,
            retailPacksQty: item.quantity,
            bandejasQty: item.matchedProduct!.category == 'Pães Franceses' ? 1 : 0,
            entryDateIso: dateIso,
          );
          fornadaCount++;
        } else if (item.targetModule == LabelTargetModule.perda && item.matchedProduct != null) {
          final originIso = _defaultPerdaCause == kCauseVencida
              ? formatIsoDate(_targetDate.subtract(const Duration(days: 1)))
              : dateIso;
          await prodService.logPerda(
            product: item.matchedProduct!,
            originDateIso: originIso,
            loggedDateIso: dateIso,
            causeDateIso: dateIso,
            retailPacksQty: item.quantity,
            cause: _defaultPerdaCause,
            notes: 'Via Leitor de Etiquetas (${item.detectedCode ?? item.sourceLabel})',
          );
          perdaCount++;
        } else if (item.targetModule == LabelTargetModule.industrial) {
          final existing = item.matchedIndustrial;
          final expIso = item.detectedExpiryIso ??
              existing?.expiryDate ??
              formatIsoDate(_targetDate.add(const Duration(days: 7)));
          final resolvedName = (item.customIndustrialName != null && item.customIndustrialName!.trim().isNotEmpty)
              ? item.customIndustrialName!.trim()
              : (existing?.name ?? item.matchedProduct?.name ?? 'Pão Industrial (${item.detectedCode ?? "EAN"})');
          final resolvedBrand = (item.customIndustrialBrand != null && item.customIndustrialBrand!.trim().isNotEmpty)
              ? item.customIndustrialBrand!.trim()
              : (existing?.brand ?? item.matchedProduct?.brand ?? '');

          await indService.saveBread(
            barcode: item.detectedCode ?? existing?.barcode ?? '',
            name: resolvedName,
            brand: resolvedBrand,
            quantity: item.quantity,
            expiryDateIso: expIso,
          );
          industrialCount++;
        }
      }

      if (mounted) {
        setState(() {
          for (int i = 0; i < _queue.length; i++) {
            if (ready.any((r) => r.id == _queue[i].id)) {
              _queue[i] = _queue[i].copyWith(confirmed: true);
            }
          }
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Lote confirmado: $fornadaCount Fornada • $perdaCount Perda • $industrialCount Pão Industrial.',
            ),
            backgroundColor: AppColors.success,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erro ao gravar lote: $e'), backgroundColor: AppColors.danger),
        );
      }
    } finally {
      if (mounted) setState(() => _isCommitting = false);
    }
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _targetDate,
      firstDate: now.subtract(const Duration(days: 7)),
      lastDate: now,
      locale: const Locale('pt', 'BR'),
    );
    if (picked != null && mounted) setState(() => _targetDate = picked);
  }

  @override
  Widget build(BuildContext context) {
    final products = (ref.watch(productsStreamProvider).valueOrNull ?? []).where((p) => p.isActive).toList();
    final pendingCount = _queue.where((e) => !e.confirmed).length;
    final dateFmt = DateFormat('dd/MM/yyyy');

    return DropTarget(
      onDragEntered: (_) => setState(() => _isDragging = true),
      onDragExited: (_) => setState(() => _isDragging = false),
      onDragDone: _handleDrop,
      child: Stack(
        children: [
          Column(
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          const Text('Destino padrão:', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                ChoiceChip(
                                  label: const Text('Fornada'),
                                  selected: _defaultTarget == LabelTargetModule.fornada,
                                  onSelected: (_) => setState(() => _defaultTarget = LabelTargetModule.fornada),
                                ),
                                ChoiceChip(
                                  label: const Text('Perda'),
                                  selected: _defaultTarget == LabelTargetModule.perda,
                                  onSelected: (_) => setState(() => _defaultTarget = LabelTargetModule.perda),
                                ),
                                ChoiceChip(
                                  label: const Text('Pães Industriais (DV)'),
                                  selected: _defaultTarget == LabelTargetModule.industrial,
                                  onSelected: (_) => setState(() => _defaultTarget = LabelTargetModule.industrial),
                                ),
                                if (_defaultTarget == LabelTargetModule.perda)
                                  SizedBox(
                                    width: 200,
                                    child: DropdownButtonFormField<String>(
                                      initialValue: _defaultPerdaCause,
                                      isDense: true,
                                      decoration: const InputDecoration(
                                        labelText: 'Causa padrão',
                                        border: OutlineInputBorder(),
                                        contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                                      ),
                                      items: kPerdaCauses
                                          .map((c) => DropdownMenuItem(
                                                value: c,
                                                child: Text(c, overflow: TextOverflow.ellipsis),
                                              ))
                                          .toList(),
                                      onChanged: (v) {
                                        if (v != null) setState(() => _defaultPerdaCause = v);
                                      },
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          OutlinedButton.icon(
                            onPressed: _pickDate,
                            icon: const Icon(Icons.calendar_today_outlined, size: 16),
                            label: Text(dateFmt.format(_targetDate)),
                          ),
                          const SizedBox(width: 8),
                          OutlinedButton.icon(
                            onPressed: _isProcessing ? null : _pickSinglePhoto,
                            icon: const Icon(Icons.image_outlined, size: 18),
                            label: const Text('Enviar 1 Foto'),
                          ),
                          const SizedBox(width: 8),
                          FilledButton.icon(
                            onPressed: _isProcessing ? null : _pickBatchPhotos,
                            icon: _isProcessing
                                ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                  )
                                : const Icon(Icons.add_photo_alternate_outlined, size: 18),
                            label: Text(_isProcessing ? 'Lendo OCR...' : 'Enviar em Lote'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _quickCodeCtrl,
                              onSubmitted: (_) => _parseQuickCodes(),
                              decoration: InputDecoration(
                                hintText: _defaultTarget == LabelTargetModule.industrial
                                    ? 'Código de barras (EAN-13) do Pão Industrial — ex: 7891234567890 ou 7891234567890 x 5...'
                                    : 'Leitor USB ou colar códigos (ex: 2412360004501, 412360, EAN-13 ou código x qtd)...',
                                prefixIcon: const Icon(Icons.qr_code_scanner, size: 20),
                                border: const OutlineInputBorder(),
                                isDense: true,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          SizedBox(
                            width: 96,
                            child: TextField(
                              controller: _quickQtyCtrl,
                              keyboardType: TextInputType.number,
                              textAlign: TextAlign.center,
                              onSubmitted: (_) => _parseQuickCodes(),
                              decoration: const InputDecoration(
                                labelText: 'Qtd.',
                                border: OutlineInputBorder(),
                                isDense: true,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          OutlinedButton.icon(
                            onPressed: _parseQuickCodes,
                            icon: const Icon(Icons.playlist_add, size: 18),
                            label: const Text('Adicionar à Fila'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Text(
                    'Fila de Revisão (${_queue.length} itens • $pendingCount pendentes)',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(width: 10),
                  const Text(
                    '• Arraste e solte fotos em qualquer lugar desta tela',
                    style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                  ),
                  const Spacer(),
                  if (_queue.isNotEmpty) ...[
                    OutlinedButton.icon(
                      onPressed: () async {
                        final ok = await confirmDeleteDialog(
                          context,
                          title: 'Limpar Fila de Revisão?',
                          message: 'Deseja remover todos os ${_queue.length} item(ns) da fila?',
                          confirmLabel: 'Limpar Fila',
                        );
                        if (ok && mounted) setState(() => _queue.clear());
                      },
                      icon: const Icon(Icons.clear_all, size: 17),
                      label: const Text('Limpar Fila'),
                    ),
                    const SizedBox(width: 10),
                    FilledButton.icon(
                      style: FilledButton.styleFrom(backgroundColor: AppColors.success),
                      onPressed: (_isCommitting || pendingCount == 0) ? null : _commitQueue,
                      icon: _isCommitting
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                            )
                          : const Icon(Icons.check_circle_outline, size: 18),
                      label: Text('Confirmar Lote ($pendingCount)'),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 10),
              Expanded(
                child: _queue.isEmpty
                    ? Center(
                        child: InkWell(
                          borderRadius: BorderRadius.circular(14),
                          onTap: _isProcessing ? null : _pickSinglePhoto,
                          child: Container(
                            width: 560,
                            padding: const EdgeInsets.all(36),
                            decoration: BoxDecoration(
                              color: _isDragging ? AppColors.diaRedSoft : AppColors.surface,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: _isDragging ? AppColors.diaRed : AppColors.border,
                                width: _isDragging ? 2 : 1.5,
                              ),
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  _isDragging ? Icons.file_download_outlined : Icons.document_scanner_outlined,
                                  size: 48,
                                  color: AppColors.diaRed,
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  _isDragging
                                      ? 'Solte as imagens aqui para ler!'
                                      : 'Arraste e solte fotos aqui (1 ou várias)',
                                  style: Theme.of(context).textTheme.titleLarge,
                                  textAlign: TextAlign.center,
                                ),
                                const SizedBox(height: 8),
                                const Text(
                                  'Clique aqui para escolher 1 foto, use "Enviar em Lote" acima, ou leia códigos de barras USB informando a Qtd. (Fornada, Perda ou Pães Industriais).',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
                                ),
                              ],
                            ),
                          ),
                        ),
                      )
                    : ListView.separated(
                        itemCount: _queue.length,
                        separatorBuilder: (context, index) => const SizedBox(height: 8),
                        itemBuilder: (context, index) {
                          final item = _queue[index];
                          final formatLabel = switch (item.formatType) {
                            LabelFormatType.scaleFormatA => 'Formato A (Balança)',
                            LabelFormatType.eanFormatB => 'Formato B (EAN-13)',
                            LabelFormatType.textMatch => 'OCR (Nome)',
                            LabelFormatType.unknown => 'Não identificado',
                          };
                          final isIndustrial = item.targetModule == LabelTargetModule.industrial;
                          final matched = item.isReadyToCommit || item.confirmed;

                          return Card(
                            color: item.confirmed ? AppColors.successSoft : AppColors.surface,
                            child: Padding(
                              padding: const EdgeInsets.all(12),
                              child: Row(
                                children: [
                                  Container(
                                    width: 56,
                                    height: 56,
                                    clipBehavior: Clip.antiAlias,
                                    decoration: BoxDecoration(
                                      color: AppColors.background,
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(color: AppColors.border),
                                    ),
                                    child: item.imagePath != null && File(item.imagePath!).existsSync()
                                        ? Image.file(File(item.imagePath!), fit: BoxFit.cover)
                                        : const Icon(Icons.qr_code_2, color: AppColors.textSecondary, size: 28),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    flex: 3,
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                              decoration: BoxDecoration(
                                                color: matched ? AppColors.infoSoft : AppColors.warningSoft,
                                                borderRadius: BorderRadius.circular(4),
                                              ),
                                              child: Text(
                                                formatLabel,
                                                style: TextStyle(
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.w700,
                                                  color: matched ? AppColors.info : AppColors.warning,
                                                ),
                                              ),
                                            ),
                                            if (item.detectedCode != null) ...[
                                              const SizedBox(width: 8),
                                              Text(
                                                'Cód: ${item.detectedCode}',
                                                style: const TextStyle(
                                                  fontFamily: 'Consolas',
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.w700,
                                                ),
                                              ),
                                            ],
                                            if (item.detectedWeightGrams != null) ...[
                                              const SizedBox(width: 8),
                                              Text(
                                                item.detectedWeightGrams!,
                                                style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                                              ),
                                            ],
                                            if (item.detectedExpiryIso != null) ...[
                                              const SizedBox(width: 8),
                                              Text(
                                                'DV: ${DateFormat('dd/MM/yyyy').format(parseIsoDate(item.detectedExpiryIso!))}',
                                                style: const TextStyle(
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.w700,
                                                  color: AppColors.diaRed,
                                                ),
                                              ),
                                            ],
                                          ],
                                        ),
                                        const SizedBox(height: 6),
                                        if (isIndustrial)
                                          Row(
                                            children: [
                                              Expanded(
                                                child: Text(
                                                  item.customIndustrialName?.isNotEmpty == true
                                                      ? '${item.customIndustrialName} ${item.customIndustrialBrand?.isNotEmpty == true ? "(${item.customIndustrialBrand})" : ""}'
                                                      : 'Novo Pão Industrial — clique em "Editar DV/Nome"',
                                                  style: TextStyle(
                                                    fontWeight: FontWeight.w700,
                                                    fontSize: 13,
                                                    color: item.customIndustrialName?.isNotEmpty == true
                                                        ? AppColors.textPrimary
                                                        : AppColors.warning,
                                                  ),
                                                  overflow: TextOverflow.ellipsis,
                                                ),
                                              ),
                                              if (!item.confirmed)
                                                TextButton.icon(
                                                  onPressed: () => _editIndustrialDetails(index),
                                                  icon: const Icon(Icons.edit_outlined, size: 15),
                                                  label: const Text('Editar DV/Nome'),
                                                ),
                                            ],
                                          )
                                        else
                                          DropdownButtonFormField<String?>(
                                            initialValue: item.matchedProduct?.id,
                                            isExpanded: true,
                                            isDense: true,
                                            decoration: const InputDecoration(
                                              border: OutlineInputBorder(),
                                              contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                                              hintText: 'Selecionar produto correspondente...',
                                            ),
                                            items: products
                                                .map(
                                                  (p) => DropdownMenuItem<String?>(
                                                    value: p.id,
                                                    child: Text(
                                                      '${p.scaleCode} | ${p.name} (${p.brand})',
                                                      overflow: TextOverflow.ellipsis,
                                                      style: const TextStyle(fontSize: 12.5),
                                                    ),
                                                  ),
                                                )
                                                .toList(),
                                            onChanged: item.confirmed
                                                ? null
                                                : (val) {
                                                    if (val == null) return;
                                                    final chosen = products.firstWhere((p) => p.id == val);
                                                    setState(() => _queue[index] = item.copyWith(matchedProduct: chosen));
                                                  },
                                          ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  SizedBox(
                                    width: 148,
                                    child: DropdownButtonFormField<LabelTargetModule>(
                                      initialValue: item.targetModule,
                                      isDense: true,
                                      decoration: const InputDecoration(
                                        labelText: 'Destino',
                                        border: OutlineInputBorder(),
                                        contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                                      ),
                                      items: const [
                                        DropdownMenuItem(value: LabelTargetModule.fornada, child: Text('Fornada')),
                                        DropdownMenuItem(value: LabelTargetModule.perda, child: Text('Perda')),
                                        DropdownMenuItem(value: LabelTargetModule.industrial, child: Text('Industrial')),
                                      ],
                                      onChanged: item.confirmed
                                          ? null
                                          : (v) {
                                              if (v != null) {
                                                setState(() => _queue[index] = item.copyWith(targetModule: v));
                                              }
                                            },
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      IconButton(
                                        visualDensity: VisualDensity.compact,
                                        onPressed: (!item.confirmed && item.quantity > 1)
                                            ? () => setState(
                                                  () => _queue[index] = item.copyWith(quantity: item.quantity - 1),
                                                )
                                            : null,
                                        icon: const Icon(Icons.remove_circle_outline, size: 19),
                                      ),
                                      Text('${item.quantity}', style: const TextStyle(fontWeight: FontWeight.w800)),
                                      IconButton(
                                        visualDensity: VisualDensity.compact,
                                        onPressed: !item.confirmed
                                            ? () => setState(
                                                  () => _queue[index] = item.copyWith(quantity: item.quantity + 1),
                                                )
                                            : null,
                                        icon: const Icon(Icons.add_circle_outline, size: 19),
                                      ),
                                    ],
                                  ),
                                  if (item.confirmed)
                                    const Padding(
                                      padding: EdgeInsets.symmetric(horizontal: 8),
                                      child: Icon(Icons.check_circle, color: AppColors.success),
                                    )
                                  else
                                    IconButton(
                                      tooltip: 'Remover da fila',
                                      onPressed: () async {
                                        final ok = await confirmDeleteDialog(
                                          context,
                                          title: 'Remover da Fila?',
                                          message: 'Deseja remover "${item.sourceLabel}" da fila?',
                                        );
                                        if (ok && mounted) setState(() => _queue.removeAt(index));
                                      },
                                      icon: const Icon(Icons.delete_outline, color: AppColors.danger, size: 20),
                                    ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
          if (_isDragging && _queue.isNotEmpty)
            Positioned.fill(
              child: IgnorePointer(
                child: Container(
                  decoration: BoxDecoration(
                    color: AppColors.diaRed.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.diaRed, width: 2.5),
                  ),
                  alignment: Alignment.center,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.diaRed),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.file_download_outlined, color: AppColors.diaRed, size: 24),
                        SizedBox(width: 10),
                        Text(
                          'Solte para adicionar fotos à fila de revisão',
                          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: AppColors.diaRed),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}