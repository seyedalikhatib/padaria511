import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_theme.dart';
import '../../../domain/services/production_service.dart';
import '../../shared/ui_kit.dart';

class VendaScreen extends ConsumerStatefulWidget {
  const VendaScreen({super.key});

  @override
  ConsumerState<VendaScreen> createState() => _VendaScreenState();
}

class _VendaScreenState extends ConsumerState<VendaScreen> {
  // Por padrão abre em "Ontem" (dia mais recente já finalizado)
  DateTime _selectedDate = DateTime.now().subtract(const Duration(days: 1));
  bool _onlyWithPerda = false;

  void _shiftDay(int days) {
    final next = _selectedDate.add(Duration(days: days));
    if (next.isAfter(DateTime.now())) return;
    setState(() => _selectedDate = next);
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: now.subtract(const Duration(days: 365)),
      lastDate: now,
      locale: const Locale('pt', 'BR'),
    );
    if (picked != null && mounted) {
      setState(() => _selectedDate = picked);
    }
  }

  Color _lossColor(double pct) {
    if (pct == 0) return AppColors.success;
    if (pct <= 10) return AppColors.info;
    if (pct <= 20) return AppColors.warning;
    return AppColors.danger;
  }

  Color _lossBg(double pct) {
    if (pct == 0) return AppColors.successSoft;
    if (pct <= 10) return AppColors.infoSoft;
    if (pct <= 20) return AppColors.warningSoft;
    return AppColors.dangerSoft;
  }

  @override
  Widget build(BuildContext context) {
    final dateIso = formatIsoDate(_selectedDate);
    final todayIso = formatIsoDate(DateTime.now());
    final yesterdayIso = formatIsoDate(DateTime.now().subtract(const Duration(days: 1)));
    final dateFmt = DateFormat('dd/MM/yyyy (EEEE)', 'pt_BR');

    final summaryAsync = ref.watch(vendaSummaryByDateProvider(dateIso));

    return Column(
      children: [
        // Navegação < Ontem >
        Card(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Row(
              children: [
                IconButton(
                  tooltip: 'Dia anterior',
                  onPressed: () => _shiftDay(-1),
                  icon: const Icon(Icons.chevron_left),
                ),
                InkWell(
                  onTap: _pickDate,
                  borderRadius: BorderRadius.circular(6),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    child: Row(
                      children: [
                        const Icon(Icons.calendar_month_outlined, size: 18, color: AppColors.diaRed),
                        const SizedBox(width: 8),
                        Text(
                          dateFmt.format(_selectedDate),
                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5),
                        ),
                      ],
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Próximo dia',
                  onPressed: dateIso == todayIso ? null : () => _shiftDay(1),
                  icon: const Icon(Icons.chevron_right),
                ),
                const SizedBox(width: 10),
                OutlinedButton(
                  onPressed: dateIso == yesterdayIso
                      ? null
                      : () => setState(() => _selectedDate = DateTime.now().subtract(const Duration(days: 1))),
                  child: const Text('Ontem'),
                ),
                const SizedBox(width: 8),
                OutlinedButton(
                  onPressed: dateIso == todayIso
                      ? null
                      : () => setState(() => _selectedDate = DateTime.now()),
                  child: const Text('Hoje'),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),

        Expanded(
          child: summaryAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => Center(child: Text('Erro ao calcular venda: $e')),
            data: (items) {
              final totalFornada = items.fold<int>(0, (s, e) => s + e.fornadaPacks);
              final totalPerda = items.fold<int>(0, (s, e) => s + e.perdaPacks);
              final totalVenda = items.fold<int>(0, (s, e) => s + e.vendaPacks);
              final totalLossPct = totalFornada > 0 ? (totalPerda / totalFornada) * 100.0 : 0.0;
              final visibleItems = _onlyWithPerda ? items.where((r) => r.perdaPacks > 0).toList() : items;

              return Column(
                children: [
                  // KPI Cards do dia (clique em Perda filtra somente itens com perda > 0)
                  Row(
                    children: [
                      _kpiCard(
                        'Fornada',
                        '$totalFornada pct',
                        AppColors.info,
                        AppColors.infoSoft,
                        onTap: _onlyWithPerda ? () => setState(() => _onlyWithPerda = false) : null,
                      ),
                      const SizedBox(width: 12),
                      _kpiCard(
                        'Perda (clique p/ filtrar)',
                        '$totalPerda pct',
                        AppColors.danger,
                        AppColors.dangerSoft,
                        active: _onlyWithPerda,
                        showFilterIcon: true,
                        onTap: () => setState(() => _onlyWithPerda = !_onlyWithPerda),
                      ),
                      const SizedBox(width: 12),
                      _kpiCard(
                        'Venda (Fornada − Perda)',
                        '$totalVenda pct',
                        AppColors.success,
                        AppColors.successSoft,
                        onTap: _onlyWithPerda ? () => setState(() => _onlyWithPerda = false) : null,
                      ),
                      const SizedBox(width: 12),
                      _kpiCard(
                        '% Perda Geral',
                        '${totalLossPct.toStringAsFixed(1).replaceAll('.', ',')}%',
                        _lossColor(totalLossPct),
                        _lossBg(totalLossPct),
                      ),
                    ],
                  ),
                  if (_onlyWithPerda) ...[
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      decoration: BoxDecoration(
                        color: AppColors.dangerSoft,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: AppColors.danger.withValues(alpha: 0.3)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.filter_alt, size: 17, color: AppColors.danger),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Filtro ativo: exibindo apenas itens com Perda neste dia (${visibleItems.length} de ${items.length}).',
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.danger,
                              ),
                            ),
                          ),
                          TextButton(
                            onPressed: () => setState(() => _onlyWithPerda = false),
                            child: const Text('Mostrar todos', style: TextStyle(color: AppColors.danger)),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),

                  // Cabeçalho da Tabela
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFECEFF4),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: const Row(
                      children: [
                        Expanded(
                          flex: 4,
                          child: Text('CÓDIGO | PRODUTO | MARCA',
                              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                        ),
                        Expanded(
                          child: Center(
                            child: Text('FORNADA', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                          ),
                        ),
                        Expanded(
                          child: Center(
                            child: Text('PERDA', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                          ),
                        ),
                        Expanded(
                          child: Center(
                            child: Text('VENDA', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                          ),
                        ),
                        Expanded(
                          flex: 2,
                          child: Center(
                            child: Text('% PERDA / STATUS',
                                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),

                  // Lista de Produtos
                  Expanded(
                    child: visibleItems.isEmpty
                        ? AppEmptyState(
                            icon: _onlyWithPerda ? Icons.check_circle_outline : Icons.point_of_sale_outlined,
                            title: _onlyWithPerda
                                ? 'Nenhuma perda registrada neste dia'
                                : 'Nenhuma fornada registrada nesta data',
                            actionLabel: _onlyWithPerda ? 'Mostrar todos os itens' : null,
                            onAction: _onlyWithPerda ? () => setState(() => _onlyWithPerda = false) : null,
                          )
                        : ListView.separated(
                            itemCount: visibleItems.length,
                            separatorBuilder: (_, _) => const SizedBox(height: 6),
                            itemBuilder: (context, index) {
                              final row = visibleItems[index];
                              return Card(
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        flex: 4,
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              '${row.product.scaleCode} | ${row.product.name} | ${row.product.brand}',
                                              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5),
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                            if (row.hasCustomPackSize)
                                              Text(
                                                'Unidades: ${row.fornadaUnits} assadas • ${row.perdaUnits} perdidas • ${row.vendaUnits} vendidas',
                                                style: const TextStyle(
                                                  fontSize: 11.5,
                                                  color: AppColors.textSecondary,
                                                ),
                                              ),
                                          ],
                                        ),
                                      ),
                                      Expanded(
                                        child: Center(
                                          child: Text('${row.fornadaPacks}',
                                              style: const TextStyle(fontWeight: FontWeight.w600)),
                                        ),
                                      ),
                                      Expanded(
                                        child: Center(
                                          child: Text(
                                            '${row.perdaPacks}',
                                            style: TextStyle(
                                              fontWeight: FontWeight.w700,
                                              color: row.perdaPacks > 0
                                                  ? AppColors.danger
                                                  : AppColors.textSecondary,
                                            ),
                                          ),
                                        ),
                                      ),
                                      Expanded(
                                        child: Center(
                                          child: Text(
                                            '${row.vendaPacks}',
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w700,
                                              color: AppColors.success,
                                              fontSize: 14.5,
                                            ),
                                          ),
                                        ),
                                      ),
                                      Expanded(
                                        flex: 2,
                                        child: Center(
                                          child: row.awaitingPerda
                                              ? Container(
                                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                                  decoration: BoxDecoration(
                                                    color: AppColors.warningSoft,
                                                    borderRadius: BorderRadius.circular(6),
                                                  ),
                                                  child: const Text(
                                                    'Aguardando perda',
                                                    style: TextStyle(
                                                      fontSize: 11.5,
                                                      fontWeight: FontWeight.w700,
                                                      color: AppColors.warning,
                                                    ),
                                                  ),
                                                )
                                              : Container(
                                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                                  decoration: BoxDecoration(
                                                    color: _lossBg(row.lossPercent),
                                                    borderRadius: BorderRadius.circular(6),
                                                  ),
                                                  child: Text(
                                                    '${row.lossPercent.toStringAsFixed(1).replaceAll('.', ',')}%',
                                                    style: TextStyle(
                                                      fontSize: 12,
                                                      fontWeight: FontWeight.w700,
                                                      color: _lossColor(row.lossPercent),
                                                    ),
                                                  ),
                                                ),
                                        ),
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
        ),
      ],
    );
  }

  Widget _kpiCard(
    String label,
    String value,
    Color color,
    Color bg, {
    bool active = false,
    bool showFilterIcon = false,
    VoidCallback? onTap,
  }) {
    return Expanded(
      child: Card(
        clipBehavior: Clip.antiAlias,
        color: active ? bg : AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(
            color: active ? color : AppColors.border,
            width: active ? 2 : 1,
          ),
        ),
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        label,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                          color: active ? color : AppColors.textSecondary,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (showFilterIcon)
                      Icon(
                        active ? Icons.filter_alt : Icons.filter_alt_outlined,
                        size: 16,
                        color: active ? color : AppColors.textSecondary,
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: active ? AppColors.surface : bg,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    value,
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: color),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}