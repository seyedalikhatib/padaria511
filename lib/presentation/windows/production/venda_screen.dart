import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_theme.dart';
import '../../../domain/services/production_service.dart';

class VendaScreen extends ConsumerStatefulWidget {
  const VendaScreen({super.key});

  @override
  ConsumerState<VendaScreen> createState() => _VendaScreenState();
}

class _VendaScreenState extends ConsumerState<VendaScreen> {
  // Por padrão abre em "Ontem" (dia mais recente já finalizado)
  DateTime _selectedDate = DateTime.now().subtract(const Duration(days: 1));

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
    if (picked != null) {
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

              return Column(
                children: [
                  // KPI Cards do dia
                  Row(
                    children: [
                      _kpiCard('Fornada', '$totalFornada pct', AppColors.info, AppColors.infoSoft),
                      const SizedBox(width: 12),
                      _kpiCard('Perda', '$totalPerda pct', AppColors.danger, AppColors.dangerSoft),
                      const SizedBox(width: 12),
                      _kpiCard('Venda (Fornada − Perda)', '$totalVenda pct', AppColors.success, AppColors.successSoft),
                      const SizedBox(width: 12),
                      _kpiCard(
                        '% Perda Geral',
                        '${totalLossPct.toStringAsFixed(1).replaceAll('.', ',')}%',
                        _lossColor(totalLossPct),
                        _lossBg(totalLossPct),
                      ),
                    ],
                  ),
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
                    child: items.isEmpty
                        ? const Center(
                            child: Text(
                              'Nenhuma fornada registrada nesta data.',
                              style: TextStyle(color: AppColors.textSecondary),
                            ),
                          )
                        : ListView.separated(
                            itemCount: items.length,
                            separatorBuilder: (context, index) => const SizedBox(height: 6),
                            itemBuilder: (context, index) {
                              final row = items[index];
                              return Card(
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        flex: 4,
                                        child: Text(
                                          '${row.product.scaleCode} | ${row.product.name} | ${row.product.brand}',
                                          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5),
                                          overflow: TextOverflow.ellipsis,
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

  Widget _kpiCard(String label, String value, Color color, Color bg) {
    return Expanded(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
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
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: color),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}