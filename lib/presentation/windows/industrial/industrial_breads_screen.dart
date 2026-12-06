import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/database/app_database.dart';
import '../../../domain/services/industrial_bread_service.dart';
import '../../../domain/services/production_service.dart';
import '../../shared/confirm_delete_dialog.dart';

class IndustrialBreadsScreen extends ConsumerStatefulWidget {
  const IndustrialBreadsScreen({super.key});

  @override
  ConsumerState<IndustrialBreadsScreen> createState() => _IndustrialBreadsScreenState();
}

class _IndustrialBreadsScreenState extends ConsumerState<IndustrialBreadsScreen> {
  String _filter = 'ativos'; // ativos, urgentes, vencidos, retirados
  final _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  int _daysUntil(String iso) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return parseIsoDate(iso).difference(today).inDays;
  }

  Future<void> _showBreadDialog({
    IndustrialBread? existing,
    required List<IndustrialBread> allBreads,
  }) async {
    final barcodeCtrl = TextEditingController(text: existing?.barcode ?? '');
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final brandCtrl = TextEditingController(text: existing?.brand ?? '');
    final qtyCtrl = TextEditingController(text: '${existing?.quantity ?? 1}');
    DateTime dvDate = existing != null
        ? parseIsoDate(existing.expiryDate)
        : DateTime.now().add(const Duration(days: 7));
    String status = existing?.status ?? kIndustrialStatusAtivo;
    final fmt = DateFormat('dd/MM/yyyy');

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          final qty = int.tryParse(qtyCtrl.text.trim()) ?? 0;
          final canSave = nameCtrl.text.trim().isNotEmpty && qty >= 0;

          return AlertDialog(
            title: Text(existing == null ? 'Novo Lote — Pão Industrial (DV)' : 'Editar Lote Industrial'),
            content: SizedBox(
              width: 460,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextField(
                      controller: barcodeCtrl,
                      autofocus: existing == null,
                      onChanged: (v) {
                        final clean = v.trim();
                        if (existing == null && clean.length >= 6) {
                          for (final b in allBreads) {
                            if (b.barcode == clean) {
                              if (nameCtrl.text.isEmpty) nameCtrl.text = b.name;
                              if (brandCtrl.text.isEmpty) brandCtrl.text = b.brand;
                              setDialogState(() {});
                              break;
                            }
                          }
                        }
                      },
                      decoration: const InputDecoration(
                        labelText: 'Código de Barras (EAN-13)',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: nameCtrl,
                      onChanged: (_) => setDialogState(() {}),
                      decoration: const InputDecoration(
                        labelText: 'Nome do Produto *',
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
                            onChanged: (_) => setDialogState(() {}),
                            decoration: const InputDecoration(
                              labelText: 'Quantidade *',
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
                        OutlinedButton.icon(
                          onPressed: () async {
                            final picked = await showDatePicker(
                              context: ctx,
                              initialDate: dvDate,
                              firstDate: DateTime.now().subtract(const Duration(days: 30)),
                              lastDate: DateTime.now().add(const Duration(days: 365)),
                              locale: const Locale('pt', 'BR'),
                            );
                            if (picked != null) setDialogState(() => dvDate = picked);
                          },
                          icon: const Icon(Icons.calendar_today_outlined, size: 16),
                          label: const Text('Escolher DV'),
                        ),
                      ],
                    ),
                    if (existing != null) ...[
                      const SizedBox(height: 12),
                      InputDecorator(
                        decoration: const InputDecoration(
                          labelText: 'Status na Prateleira',
                          border: OutlineInputBorder(),
                          contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            value: status,
                            isExpanded: true,
                            items: const [
                              DropdownMenuItem(value: kIndustrialStatusAtivo, child: Text('Ativo na Prateleira')),
                              DropdownMenuItem(value: kIndustrialStatusReduzido, child: Text('Preço Reduzido')),
                              DropdownMenuItem(value: kIndustrialStatusRetirado, child: Text('Retirado')),
                            ],
                            onChanged: (v) {
                              if (v != null) setDialogState(() => status = v);
                            },
                          ),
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
                onPressed: canSave
                    ? () async {
                        await ref.read(industrialBreadServiceProvider).saveBread(
                              existingId: existing?.id,
                              barcode: barcodeCtrl.text,
                              name: nameCtrl.text,
                              brand: brandCtrl.text,
                              quantity: qty,
                              expiryDateIso: formatIsoDate(dvDate),
                              status: status,
                            );
                        if (ctx.mounted) Navigator.pop(ctx);
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(existing == null ? 'Lote salvo com sucesso.' : 'Lote atualizado.'),
                              backgroundColor: AppColors.success,
                            ),
                          );
                        }
                      }
                    : null,
                icon: const Icon(Icons.save_outlined, size: 18),
                label: const Text('Salvar'),
              ),
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final breadsAsync = ref.watch(industrialBreadsStreamProvider);
    final brFmt = DateFormat('dd/MM/yyyy');

    return breadsAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Erro ao carregar pães industriais: $e')),
      data: (all) {
        final activeList = all.where((b) => b.status != kIndustrialStatusRetirado).toList();
        final urgentCount = activeList.where((b) => _daysUntil(b.expiryDate) >= 0 && _daysUntil(b.expiryDate) <= 2).length;
        final expiredCount = activeList.where((b) => _daysUntil(b.expiryDate) < 0).length;
        final retiredCount = all.where((b) => b.status == kIndustrialStatusRetirado).length;

        final query = _searchCtrl.text.trim().toLowerCase();
        final filtered = all.where((b) {
          final days = _daysUntil(b.expiryDate);
          if (_filter == 'ativos' && b.status == kIndustrialStatusRetirado) return false;
          if (_filter == 'urgentes' && (b.status == kIndustrialStatusRetirado || days < 0 || days > 2)) return false;
          if (_filter == 'vencidos' && (b.status == kIndustrialStatusRetirado || days >= 0)) return false;
          if (_filter == 'retirados' && b.status != kIndustrialStatusRetirado) return false;
          if (query.isNotEmpty && !'${b.barcode} ${b.name} ${b.brand}'.toLowerCase().contains(query)) {
            return false;
          }
          return true;
        }).toList();

        return Column(
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    Expanded(
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          ChoiceChip(
                            label: Text('Prateleira (${activeList.length})'),
                            selected: _filter == 'ativos',
                            onSelected: (_) => setState(() => _filter = 'ativos'),
                          ),
                          ChoiceChip(
                            label: Text('Reduzir Preço ≤2d ($urgentCount)'),
                            selected: _filter == 'urgentes',
                            onSelected: (_) => setState(() => _filter = 'urgentes'),
                          ),
                          ChoiceChip(
                            label: Text('Vencidos ($expiredCount)'),
                            selected: _filter == 'vencidos',
                            onSelected: (_) => setState(() => _filter = 'vencidos'),
                          ),
                          ChoiceChip(
                            label: Text('Retirados ($retiredCount)'),
                            selected: _filter == 'retirados',
                            onSelected: (_) => setState(() => _filter = 'retirados'),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    SizedBox(
                      width: 260,
                      child: TextField(
                        controller: _searchCtrl,
                        onChanged: (_) => setState(() {}),
                        decoration: const InputDecoration(
                          hintText: 'Buscar EAN, nome ou marca...',
                          prefixIcon: Icon(Icons.search, size: 19),
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    FilledButton.icon(
                      onPressed: () => _showBreadDialog(allBreads: all),
                      icon: const Icon(Icons.add, size: 18),
                      label: const Text('Novo Lote DV'),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: filtered.isEmpty
                  ? const Center(
                      child: Text(
                        'Nenhum lote encontrado neste filtro.',
                        style: TextStyle(color: AppColors.textSecondary),
                      ),
                    )
                  : ListView.separated(
                      itemCount: filtered.length,
                      separatorBuilder: (context, index) => const SizedBox(height: 8),
                      itemBuilder: (context, index) {
                        final b = filtered[index];
                        final days = _daysUntil(b.expiryDate);
                        final (String dvLabel, Color dvColor, Color dvBg) = days < 0
                            ? ('VENCIDO (${days.abs()}d)', AppColors.danger, AppColors.dangerSoft)
                            : days == 0
                                ? ('VENCE HOJE', AppColors.danger, AppColors.dangerSoft)
                                : days <= 2
                                    ? ('Vence em ${days}d', AppColors.warning, AppColors.warningSoft)
                                    : ('Vence em ${days}d', AppColors.success, AppColors.successSoft);

                        return Card(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                            child: Row(
                              children: [
                                Container(
                                  width: 122,
                                  padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 8),
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: dvBg,
                                    borderRadius: BorderRadius.circular(6),
                                    border: Border.all(color: dvColor),
                                  ),
                                  child: Column(
                                    children: [
                                      Text(
                                        brFmt.format(parseIsoDate(b.expiryDate)),
                                        style: TextStyle(
                                          fontFamily: 'Consolas',
                                          fontWeight: FontWeight.w800,
                                          fontSize: 12.5,
                                          color: dvColor,
                                        ),
                                      ),
                                      Text(
                                        dvLabel,
                                        style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: dvColor),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Text(
                                            b.name,
                                            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5),
                                          ),
                                          if (b.status == kIndustrialStatusReduzido) ...[
                                            const SizedBox(width: 8),
                                            Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                              decoration: BoxDecoration(
                                                color: AppColors.warningSoft,
                                                borderRadius: BorderRadius.circular(4),
                                              ),
                                              child: const Text(
                                                'PREÇO REDUZIDO',
                                                style: TextStyle(
                                                  fontSize: 10.5,
                                                  fontWeight: FontWeight.w800,
                                                  color: AppColors.warning,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ],
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        '${b.brand.isNotEmpty ? b.brand : "Sem marca"}'
                                        '${b.barcode.isNotEmpty ? " • EAN: ${b.barcode}" : ""}',
                                        style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
                                      ),
                                    ],
                                  ),
                                ),
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(
                                      visualDensity: VisualDensity.compact,
                                      onPressed: b.quantity > 0
                                          ? () => ref.read(industrialBreadServiceProvider).adjustQuantity(b, -1)
                                          : null,
                                      icon: const Icon(Icons.remove_circle_outline, size: 20),
                                    ),
                                    SizedBox(
                                      width: 44,
                                      child: Text(
                                        '${b.quantity} un',
                                        textAlign: TextAlign.center,
                                        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
                                      ),
                                    ),
                                    IconButton(
                                      visualDensity: VisualDensity.compact,
                                      onPressed: () =>
                                          ref.read(industrialBreadServiceProvider).adjustQuantity(b, 1),
                                      icon: const Icon(Icons.add_circle_outline, size: 20),
                                    ),
                                  ],
                                ),
                                const SizedBox(width: 10),
                                if (b.status == kIndustrialStatusAtivo)
                                  OutlinedButton(
                                    onPressed: () => ref
                                        .read(industrialBreadServiceProvider)
                                        .updateStatus(b, kIndustrialStatusReduzido),
                                    child: const Text('Reduzir Preço'),
                                  ),
                                const SizedBox(width: 6),
                                if (b.status != kIndustrialStatusRetirado)
                                  FilledButton(
                                    onPressed: () => ref
                                        .read(industrialBreadServiceProvider)
                                        .updateStatus(b, kIndustrialStatusRetirado),
                                    child: const Text('Retirar'),
                                  )
                                else
                                  OutlinedButton(
                                    onPressed: () => ref
                                        .read(industrialBreadServiceProvider)
                                        .updateStatus(b, kIndustrialStatusAtivo),
                                    child: const Text('Reativar'),
                                  ),
                                IconButton(
                                  tooltip: 'Editar lote',
                                  onPressed: () => _showBreadDialog(existing: b, allBreads: all),
                                  icon: const Icon(Icons.edit_outlined, size: 19, color: AppColors.info),
                                ),
                                IconButton(
                                  tooltip: 'Remover lote',
                                  onPressed: () async {
                                    final ok = await confirmDeleteDialog(
                                      context,
                                      title: 'Remover Lote Industrial?',
                                      message: 'Tem certeza que deseja remover "${b.name}" (${b.quantity} un)?',
                                    );
                                    if (ok) {
                                      await ref.read(industrialBreadServiceProvider).deleteBread(b.id);
                                    }
                                  },
                                  icon: const Icon(Icons.delete_outline, size: 19, color: AppColors.danger),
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
}