import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../core/theme/app_theme.dart';
import '../../data/database/app_database.dart';
import '../../domain/services/daily_context_service.dart';
import '../../domain/services/production_service.dart';
import 'ui_kit.dart';

class DailyContextStrip extends ConsumerStatefulWidget {
  final bool compact;

  const DailyContextStrip({
    super.key,
    this.compact = false,
  });

  @override
  ConsumerState<DailyContextStrip> createState() => _DailyContextStripState();
}

class _DailyContextStripState extends ConsumerState<DailyContextStrip> {
  int _dayOffset = 0; // 0 = Hoje, 1 = Ontem, 2..4 = últimos 5 dias
  bool _expanded = false;
  final _noteCtrl = TextEditingController();
  String _loadedNoteDateIso = '';

  @override
  void dispose() {
    _noteCtrl.dispose();
    super.dispose();
  }

  String _selectedDateIso() {
    final target = DateTime.now().subtract(Duration(days: _dayOffset));
    return formatIsoDate(target);
  }

  String _dayChipLabel(int offset, DateTime now) {
    if (offset == 0) return 'Hoje';
    if (offset == 1) return 'Ontem';
    final dt = now.subtract(Duration(days: offset));
    final dow = DateFormat('EEE', 'pt_BR').format(dt).replaceAll('.', '');
    return '$dow ${DateFormat('dd/MM').format(dt)}';
  }

  bool _hasCustomContext(DailyContext? ctx) {
    if (ctx == null) return false;
    return ctx.weather != kWeatherNormal ||
        ctx.eveningSupervisorDiscount ||
        ctx.isAnomaly ||
        (ctx.labNote != null && ctx.labNote!.trim().isNotEmpty);
  }

  (Color, Color, IconData) _weatherStyle(String weather) => switch (weather) {
        kWeatherChuva => (AppColors.info, AppColors.infoSoft, Icons.grain),
        kWeatherTempestade => (AppColors.danger, AppColors.dangerSoft, Icons.thunderstorm_outlined),
        _ => (AppColors.success, AppColors.successSoft, Icons.wb_sunny_outlined),
      };

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final dateIso = _selectedDateIso();
    final allContexts = ref.watch(allDailyContextsStreamProvider).valueOrNull ?? [];
    final ctxMap = {for (final c in allContexts) c.dateIso: c};
    final ctx = ctxMap[dateIso];

    final weather = ctx?.weather ?? kWeatherNormal;
    final eveningDiscount = ctx?.eveningSupervisorDiscount ?? false;
    final isAnomaly = ctx?.isAnomaly ?? false;
    final anomalyReason = ctx?.anomalyReason;
    final labNote = ctx?.labNote ?? '';

    if (_loadedNoteDateIso != dateIso) {
      _loadedNoteDateIso = dateIso;
      _noteCtrl.text = labNote;
    }

    final (wColor, wBg, wIcon) = _weatherStyle(weather);
    final weatherLabel = kWeatherLabels[weather] ?? 'Normal';

    return Card(
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: widget.compact ? 12 : 16,
          vertical: widget.compact ? 10 : 12,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Cabeçalho com título, resumo atual e botão expandir
            InkWell(
              onTap: () => setState(() => _expanded = !_expanded),
              borderRadius: BorderRadius.circular(8),
              child: Row(
                children: [
                  Icon(wIcon, size: 18, color: wColor),
                  const SizedBox(width: 8),
                  const Text(
                    'Diário da Padaria',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
                  ),
                  const Spacer(),
                  AppStatusBadge(label: weatherLabel, color: wColor, backgroundColor: wBg, fontSize: 11),
                  if (eveningDiscount) ...[
                    const SizedBox(width: 6),
                    const AppStatusBadge(
                      label: 'Desc. Noturno',
                      color: AppColors.info,
                      backgroundColor: AppColors.infoSoft,
                      fontSize: 10.5,
                    ),
                  ],
                  if (isAnomaly) ...[
                    const SizedBox(width: 6),
                    const AppStatusBadge(
                      label: 'Atípico',
                      color: AppColors.danger,
                      backgroundColor: AppColors.dangerSoft,
                      fontSize: 10.5,
                    ),
                  ],
                  const SizedBox(width: 4),
                  Icon(
                    _expanded ? Icons.expand_less : Icons.expand_more,
                    size: 20,
                    color: AppColors.textSecondary,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),

            // Seletor horizontal de 5 dias (Hoje, Ontem + 3 dias anteriores)
            SizedBox(
              height: 36,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: 5,
                separatorBuilder: (_, _) => const SizedBox(width: 6),
                itemBuilder: (_, offset) {
                  final iso = formatIsoDate(now.subtract(Duration(days: offset)));
                  final selected = _dayOffset == offset;
                  final hasData = _hasCustomContext(ctxMap[iso]);
                  return ChoiceChip(
                    visualDensity: VisualDensity.compact,
                    label: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(_dayChipLabel(offset, now), style: const TextStyle(fontSize: 11.5)),
                        if (hasData) ...[
                          const SizedBox(width: 5),
                          Container(
                            width: 6,
                            height: 6,
                            decoration: BoxDecoration(
                              color: selected ? Colors.white : AppColors.diaRed,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ],
                      ],
                    ),
                    selected: selected,
                    onSelected: (_) => setState(() {
                      _dayOffset = offset;
                      _expanded = true;
                    }),
                  );
                },
              ),
            ),

            // Painel expansível de edição do contexto daquele dia
            if (_expanded) ...[
              const Divider(height: 18),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  const Text('Clima:', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                  ...kWeatherLabels.entries.map((e) {
                    return ChoiceChip(
                      visualDensity: VisualDensity.compact,
                      label: Text(e.value, style: const TextStyle(fontSize: 12)),
                      selected: weather == e.key,
                      onSelected: (_) => ref.read(dailyContextServiceProvider).saveContext(
                            dateIso: dateIso,
                            weather: e.key,
                          ),
                    );
                  }),
                ],
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 12,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  FilterChip(
                    visualDensity: VisualDensity.compact,
                    label: const Text('Desconto Noturno (24h)', style: TextStyle(fontSize: 12)),
                    selected: eveningDiscount,
                    onSelected: (v) => ref.read(dailyContextServiceProvider).saveContext(
                          dateIso: dateIso,
                          eveningDiscount: v,
                        ),
                  ),
                  FilterChip(
                    visualDensity: VisualDensity.compact,
                    label: const Text('Dia Atípico / Anomalia', style: TextStyle(fontSize: 12)),
                    selected: isAnomaly,
                    onSelected: (v) => ref.read(dailyContextServiceProvider).saveContext(
                          dateIso: dateIso,
                          isAnomaly: v,
                          anomalyReason: v ? (anomalyReason ?? kAnomalyReasons.first) : null,
                          clearAnomalyReason: !v,
                        ),
                  ),
                ],
              ),
              if (isAnomaly) ...[
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: kAnomalyReasons.map((reason) {
                    return ChoiceChip(
                      visualDensity: VisualDensity.compact,
                      label: Text(reason, style: const TextStyle(fontSize: 11.5)),
                      selected: anomalyReason == reason,
                      onSelected: (_) => ref.read(dailyContextServiceProvider).saveContext(
                            dateIso: dateIso,
                            isAnomaly: true,
                            anomalyReason: reason,
                          ),
                    );
                  }).toList(),
                ),
              ],
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _noteCtrl,
                      decoration: const InputDecoration(
                        hintText: 'Nota do dia (ex: forno atrasou, dia de pagamento)...',
                        border: OutlineInputBorder(),
                        isDense: true,
                        contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 9),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: () async {
                      await ref.read(dailyContextServiceProvider).saveContext(
                            dateIso: dateIso,
                            labNote: _noteCtrl.text,
                            updateLabNote: true,
                          );
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Diário do dia salvo.'),
                            backgroundColor: AppColors.success,
                          ),
                        );
                      }
                    },
                    child: const Text('Salvar'),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}