import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/database/app_database.dart';
import '../../../domain/services/industrial_bread_service.dart';
import '../../../domain/services/production_service.dart';

class AndroidIndustrialScreen extends ConsumerStatefulWidget {
  const AndroidIndustrialScreen({super.key});

  @override
  ConsumerState<AndroidIndustrialScreen> createState() => _AndroidIndustrialScreenState();
}

class _AndroidIndustrialScreenState extends ConsumerState<AndroidIndustrialScreen> {
  String _filter = 'ativos'; // ativos, urgentes, retirados

  int _daysUntil(String iso) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return parseIsoDate(iso).difference(today).inDays;
  }

  Future<void> _showAddSheet(List<IndustrialBread> allBreads) async {
    final barcodeCtrl = TextEditingController();
    final nameCtrl = TextEditingController();
    final brandCtrl = TextEditingController();
    int qty = 1;
    DateTime dv = DateTime.now().add(const Duration(days: 7));
    final fmt = DateFormat('dd/MM/yyyy');

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Padding(
          padding: EdgeInsets.fromLTRB(16, 16, 16, MediaQuery.of(ctx).viewInsets.bottom + 16),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Novo Lote — Pão Industrial (DV)',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                const SizedBox(height: 12),
                TextField(
                  controller: barcodeCtrl,
                  onChanged: (v) {
                    final clean = v.trim();
                    if (clean.length >= 6) {
                      for (final b in allBreads) {
                        if (b.barcode == clean) {
                          if (nameCtrl.text.isEmpty) nameCtrl.text = b.name;
                          if (brandCtrl.text.isEmpty) brandCtrl.text = b.brand;
                          setSheetState(() {});
                          break;
                        }
                      }
                    }
                  },
                  decoration: const InputDecoration(
                    labelText: 'Código de Barras (EAN-13)',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: nameCtrl,
                  onChanged: (_) => setSheetState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Nome do Produto *',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: brandCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Marca (ex: Wickbold, Pullman)',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: Text('DV: ${fmt.format(dv)}', style: const TextStyle(fontWeight: FontWeight.w700)),
                    ),
                    OutlinedButton(
                      onPressed: () async {
                        final picked = await showDatePicker(
                          context: ctx,
                          initialDate: dv,
                          firstDate: DateTime.now().subtract(const Duration(days: 15)),
                          lastDate: DateTime.now().add(const Duration(days: 365)),
                          locale: const Locale('pt', 'BR'),
                        );
                        if (picked != null) setSheetState(() => dv = picked);
                      },
                      child: const Text('Escolher DV'),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Quantidade:', style: TextStyle(fontWeight: FontWeight.w600)),
                    Row(
                      children: [
                        IconButton.outlined(
                          onPressed: qty > 1 ? () => setSheetState(() => qty--) : null,
                          icon: const Icon(Icons.remove),
                        ),
                        SizedBox(
                          width: 44,
                          child: Text('$qty',
                              textAlign: TextAlign.center,
                              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                        ),
                        IconButton.outlined(
                          onPressed: () => setSheetState(() => qty++),
                          icon: const Icon(Icons.add),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  height: 46,
                  child: FilledButton(
                    onPressed: nameCtrl.text.trim().isNotEmpty
                        ? () async {
                            await ref.read(industrialBreadServiceProvider).saveBread(
                                  barcode: barcodeCtrl.text,
                                  name: nameCtrl.text,
                                  brand: brandCtrl.text,
                                  quantity: qty,
                                  expiryDateIso: formatIsoDate(dv),
                                );
                            if (ctx.mounted) Navigator.pop(ctx);
                          }
                        : null,
                    child: const Text('Salvar Lote'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final breadsAsync = ref.watch(industrialBreadsStreamProvider);
    final brFmt = DateFormat('dd/MM/yyyy');

    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.diaRed,
        foregroundColor: Colors.white,
        title: const Text('Pães Industriais (DV)'),
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.diaRed,
        foregroundColor: Colors.white,
        onPressed: () => _showAddSheet(breadsAsync.valueOrNull ?? []),
        icon: const Icon(Icons.add),
        label: const Text('Novo DV'),
      ),
      body: breadsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Erro: $e')),
        data: (all) {
          final filtered = all.where((b) {
            final days = _daysUntil(b.expiryDate);
            if (_filter == 'ativos') return b.status != kIndustrialStatusRetirado;
            if (_filter == 'urgentes') return b.status != kIndustrialStatusRetirado && days <= 2;
            return b.status == kIndustrialStatusRetirado;
          }).toList();

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(10),
                child: Row(
                  children: [
                    ChoiceChip(
                      label: const Text('Prateleira'),
                      selected: _filter == 'ativos',
                      onSelected: (_) => setState(() => _filter = 'ativos'),
                    ),
                    const SizedBox(width: 6),
                    ChoiceChip(
                      label: const Text('Urgentes (≤2d)'),
                      selected: _filter == 'urgentes',
                      onSelected: (_) => setState(() => _filter = 'urgentes'),
                    ),
                    const SizedBox(width: 6),
                    ChoiceChip(
                      label: const Text('Retirados'),
                      selected: _filter == 'retirados',
                      onSelected: (_) => setState(() => _filter = 'retirados'),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: filtered.isEmpty
                    ? const Center(
                        child: Text('Nenhum lote neste filtro.',
                            style: TextStyle(color: AppColors.textSecondary)),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(12, 0, 12, 80),
                        itemCount: filtered.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 8),
                        itemBuilder: (_, i) {
                          final b = filtered[i];
                          final days = _daysUntil(b.expiryDate);
                          final color = days < 0
                              ? AppColors.danger
                              : days <= 2
                                  ? AppColors.warning
                                  : AppColors.success;

                          return Card(
                            child: Padding(
                              padding: const EdgeInsets.all(12),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(b.name,
                                            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                                      ),
                                      Text(
                                        'DV ${brFmt.format(parseIsoDate(b.expiryDate))}',
                                        style: TextStyle(fontWeight: FontWeight.w800, color: color, fontSize: 12.5),
                                      ),
                                    ],
                                  ),
                                  Text(
                                    '${b.brand} • ${b.quantity} un.${b.status == kIndustrialStatusReduzido ? " • PREÇO REDUZIDO" : ""}',
                                    style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                                  ),
                                  const SizedBox(height: 8),
                                  Row(
                                    children: [
                                      IconButton(
                                        visualDensity: VisualDensity.compact,
                                        onPressed: b.quantity > 0
                                            ? () => ref.read(industrialBreadServiceProvider).adjustQuantity(b, -1)
                                            : null,
                                        icon: const Icon(Icons.remove_circle_outline, size: 20),
                                      ),
                                      IconButton(
                                        visualDensity: VisualDensity.compact,
                                        onPressed: () =>
                                            ref.read(industrialBreadServiceProvider).adjustQuantity(b, 1),
                                        icon: const Icon(Icons.add_circle_outline, size: 20),
                                      ),
                                      const Spacer(),
                                      if (b.status == kIndustrialStatusAtivo)
                                        OutlinedButton(
                                          onPressed: () => ref
                                              .read(industrialBreadServiceProvider)
                                              .updateStatus(b, kIndustrialStatusReduzido),
                                          child: const Text('Reduzir'),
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
    );
  }
}