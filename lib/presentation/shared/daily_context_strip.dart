import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../core/calendar/sp_holidays_calendar.dart';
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

  DateTime _selectedDate() => DateTime.now().subtract(Duration(days: _dayOffset));

  String _dayChipLabel(int offset, DateTime now) {
    if (offset == 0) return 'Hoje';
    if (offset == 1) return 'Ontem';
    final dt = now.subtract(Duration(days: offset));
    final dow = DateFormat('EEE', 'pt_BR').format(dt).replaceAll('.', '');
    return '$dow${DateFormat('dd/MM').format(dt)}';
  }

  bool _hasCustomContext(DailyContext? ctx) {
    if (ctx == null) return false;
    return ctx.weather != kWeatherNormal ||
        ctx.isChurchEvent ||
        ctx.eveningSupervisorDiscount ||
        ctx.isAnomaly ||
        (ctx.labNote != null && ctx.labNote!.trim().isNotEmpty);
  }

  (Color, Color, IconData) _weatherStyle(String weather) => switch (weather) {
        kWeatherChuva => (AppColors.weatherChuva, AppColors.weatherChuvaSoft, Icons.grain),
        kWeatherTempestade => (
            AppColors.weatherTempestade,
            AppColors.weatherTempestadeSoft,
            Icons.thunderstorm_outlined,
          ),
        kWeatherCalorIntenso => (
            AppColors.weatherCalorIntenso,
            AppColors.weatherCalorIntensoSoft,
            Icons.local_fire_department_outlined,
          ),
        kWeatherFerias => (
            AppColors.calendarFerias,
            AppColors.calendarFeriasSoft,
            Icons.beach_access_outlined,
          ),
        _ => (AppColors.weatherNormal, AppColors.weatherNormalSoft, Icons.wb_sunny_outlined),
      };

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final selectedDt = _selectedDate();
    final dateIso = formatIsoDate(selectedDt);
    final specialDay = SpHolidaysCalendar.getSpecialDay(selectedDt);
    final allContexts = ref.watch(allDailyContextsStreamProvider).valueOrNull ?? [];
    final ctxMap = {for (final c in allContexts) c.dateIso: c};
    final ctx = ctxMap[dateIso];

    final weather = ctx?.weather ?? kWeatherNormal;
    final isChurchEvent = ctx?.isChurchEvent ?? false;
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
            // Cabeçalho com título, selos ativos e botão expandir
            InkWell(
              onTap: () => setState(() => _expanded = !_expanded),
              borderRadius: BorderRadius.circular(8),
              child: Row(
                children: [
                  Icon(wIcon, size: 18, color: wColor),
                  const SizedBox(width: 8),
                  const Text('Diário da Padaria', style: AppTextStyles.itemPrimary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: Wrap(
                        spacing: 5,
                        runSpacing: 4,
                        alignment: WrapAlignment.end,
                        children: [
                          AppStatusBadge(
                            label: weatherLabel,
                            color: wColor,
                            backgroundColor: wBg,
                            fontSize: 10.5,
                          ),
                          if (isChurchEvent)
                            const AppStatusBadge(
                              icon: Icons.church_outlined,
                              label: 'Igreja',
                              color: AppColors.eventIgreja,
                              backgroundColor: AppColors.eventIgrejaSoft,
                              fontSize: 10.5,
                            ),
                          if (specialDay != null)
                            const AppStatusBadge(
                              label: 'Feriado SP',
                              color: AppColors.calendarFeriado,
                              backgroundColor: AppColors.calendarFeriadoSoft,
                              fontSize: 10.5,
                            ),
                          if (eveningDiscount)
                            const AppStatusBadge(
                              label: 'Desc. Noite',
                              color: AppColors.info,
                              backgroundColor: AppColors.infoSoft,
                              fontSize: 10.5,
                            ),
                          if (isAnomaly)
                            const AppStatusBadge(
                              label: 'Atípico',
                              color: AppColors.danger,
                              backgroundColor: AppColors.dangerSoft,
                              fontSize: 10.5,
                            ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Icon(
                    _expanded ? Icons.expand_less : Icons.expand_more,
                    size: 20,
                    color: AppColors.textMuted,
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
                  final dt = now.subtract(Duration(days: offset));
                  final iso = formatIsoDate(dt);
                  final selected = _dayOffset == offset;
                  final dayCtx = ctxMap[iso];
                  final hasData = _hasCustomContext(dayCtx) || SpHolidaysCalendar.isSpecialDay(dt);
                  final dotColor = selected
                      ? Colors.white
                      : (dayCtx?.isChurchEvent == true)
                          ? AppColors.eventIgreja
                          : (dayCtx != null && dayCtx.weather != kWeatherNormal)
                              ? _weatherStyle(dayCtx.weather).$1
                              : SpHolidaysCalendar.isSpecialDay(dt)
                                  ? AppColors.calendarFeriado
                                  : AppColors.diaRed;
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
                            decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle),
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
              if (specialDay != null) ...[
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: AppStatusBadge(
                    icon: Icons.event_outlined,
                    label: '${specialDay.typeLabel}:${specialDay.name}',
                    color: AppColors.calendarFeriado,
                    backgroundColor: AppColors.calendarFeriadoSoft,
                    fontSize: 11,
                  ),
                ),
              ],
              Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  const Text('Clima / Temperatura:', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                  ...kWeatherLabels.entries.map((e) {
                    final (c, bg, ic) = _weatherStyle(e.key);
                    final isSel = weather == e.key;
                    return ChoiceChip(
                      visualDensity: VisualDensity.compact,
                      showCheckmark: false,
                      selectedColor: c,
                      backgroundColor: bg,
                      side: BorderSide(color: c.withValues(alpha: 0.4)),
                      avatar: Icon(ic, size: 15, color: isSel ? Colors.white : c),
                      label: Text(
                        e.value,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: isSel ? Colors.white : c,
                        ),
                      ),
                      selected: isSel,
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
                spacing: 10,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  FilterChip(
                    visualDensity: VisualDensity.compact,
                    showCheckmark: false,
                    selectedColor: AppColors.eventIgreja,
                    backgroundColor: AppColors.eventIgrejaSoft,
                    side: BorderSide(color: AppColors.eventIgreja.withValues(alpha: 0.4)),
                    avatar: Icon(
                      Icons.church_outlined,
                      size: 15,
                      color: isChurchEvent ? Colors.white : AppColors.eventIgreja,
                    ),
                    label: Text(
                      'Evento na Igreja',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: isChurchEvent ? Colors.white : AppColors.eventIgreja,
                      ),
                    ),
                    selected: isChurchEvent,
                    onSelected: (v) => ref.read(dailyContextServiceProvider).saveContext(
                          dateIso: dateIso,
                          isChurchEvent: v,
                        ),
                  ),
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
                        hintText: 'Nota do dia (ex: missa especial, forno atrasou, dia de pagamento)...',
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