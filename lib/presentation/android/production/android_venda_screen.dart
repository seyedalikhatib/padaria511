import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_theme.dart';
import '../../../domain/services/production_service.dart';
import '../../shared/ui_kit.dart';

class AndroidVendaScreen extends ConsumerStatefulWidget {
  final bool embedded;

  const AndroidVendaScreen({
    super.key,
    this.embedded = false,
  });

  @override
  ConsumerState<AndroidVendaScreen> createState() => _AndroidVendaScreenState();
}

class _AndroidVendaScreenState extends ConsumerState<AndroidVendaScreen> {
  DateTime _selectedDate = DateTime.now().subtract(const Duration(days: 1));
  bool _onlyWithPerda = false;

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

    final content = Column(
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
              final visibleItems = _onlyWithPerda ? items.where((r) => r.perdaPacks > 0).toList() : items;

              return Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 12, 12, 6),
                    child: Row(
                      children: [
                        _pill(
                          'Fornada',
                          '$totalF',
                          AppColors.info,
                          onTap: _onlyWithPerda
                              ? () {
                                  HapticFeedback.selectionClick();
                                  setState(() => _onlyWithPerda = false);
                                }
                              : null,
                        ),
                        const SizedBox(width: 8),
                        _pill(
                          'Perda',
                          '$totalP',
                          AppColors.danger,
                          active: _onlyWithPerda,
                          hintFilter: true,
                          onTap: () {
                            HapticFeedback.selectionClick();
                            setState(() => _onlyWithPerda = !_onlyWithPerda);
                          },
                        ),
                        const SizedBox(width: 8),
                        _pill(
                          'Venda',
                          '$totalV',
                          AppColors.success,
                          onTap: _onlyWithPerda
                              ? () {
                                  HapticFeedback.selectionClick();
                                  setState(() => _onlyWithPerda = false);
                                }
                              : null,
                        ),
                        const SizedBox(width: 8),
                        _pill('% Perda', '${pct.toStringAsFixed(1)}%', _lossColor(pct)),
                      ],
                    ),
                  ),
                  if (_onlyWithPerda)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(12, 0, 12, 6),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: AppColors.dangerSoft,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: AppColors.danger.withValues(alpha: 0.3)),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.filter_alt, size: 15, color: AppColors.danger),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                'Somente itens com Perda (${visibleItems.length} de${items.length})',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.danger,
                                ),
                              ),
                            ),
                            InkWell(
                              onTap: () => setState(() => _onlyWithPerda = false),
                              child: const Text(
                                'Mostrar todos',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.danger,
                                  decoration: TextDecoration.underline,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  Expanded(
                    child: visibleItems.isEmpty
                        ? AppEmptyState(
                            icon: _onlyWithPerda ? Icons.check_circle_outline : Icons.point_of_sale_outlined,
                            title: _onlyWithPerda
                                ? 'Nenhuma perda registrada neste dia'
                                : 'Nenhuma fornada nesta data',
                            actionLabel: _onlyWithPerda ? 'Mostrar todos os itens' : null,
                            onAction: _onlyWithPerda ? () => setState(() => _onlyWithPerda = false) : null,
                          )
                        : ListView.separated(
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            itemCount: visibleItems.length,
                            separatorBuilder: (_, _) => const Divider(height: 1),
                            itemBuilder: (_, i) {
                              final row = visibleItems[i];
                              final unitNote = row.hasCustomPackSize
                                  ? '\nUnid.: ${row.fornadaUnits} ass. • ${row.perdaUnits} perd. • ${row.vendaUnits} vend.'
                                  : '';
                              return ListTile(
                                dense: true,
                                contentPadding: EdgeInsets.zero,
                                title: Text(
                                  '${row.product.scaleCode} \vert{}${row.product.name}',
                                  style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                                ),
                                subtitle: Text(
                                  'Fornada: ${row.fornadaPacks} • Perda: ${row.perdaPacks} • Venda: ${row.vendaPacks}$unitNote',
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
    );

    if (widget.embedded) return content;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.diaRed,
        foregroundColor: Colors.white,
        title: const Text('Venda (Calculada)'),
      ),
      body: content,
    );
  }

  Widget _pill(
    String label,
    String val,
    Color color, {
    bool active = false,
    bool hintFilter = false,
    VoidCallback? onTap,
  }) {
    return Expanded(
      child: Card(
        clipBehavior: Clip.antiAlias,
        color: active ? color.withValues(alpha: 0.12) : AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(
            color: active ? color : AppColors.border,
            width: active ? 1.8 : 1,
          ),
        ),
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      label,
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: active ? FontWeight.w800 : FontWeight.w500,
                        color: active ? color : AppColors.textSecondary,
                      ),
                    ),
                    if (hintFilter) ...[
                      const SizedBox(width: 2),
                      Icon(
                        active ? Icons.filter_alt : Icons.filter_alt_outlined,
                        size: 11,
                        color: active ? color : AppColors.textSecondary,
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 2),
                Text(val, style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: color)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}