import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/database/app_database.dart';
import '../../../domain/services/inventory_service.dart';

class ProductEditorDialog extends ConsumerStatefulWidget {
  final Product? product;

  const ProductEditorDialog({super.key, this.product});

  @override
  ConsumerState<ProductEditorDialog> createState() => _ProductEditorDialogState();
}

class _ProductEditorDialogState extends ConsumerState<ProductEditorDialog> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _scaleCodeCtrl;
  late final TextEditingController _nameCtrl;
  late final TextEditingController _brandCtrl;
  late final TextEditingController _subCategoryCtrl;
  late final TextEditingController _postOpenCodeCtrl;
  late final TextEditingController _postOpenDaysCtrl;
  late final TextEditingController _shelfLifeHoursCtrl;
  late final TextEditingController _unitsPerPackCtrl;
  late final TextEditingController _packagingFractionCtrl;
  late final TextEditingController _barcodeCtrl;
  late final TextEditingController _bagWeightCtrl;

  late String _category;
  late String _packagingType;
  late bool _isActive;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final p = widget.product;
    _scaleCodeCtrl = TextEditingController(text: p?.scaleCode ?? '');
    _nameCtrl = TextEditingController(text: p?.name ?? '');
    _brandCtrl = TextEditingController(text: p?.brand ?? '');
    _subCategoryCtrl = TextEditingController(text: p?.subCategory ?? '');
    _postOpenCodeCtrl = TextEditingController(text: p?.postOpenCode ?? '');
    _postOpenDaysCtrl = TextEditingController(text: '${p?.postOpenValidityDays ?? 15}');
    _shelfLifeHoursCtrl = TextEditingController(text: '${p?.shelfLifeHours ?? 24}');
    _unitsPerPackCtrl = TextEditingController(text: '${p?.unitsPerPack ?? 1}');
    _packagingFractionCtrl = TextEditingController(text: '${p?.packagingFraction ?? 1.0}');
    _barcodeCtrl = TextEditingController(text: p?.barcode ?? '');
    _bagWeightCtrl = TextEditingController(text: p?.bagWeightGrams?.toString() ?? '');

    _category = (p != null && kProductCategories.contains(p.category))
        ? p.category
        : kProductCategories.first;
    _packagingType = (p != null && kPackagingLabels.containsKey(p.packagingType))
        ? p.packagingType
        : 'salgados';
    _isActive = p?.isActive ?? true;
  }

  @override
  void dispose() {
    _scaleCodeCtrl.dispose();
    _nameCtrl.dispose();
    _brandCtrl.dispose();
    _subCategoryCtrl.dispose();
    _postOpenCodeCtrl.dispose();
    _postOpenDaysCtrl.dispose();
    _shelfLifeHoursCtrl.dispose();
    _unitsPerPackCtrl.dispose();
    _packagingFractionCtrl.dispose();
    _barcodeCtrl.dispose();
    _bagWeightCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);

    try {
      await ref.read(inventoryServiceProvider).saveProduct(
            existingId: widget.product?.id,
            scaleCode: _scaleCodeCtrl.text,
            name: _nameCtrl.text,
            brand: _brandCtrl.text,
            category: _category,
            subCategory: _subCategoryCtrl.text,
            postOpenCode: _postOpenCodeCtrl.text,
            postOpenValidityDays: int.tryParse(_postOpenDaysCtrl.text) ?? 15,
            shelfLifeHours: int.tryParse(_shelfLifeHoursCtrl.text) ?? 24,
            unitsPerPack: int.tryParse(_unitsPerPackCtrl.text) ?? 1,
            packagingType: _packagingType,
            packagingFraction: double.tryParse(_packagingFractionCtrl.text.replaceAll(',', '.')) ?? 1.0,
            barcode: _barcodeCtrl.text,
            bagWeightGrams: int.tryParse(_bagWeightCtrl.text),
            isActive: _isActive,
          );
      if (mounted) {
        Navigator.of(context).pop(true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erro ao salvar produto: $e'), backgroundColor: AppColors.danger),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.product != null;

    return AlertDialog(
      title: Text(isEdit ? 'Editar Produto (Catálogo Mestre)' : 'Novo Produto no Inventário'),
      content: SizedBox(
        width: 640,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: TextFormField(
                        controller: _scaleCodeCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Código Balança *',
                          border: OutlineInputBorder(),
                        ),
                        validator: (v) => (v == null || v.trim().isEmpty) ? 'Obrigatório' : null,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 4,
                      child: TextFormField(
                        controller: _nameCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Nome do Produto *',
                          border: OutlineInputBorder(),
                        ),
                        validator: (v) => (v == null || v.trim().isEmpty) ? 'Obrigatório' : null,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _brandCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Marca / Fornecedor *',
                          border: OutlineInputBorder(),
                        ),
                        validator: (v) => (v == null || v.trim().isEmpty) ? 'Obrigatório' : null,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: InputDecorator(
                        decoration: const InputDecoration(
                          labelText: 'Categoria',
                          border: OutlineInputBorder(),
                          contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            value: _category,
                            isExpanded: true,
                            items: kProductCategories
                                .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                                .toList(),
                            onChanged: (val) {
                              if (val != null) setState(() => _category = val);
                            },
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _subCategoryCtrl,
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
                      child: TextFormField(
                        controller: _postOpenCodeCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Código Pós Aberto',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _postOpenDaysCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Val. Pós Aberto (dias)',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _shelfLifeHoursCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Val. Prateleira (horas)',
                          helperText: '24h=1d • 48h=2d • 96h=4d',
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
                      flex: 3,
                      child: InputDecorator(
                        decoration: const InputDecoration(
                          labelText: 'Embalagem para Venda',
                          border: OutlineInputBorder(),
                          contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            value: _packagingType,
                            isExpanded: true,
                            items: kPackagingLabels.entries
                                .map((e) => DropdownMenuItem(value: e.key, child: Text(e.value)))
                                .toList(),
                            onChanged: (val) {
                              if (val != null) setState(() => _packagingType = val);
                            },
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _packagingFractionCtrl,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: const InputDecoration(
                          labelText: 'Fração Emb.',
                          helperText: '0.5 ou 1.0',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _unitsPerPackCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Unid/Pacote',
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
                      child: TextFormField(
                        controller: _barcodeCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Código de Barras (EAN-13)',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _bagWeightCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Peso Pacote (g)',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Ativo', style: TextStyle(fontSize: 14)),
                        value: _isActive,
                        onChanged: (val) => setState(() => _isActive = val),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                const Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Ao salvar, as alterações são gravadas automaticamente no SQLite e em itens_produtos.txt.',
                    style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        OutlinedButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(false),
          child: const Text('Cancelar'),
        ),
        FilledButton.icon(
          onPressed: _saving ? null : _save,
          icon: const Icon(Icons.save_outlined, size: 18),
          label: Text(_saving ? 'Salvando...' : 'Salvar Produto'),
        ),
      ],
    );
  }
}