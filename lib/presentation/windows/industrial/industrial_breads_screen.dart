import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/database/app_database.dart';
import '../../../domain/services/industrial_bread_service.dart';
import '../../../domain/services/production_service.dart';

class IndustrialBreadsScreen extends ConsumerStatefulWidget {
  const IndustrialBreadsScreen({super.key});

  @override
  ConsumerState<IndustrialBreadsScreen> createState() => _IndustrialBreadsScreenState();
}

class _IndustrialBreadsScreenState extends ConsumerState<IndustrialBreadsScreen> {
  final _searchCtrl = TextEditingController();
  String _filter = 'em_prateleira'; // em_prateleira, urgentes, reduzido, retirado

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  int _daysUntilExpiry(String expiryIso) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final exp = parseIsoDate(expiryIso);
    return exp.difference(today).inDays;
  }

  Future<void> _showBreadDialog({
    IndustrialBread? existing,
    required List<IndustrialBread> allBreads,
  }) async {
    final barcodeCtrl = TextEditingController(text: existing?.barcode ?? '');
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final brandCtrl = TextEditingController(text: existing?.brand ?? '');
    final qtyCtrl = TextEditingController(text: '${existing?.quantity ?? 1}');
    DateTime expiryDate = existing != null
        ? parseIsoDate(existing.expiryDate)
        : DateTime.now().add(const Duration(days: 7));
    String status = existing?.status ?? kIndustrialStatusAtivo;
    final fmt = DateFormat('dd/MM/yyyy');

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          final qty = int.tryParse(qtyCtrl.text) ?? 0;

          return AlertDialog(
            title: Text(existing == null ? 'Novo Lote — Pão Industrial (DV)' : 'Editar Pão Industrial'),
            content: SizedBox(
              width: 480,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextField(
                      controller: barcodeCtrl,
                      autofocus: existing == null,
                      onChanged: (val) {
                        // Autopreenchimento se o código de barras já foi cadastrado antes
                        final clean = val.trim();
                        if (clean.length >= 6 && existing == null) {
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
                        helperText: 'Se já cadastrado antes, preenche Nome e Marca automaticamente',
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
                              labelText: 'Marca (ex: Wickbold, Pullman, DIA)',
                              border: OutlineInputBorder(),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextField(
                            controller: qtyCtrl,
                            keyboardType: TextInputType.number,
                            onChanged: (_) => setDialogState(() {}),
                            decoration: const InputDecoration(
                              labelText: 'Qtd. *',
                              border: OutlineInputBorder(),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      decoration: BoxDecoration(
                        color: AppColors.background,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.event_outlined, size: 18, color: AppColors.diaRed),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Data de Validade (DV): ${fmt.format(expiryDate)}',
                              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
                            ),
                          ),
                          OutlinedButton(
                            onPressed: () async {
                              final picked = await showDatePicker(
                                context: ctx,
                                initialDate: expiryDate,
                                firstDate: DateTime.now().subtract(const Duration(days: 15)),
                                lastDate: DateTime.now().add(const Duration(days: 365)),
                                locale: const Locale('pt', 'BR'),
                              );
                              if (picked != null) {
                                setDialogState(() => expiryDate = picked);
                              }
                            },
                            child: const Text('Escolher DV'),
                          ),
                        ],
                      ),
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
                              DropdownMenuItem(value: kIndustrialStatusAtivo, child: Text('Ativo (Preço Normal)')),
                              DropdownMenuItem(value: kIndustrialStatusReduzido, child: Text('Preço Reduzido')),
                              DropdownMenuItem(value: kIndustrialStatusRetirado, child: Text('Retirado / Zerado')),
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
              OutlinedButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancelar'),
              ),
              FilledButton.icon(
                onPressed: (nameCtrl.text.trim().isNotEmpty && qty > 0)
                    ? () async {
                        await ref.read(industrialBreadServiceProvider).saveBread(
                              existingId: existing?.id,
                              barcode: barcodeCtrl.text,
                              name: nameCtrl.text,
                              brand: brandCtrl.text,
                              quantity: qty,
                              expiryDateIso: formatIsoDate(expiryDate),
                              status: status,
                            );
                        if (ctx.mounted) Navigator.pop(ctx);
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                existing == null
                                    ? 'Lote registrado: ${nameCtrl.text.trim()} (DV ${fmt.format(expiryDate)}).'
                                    : 'Lote atualizado com sucesso.',
                              ),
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
      error: (e, _) => Center(child: Text('Erro ao carregar Pães Industriais: $e')),
      data: (allBreads) {
        final onShelf = allBreads.where((b) => b.status != kIndustrialStatusRetirado).toList();
        final expiredCount = onShelf.where((b) => _daysUntilExpiry(b.expiryDate) < 0).length;
        final urgentCount = onShelf.where((b) {
          final d = _daysUntilExpiry(b.expiryDate);
          return d >= 0 && d <= 2;
        }).length;
        final reducedCount = onShelf.where((b) => b.status == kIndustrialStatusReduzido).length;

        final query = _searchCtrl.text.trim().toLowerCase();
        final filtered = allBreads.where((b) {
          final days = _daysUntilExpiry(b.expiryDate);
          if (_filter == 'em_prateleira' && b.status == kIndustrialStatusRetirado) return false;
          if (_filter == 'urgentes' && (b.status == kIndustrialStatusRetirado || days > 2)) return false;
          if (_filter == 'reduzido' && b.status != kIndustrialStatusReduzido) return false;
          if (_filter == 'retirado' && b.status != kIndustrialStatusRetirado) return false;

          if (query.isNotEmpty) {
            final hay = '${b.barcode} ${b.name} ${b.brand}'.toLowerCase();
            if (!hay.contains(query)) return false;
          }
          return true;
        }).toList();

        return Column(
          children: [
            // KPI Cards de DV
            Row(
              children: [
                _kpiCard('Na Prateleira', '${onShelf.length} lotes', AppColors.info, AppColors.infoSoft),
                const SizedBox(width: 12),
                _kpiCard(
                  'Vencidos (Retirar Já!)',
                  '$expiredCount lotes',
                  expiredCount > 0 ? AppColors.danger : AppColors.success,
                  expiredCount > 0 ? AppColors.dangerSoft : AppColors.successSoft,
                ),
                const SizedBox(width: 12),
                _kpiCard(
                  'Urgentes (0–2d • Reduzir)',
                  '$urgentCount lotes',
                  urgentCount > 0 ? AppColors.warning : AppColors.success,
                  urgentCount > 0 ? AppColors.warningSoft : AppColors.successSoft,
                ),
                const SizedBox(width: 12),
                _kpiCard('Preço Reduzido', '$reducedCount lotes', AppColors.diaRed, AppColors.diaRedSoft),
              ],
            ),
            const SizedBox(height: 14),

            // Busca, filtros e botão Novo Lote
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _searchCtrl,
                    onChanged: (_) => setState(() {}),
                    decoration: const InputDecoration(
                      hintText: 'Buscar por Código de Barras, Nome ou Marca...',
                      prefixIcon: Icon(Icons.search, size: 20),
                      filled: true,
                      fillColor: AppColors.surface,
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                ChoiceChip(
                  label: const Text('Na Prateleira'),
                  selected: _filter == 'em_prateleira',
                  onSelected: (_) => setState(() => _filter = 'em_prateleira'),
                ),
                const SizedBox(width: 6),
                ChoiceChip(
                  label: const Text('Urgentes / Vencidos'),
                  selected: _filter == 'urgentes',
                  onSelected: (_) => setState(() => _filter = 'urgentes'),
                ),
                const SizedBox(width: 6),
                ChoiceChip(
                  label: const Text('Preço Reduzido'),
                  selected: _filter == 'reduzido',
                  onSelected: (_) => setState(() => _filter = 'reduzido'),
                ),
                const SizedBox(width: 6),
                ChoiceChip(
                  label: const Text('Retirados'),
                  selected: _filter == 'retirado',
                  onSelected: (_) => setState(() => _filter = 'retirado'),
                ),
                const SizedBox(width: 12),
                FilledButton.icon(
                  onPressed: () => _showBreadDialog(allBreads: allBreads),
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('Novo Lote (DV)'),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Lista ordenada por DV mais próxima
            Expanded(
              child: filtered.isEmpty
                  ? const Center(
                      child: Text(
                        'Nenhum lote de Pão Industrial nesta visualização.\nClique em "Novo Lote (DV)" para cadastrar a prateleira.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: AppColors.textSecondary),
                      ),
                    )
                  : ListView.separated(
                      itemCount: filtered.length,
                      separatorBuilder: (context, index) => const SizedBox(height: 8),
                      itemBuilder: (context, index) {
                        final item = filtered[index];
                        final days = _daysUntilExpiry(item.expiryDate);
                        final expDate = parseIsoDate(item.expiryDate);

                        final (String badgeText, Color badgeColor, Color badgeBg) =
                            item.status == kIndustrialStatusRetirado
                                ? ('Retirado', AppColors.textSecondary, AppColors.background)
                                : days < 0
                                    ? ('VENCIDO (${days.abs()}d atrás)', AppColors.danger, AppColors.dangerSoft)
                                    : days == 0
                                        ? ('VENCE HOJE — Retirar/Reduzir', AppColors.danger, AppColors.dangerSoft)
                                        : days <= 2
                                            ? ('Vence em ${days}d — Reduzir Preço', AppColors.warning, AppColors.warningSoft)
                                            : days <= 5
                                                ? ('Vence em ${days}d (Atenção)', AppColors.info, AppColors.infoSoft)
                                                : ('Vence em ${days}d (OK)', AppColors.success, AppColors.successSoft);

                        return Card(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                            child: Row(
                              children: [
                                // DV destacada
                                Container(
                                  width: 108,
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: badgeBg,
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(color: badgeColor),
                                  ),
                                  child: Column(
                                    children: [
                                      Text(
                                        'DV',
                                        style: TextStyle(
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.w700,
                                          color: badgeColor,
                                        ),
                                      ),
                                      Text(
                                        brFmt.format(expDate),
                                        style: TextStyle(
                                          fontFamily: 'Consolas',
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w800,
                                          color: badgeColor,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 14),

                                // Produto + Marca + Barcode + Status
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Flexible(
                                            child: Text(
                                              item.name,
                                              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5),
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                          if (item.status == kIndustrialStatusReduzido) ...[
                                            const SizedBox(width: 8),
                                            Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                              decoration: BoxDecoration(
                                                color: AppColors.diaRedSoft,
                                                borderRadius: BorderRadius.circular(5),
                                              ),
                                              child: const Text(
                                                'PREÇO REDUZIDO',
                                                style: TextStyle(
                                                  fontSize: 10.5,
                                                  fontWeight: FontWeight.w800,
                                                  color: AppColors.diaRed,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ],
                                      ),
                                      const SizedBox(height: 4),
                                      Wrap(
                                        spacing: 10,
                                        runSpacing: 4,
                                        children: [
                                          if (item.brand.isNotEmpty)
                                            Text(
                                              item.brand,
                                              style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
                                            ),
                                          if (item.barcode.isNotEmpty)
                                            Text(
                                              'EAN: ${item.barcode}',
                                              style: const TextStyle(
                                                fontFamily: 'Consolas',
                                                fontSize: 12,
                                                color: AppColors.textSecondary,
                                              ),
                                            ),
                                          Text(
                                            badgeText,
                                            style: TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w700,
                                              color: badgeColor,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),

                                // Stepper de Quantidade
                                Row(
                                  children: [
                                    IconButton(
                                      visualDensity: VisualDensity.compact,
                                      onPressed: item.quantity > 0
                                          ? () => ref.read(industrialBreadServiceProvider).adjustQuantity(item, -1)
                                          : null,
                                      icon: const Icon(Icons.remove_circle_outline, size: 20),
                                    ),
                                    SizedBox(
                                      width: 52,
                                      child: Text(
                                        '${item.quantity} un',
                                        textAlign: TextAlign.center,
                                        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
                                      ),
                                    ),
                                    IconButton(
                                      visualDensity: VisualDensity.compact,
                                      onPressed: () => ref.read(industrialBreadServiceProvider).adjustQuantity(item, 1),
                                      icon: const Icon(Icons.add_circle_outline, size: 20),
                                    ),
                                  ],
                                ),
                                const SizedBox(width: 10),

                                // Ações Rápidas (Reduzir Preço / Retirar / Editar / Excluir)
                                if (item.status == kIndustrialStatusAtivo)
                                  OutlinedButton(
                                    onPressed: () => ref
                                        .read(industrialBreadServiceProvider)
                                        .updateStatus(item, kIndustrialStatusReduzido),
                                    child: const Text('Reduzir Preço'),
                                  ),
                                if (item.status != kIndustrialStatusRetirado) ...[
                                  const SizedBox(width: 6),
                                  OutlinedButton(
                                    onPressed: () => ref
                                        .read(industrialBreadServiceProvider)
                                        .updateStatus(item, kIndustrialStatusRetirado),
                                    child: const Text('Retirar'),
                                  ),
                                ] else ...[
                                  OutlinedButton(
                                    onPressed: () => ref
                                        .read(industrialBreadServiceProvider)
                                        .updateStatus(item, kIndustrialStatusAtivo),
                                    child: const Text('Reativar'),
                                  ),
                                ],
                                const SizedBox(width: 4),
                                IconButton(
                                  tooltip: 'Editar lote',
                                  onPressed: () => _showBreadDialog(existing: item, allBreads: allBreads),
                                  icon: const Icon(Icons.edit_outlined, size: 19),
                                ),
                                IconButton(
                                  tooltip: 'Excluir lote',
                                  onPressed: () => ref.read(industrialBreadServiceProvider).deleteBread(item.id),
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

  Widget _kpiCard(String label, String value, Color color, Color bg) {
    return Expanded(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(6)),
                child: Text(
                  value,
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: color),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}