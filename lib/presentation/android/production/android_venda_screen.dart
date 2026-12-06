import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_theme.dart';
import '../../../domain/services/production_service.dart';

class AndroidVendaScreen extends ConsumerStatefulWidget {
  const AndroidVendaScreen({super.key});

  @override
  ConsumerState<AndroidVendaScreen> createState() => _AndroidVendaScreenState();
}

class _AndroidVendaScreenState extends ConsumerState<AndroidVendaScreen> {
  DateTime _selectedDate = DateTime.now().subtract(const Duration(days: 1));

  void _shift(int days) {
    final next = _selectedDate.add(Duration(days: days));
    if (next.isAfter(DateTime.now())) return;
    setState(() => _selectedDate = next);
  }

  Color _lossColor(double pct) {
    if (pct == 0) return AppColors.success;
    if (pct <= 10) return AppColors.info;
    if (pct <= 20) return AppColors.warning;
    return AppColors.danger;
  }

  @override
  Widget build(BuildContext context) {
    final dateIso = formatIsoDate(_selectedDate);
    final todayIso = formatIsoDate(DateTime.now());
    final summaryAsync = ref.watch(vendaSummaryByDateProvider(dateIso));

    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.diaRed,
        foregroundColor: Colors.white,
        title: const Text('Venda (Calculada)'),
      ),
      body: Column(
        children: [
          Container(
            color: AppColors.surface,
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            child: Row(
              children: [
                IconButton(onPressed: () => _shift(-1), icon: const Icon(Icons.chevron_left)),
                Expanded(
                  child: Center(
                    child: Text(
                      DateFormat('dd/MM/yyyy (EEE)', 'pt_BR').format(_selectedDate),
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                    ),
                  ),
                ),
                IconButton(
                  onPressed: dateIso == todayIso ? null : () => _shift(1),
                  icon: const Icon(Icons.chevron_right),
                ),
              ],
            ),
          ),
          Expanded(
            child: summaryAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('Erro: $e')),
              data: (items) {
                final totalF = items.fold<int>(0, (s, e) => s + e.fornadaPacks);
                final totalP = items.fold<int>(0, (s, e) => s + e.perdaPacks);
                final totalV = items.fold<int>(0, (s, e) => s + e.vendaPacks);
                final pct = totalF > 0 ? (totalP / totalF) * 100.0 : 0.0;

                return Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(12),
                      child: Row(
                        children: [
                          _pill('Fornada', '$totalF', AppColors.info),
                          const SizedBox(width: 8),
                          _pill('Perda', '$totalP', AppColors.danger),
                          const SizedBox(width: 8),
                          _pill('Venda', '$totalV', AppColors.success),
                          const SizedBox(width: 8),
                          _pill('% Perda', '${pct.toStringAsFixed(1)}%', _lossColor(pct)),
                        ],
                      ),
                    ),
                    Expanded(
                      child: items.isEmpty
                          ? const Center(
                              child: Text('Nenhuma fornada nesta data.',
                                  style: TextStyle(color: AppColors.textSecondary)),
                            )
                          : ListView.separated(
                              padding: const EdgeInsets.symmetric(horizontal: 12),
                              itemCount: items.length,
                              separatorBuilder: (_, __) => const Divider(height: 1),
                              itemBuilder: (_, i) {
                                final row = items[i];
                                return ListTile(
                                  dense: true,
                                  contentPadding: EdgeInsets.zero,
                                  title: Text(
                                    '${row.product.scaleCode} | ${row.product.name}',
                                    style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                                  ),
                                  subtitle: Text(
                                    'Fornada: ${row.fornadaPacks} • Perda: ${row.perdaPacks} • Venda: ${row.vendaPacks}',
                                    style: const TextStyle(fontSize: 12),
                                  ),
                                  trailing: Text(
                                    row.awaitingPerda
                                        ? 'Aguard.'
                                        : '${row.lossPercent.toStringAsFixed(1).replaceAll('.', ',')}%',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w800,
                                      color: row.awaitingPerda ? AppColors.warning : _lossColor(row.lossPercent),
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
      ),
    );
  }

  Widget _pill(String label, String val, Color color) {
    return Expanded(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
          child: Column(
            children: [
              Text(label, style: const TextStyle(fontSize: 10.5, color: AppColors.textSecondary)),
              const SizedBox(height: 2),
              Text(val, style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: color)),
            ],
          ),
        ),
      ),
    );
  }
}