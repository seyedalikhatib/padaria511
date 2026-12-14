import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/calendar/sp_holidays_calendar.dart';
import '../../../core/theme/app_theme.dart';
import '../../../domain/services/daily_context_service.dart';
import '../../../domain/services/planner_service.dart';
import '../../../domain/services/production_service.dart';
import '../../shared/ui_kit.dart';

class PlannerScreen extends ConsumerStatefulWidget {
  const PlannerScreen({super.key});

  @override
  ConsumerState<PlannerScreen> createState() => _PlannerScreenState();
}

class _PlannerScreenState extends ConsumerState<PlannerScreen> with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  late DateTime _targetDate;
  String _expectedWeather = kWeatherNormal;
  bool _expectEveningDiscount = false;
  bool _expectChurchEvent = false;
  TimeOfDay _shiftStart = const TimeOfDay(hour: 6, minute: 0);
  bool _onlySuggested = false;
  bool _exportingPdf = false;

  final Map<String, int> _packOverrides = {};
  final Map<String, int> _bandejaOverrides = {};

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    final tomorrow = DateTime.now().add(const Duration(days: 1));
    _targetDate = DateTime(tomorrow.year, tomorrow.month, tomorrow.day);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _selectDate(DateTime dt) {
    setState(() {
      _targetDate = DateTime(dt.year, dt.month, dt.day);
      _packOverrides.clear();
      _bandejaOverrides.clear();
    });
  }

  Future<void> _pickCustomDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _targetDate,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 90)),
      locale: const Locale('pt', 'BR'),
    );
    if (picked != null) _selectDate(picked);
  }

  Future<void> _pickStartTime() async {
    final picked = await showTimePicker(context: context, initialTime: _shiftStart);
    if (picked != null) setState(() => _shiftStart = picked);
  }

  Future<void> _exportPdf(ShiftSchedulePlan plan, PlannerPlanSnapshot snap) async {
    setState(() => _exportingPdf = true);
    try {
      final path = await ref.read(plannerServiceProvider).exportShiftSheetPdf(
            targetDate: _targetDate,
            startHour: _shiftStart.hour,
            startMinute: _shiftStart.minute,
            plan: plan,
            weatherNote: snap.weatherNote,
            churchEventNote: snap.churchEventNote,
            holidayName: snap.specialDay?.name,
          );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Cronograma salvo em: $path'), backgroundColor: AppColors.success),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erro ao gerar PDF do turno: $e'), backgroundColor: AppColors.danger),
        );
      }
    } finally {
      if (mounted) setState(() => _exportingPdf = false);
    }
  }

  (Color, Color) _weatherColors(String w) => switch (w) {
        kWeatherChuva => (AppColors.weatherChuva, AppColors.weatherChuvaSoft),
        kWeatherTempestade => (AppColors.weatherTempestade, AppColors.weatherTempestadeSoft),
        kWeatherCalorIntenso => (AppColors.weatherCalorIntenso, AppColors.weatherCalorIntensoSoft),
        kWeatherFerias => (AppColors.calendarFerias, AppColors.calendarFeriasSoft),
        _ => (AppColors.weatherNormal, AppColors.weatherNormalSoft),
      };

  @override
  Widget build(BuildContext context) {
    final query = PlannerQuery(
      targetDateIso: formatIsoDate(_targetDate),
      expectedWeather: _expectedWeather,
      expectEveningDiscount: _expectEveningDiscount,
      expectChurchEvent: _expectChurchEvent,
    );
    final snapAsync = ref.watch(plannerSnapshotProvider(query));
    final service = ref.read(plannerServiceProvider);
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final upcomingDays = List.generate(7, (i) => today.add(Duration(days: i)));

    return snapAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Erro ao calcular sugestões: $e')),
      data: (snap) {
        final suggestions = snap.suggestions;
        final plan = service.buildShiftSchedule(
          suggestions: suggestions,
          packOverrides: _packOverrides,
          bandejaOverrides: _bandejaOverrides,
        );

        final totalPlannedPacks = suggestions.fold<int>(
          0,
          (sum, s) => sum + (_packOverrides[s.product.id] ?? s.suggestedPacks),
        );
        final startClock = service.formatClock(_shiftStart.hour, _shiftStart.minute, 0);

        return Column(
          children: [
            // Barra Superior: Próximos 7 dias + Clima/Calor/Férias + Evento na Igreja + Desconto Noturno + PDF
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.calendar_month_outlined, size: 18, color: AppColors.diaRed),
                        const SizedBox(width: 8),
                        Expanded(
                          child: SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              children: [
                                ...upcomingDays.map((d) {
                                  final selected = formatIsoDate(d) == formatIsoDate(_targetDate);
                                  final isHol = SpHolidaysCalendar.isSpecialDay(d);
                                  final lbl =
                                      '${kWeekdayFullNames[d.weekday - 1].substring(0, 3)} ${DateFormat('dd/MM').format(d)}${isHol ? " ★" : ""}';
                                  return Padding(
                                    padding: const EdgeInsets.only(right: 6),
                                    child: ChoiceChip(
                                      visualDensity: VisualDensity.compact,
                                      label: Text(lbl, style: const TextStyle(fontSize: 12)),
                                      selected: selected,
                                      onSelected: (_) => _selectDate(d),
                                    ),
                                  );
                                }),
                                OutlinedButton.icon(
                                  onPressed: _pickCustomDate,
                                  icon: const Icon(Icons.date_range, size: 15),
                                  label: const Text('Outra data'),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        OutlinedButton.icon(
                          onPressed: _pickStartTime,
                          icon: const Icon(Icons.access_time, size: 16),
                          label: Text('Início: $startClock'),
                        ),
                        const SizedBox(width: 8),
                        FilledButton.icon(
                          onPressed: _exportingPdf ? null : () => _exportPdf(plan, snap),
                          icon: _exportingPdf
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                )
                              : const Icon(Icons.picture_as_pdf_outlined, size: 17),
                          label: const Text('Cronograma PDF'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),

                    // Clima / Calor Intenso / Férias + Evento na Igreja + Desconto Noturno
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        const Text('Clima previsto:', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                        for (final w in [
                          kWeatherNormal,
                          kWeatherChuva,
                          kWeatherTempestade,
                          kWeatherCalorIntenso,
                          kWeatherFerias,
                        ])
                          Builder(
                            builder: (_) {
                              final (c, bg) = _weatherColors(w);
                              final sel = _expectedWeather == w;
                              return ChoiceChip(
                                visualDensity: VisualDensity.compact,
                                showCheckmark: false,
                                selectedColor: c,
                                backgroundColor: bg,
                                side: BorderSide(color: c.withValues(alpha: 0.4)),
                                label: Text(
                                  kWeatherLabels[w]!,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: sel ? Colors.white : c,
                                  ),
                                ),
                                selected: sel,
                                onSelected: (_) => setState(() {
                                  _expectedWeather = w;
                                  _packOverrides.clear();
                                  _bandejaOverrides.clear();
                                }),
                              );
                            },
                          ),
                        const SizedBox(width: 4),
                        FilterChip(
                          visualDensity: VisualDensity.compact,
                          showCheckmark: false,
                          selectedColor: AppColors.eventIgreja,
                          backgroundColor: AppColors.eventIgrejaSoft,
                          side: BorderSide(color: AppColors.eventIgreja.withValues(alpha: 0.4)),
                          avatar: Icon(
                            Icons.church_outlined,
                            size: 16,
                            color: _expectChurchEvent ? Colors.white : AppColors.eventIgreja,
                          ),
                          label: Text(
                            _expectChurchEvent ? 'Evento na Igreja: Sim' : 'Evento na Igreja',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: _expectChurchEvent ? Colors.white : AppColors.eventIgreja,
                            ),
                          ),
                          selected: _expectChurchEvent,
                          onSelected: (v) => setState(() {
                            _expectChurchEvent = v;
                            _packOverrides.clear();
                            _bandejaOverrides.clear();
                          }),
                        ),
                        FilterChip(
                          visualDensity: VisualDensity.compact,
                          avatar: Icon(
                            _expectEveningDiscount ? Icons.nightlight_round : Icons.nightlight_outlined,
                            size: 16,
                            color: _expectEveningDiscount ? AppColors.warning : AppColors.textSecondary,
                          ),
                          label: Text(
                            _expectEveningDiscount ? 'Desconto Noturno: Sim' : 'Desconto Noturno: Não',
                            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                          ),
                          selected: _expectEveningDiscount,
                          selectedColor: AppColors.warningSoft,
                          onSelected: (v) => setState(() {
                            _expectEveningDiscount = v;
                            _packOverrides.clear();
                            _bandejaOverrides.clear();
                          }),
                        ),
                        AppStatusBadge(
                          label: snap.weatherNote,
                          color: AppColors.info,
                          backgroundColor: AppColors.infoSoft,
                        ),
                        if (snap.churchEventNote != null)
                          AppStatusBadge(
                            icon: Icons.church_outlined,
                            label: snap.churchEventNote!,
                            color: AppColors.eventIgreja,
                            backgroundColor: AppColors.eventIgrejaSoft,
                          ),
                        if (_packOverrides.isNotEmpty || _bandejaOverrides.isNotEmpty)
                          TextButton(
                            onPressed: () => setState(() {
                              _packOverrides.clear();
                              _bandejaOverrides.clear();
                            }),
                            child: const Text('Restaurar Sugestão'),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),

            if (snap.specialDay != null)
              Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: AppColors.calendarFeriadoSoft,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppColors.calendarFeriado),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.celebration_outlined, size: 19, color: AppColors.calendarFeriado),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        '${snap.specialDay!.typeLabel}: ${snap.specialDay!.name} — ${snap.specialDay!.trafficNote}',
                        style: const TextStyle(
                            fontSize: 12.5, fontWeight: FontWeight.w700, color: AppColors.calendarFeriado),
                      ),
                    ),
                  ],
                ),
              ),
            if (!snap.isLearningComplete)
              Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: AppColors.infoSoft,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppColors.info.withValues(alpha: 0.4)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.school_outlined, size: 18, color: AppColors.info),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Período de Aprendizagem EWMA: ${snap.completedOperationalDays}/7 dias concluídos. '
                            'As sugestões automáticas ativam após completar 1 semana — você já pode montar o turno manualmente com + / −.',
                            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.info),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: (snap.completedOperationalDays / 7.0).clamp(0.0, 1.0),
                        minHeight: 6,
                        backgroundColor: AppColors.surface,
                        color: AppColors.info,
                      ),
                    ),
                  ],
                ),
              ),

            Container(
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.border),
              ),
              child: TabBar(
                controller: _tabController,
                labelColor: AppColors.diaRed,
                unselectedLabelColor: AppColors.textSecondary,
                indicatorColor: AppColors.diaRed,
                tabs: [
                  Tab(
                    icon: const Icon(Icons.auto_awesome_outlined, size: 18),
                    text: 'Sugestão EWMA ($totalPlannedPacks pct)',
                  ),
                  Tab(
                    icon: const Icon(Icons.schedule_outlined, size: 18),
                    text: 'Ordem de Fornada (${plan.ovenBatches.length} fornadas • 180°C → 145°C → 130°C)',
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  _buildSuggestionsTab(suggestions),
                  _buildTimetableTab(plan, service),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildSuggestionsTab(List<BakingSuggestionItem> suggestions) {
    final visible = _onlySuggested
        ? suggestions.where((s) => (_packOverrides[s.product.id] ?? s.suggestedPacks) > 0).toList()
        : suggestions;

    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Padrão EWMA de ${kWeekdayFullNames[_targetDate.weekday - 1]} (${DateFormat('dd/MM').format(_targetDate)}) • '
                'Feriados, tempestades, férias, evento na igreja, anomalias e promos isolados da base regular',
                style: AppTextStyles.bodySecondary,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 10),
            FilterChip(
              label: const Text('Apenas selecionados (> 0)'),
              selected: _onlySuggested,
              onSelected: (v) => setState(() => _onlySuggested = v),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Expanded(
          child: visible.isEmpty
              ? const AppEmptyState(
                  icon: Icons.auto_awesome_outlined,
                  title: 'Nenhum item selecionado para assar',
                  subtitle: 'Desmarque o filtro ou clique em "+" nos produtos desejados.',
                )
              : ListView.separated(
                  itemCount: visible.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 6),
                  itemBuilder: (context, index) {
                    final s = visible[index];
                    final plannedPacks = _packOverrides[s.product.id] ?? s.suggestedPacks;
                    final isPaoFrances = s.product.category == 'Pães Franceses';
                    final plannedBandejas = _bandejaOverrides[s.product.id] ??
                        (s.suggestedBandejas > 0 ? s.suggestedBandejas : (plannedPacks > 0 ? 1 : 0));

                    final hasStock = s.hasFreezerStock;
                    final hasEmb = plannedPacks == 0 || s.hasPackagingFor(plannedPacks);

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
                                  Row(
                                    children: [
                                      AppCodeChip(code: s.product.scaleCode),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          '${s.product.name} (${s.product.brand})',
                                          style: AppTextStyles.itemPrimary,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 4,
                                    children: [
                                      Text(
                                        s.sampleDays > 0
                                            ? 'Venda EWMA: ${s.avgVenda.toStringAsFixed(1).replaceAll('.', ',')} • ${s.avgLossPct.toStringAsFixed(0)}% perda • ${s.adjustmentNote}'
                                            : '${s.adjustmentNote} • ${s.profile.usesOven ? "${s.profile.tempC}°C" : "Sem forno"}',
                                        style: AppTextStyles.bodySecondary,
                                      ),
                                      if (plannedPacks > 0 && !hasStock)
                                        const Text(
                                          '• Sem estoque nos 3 freezers!',
                                          style: TextStyle(
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w700,
                                            color: AppColors.danger,
                                          ),
                                        ),
                                      if (plannedPacks > 0 && !hasEmb)
                                        Text(
                                          '• Embalagem insuficiente (${s.packagingLabel})',
                                          style: const TextStyle(
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w700,
                                            color: AppColors.warning,
                                          ),
                                        ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            if (isPaoFrances)
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Text('Band.:', style: AppTextStyles.bodySecondary),
                                  IconButton(
                                    visualDensity: VisualDensity.compact,
                                    onPressed: plannedBandejas > 0
                                        ? () => setState(() => _bandejaOverrides[s.product.id] = plannedBandejas - 1)
                                        : null,
                                    icon: const Icon(Icons.remove_circle_outline, size: 18),
                                  ),
                                  Text('$plannedBandejas', style: AppTextStyles.metricNumber()),
                                  IconButton(
                                    visualDensity: VisualDensity.compact,
                                    onPressed: () =>
                                        setState(() => _bandejaOverrides[s.product.id] = plannedBandejas + 1),
                                    icon: const Icon(Icons.add_circle_outline, size: 18),
                                  ),
                                  const SizedBox(width: 12),
                                ],
                              ),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  visualDensity: VisualDensity.compact,
                                  onPressed: plannedPacks > 0
                                      ? () => setState(() => _packOverrides[s.product.id] = plannedPacks - 1)
                                      : null,
                                  icon: const Icon(Icons.remove_circle_outline, size: 20),
                                ),
                                Container(
                                  width: 68,
                                  padding: const EdgeInsets.symmetric(vertical: 4),
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: plannedPacks > 0 ? AppColors.diaRedSoft : AppColors.surfaceSubtle,
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    '$plannedPacks pct',
                                    style: AppTextStyles.metricNumber(
                                      color: plannedPacks > 0 ? AppColors.diaRed : AppColors.textMuted,
                                    ),
                                  ),
                                ),
                                IconButton(
                                  visualDensity: VisualDensity.compact,
                                  onPressed: () => setState(() => _packOverrides[s.product.id] = plannedPacks + 1),
                                  icon: const Icon(Icons.add_circle_outline, size: 20),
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
  }

  Widget _buildTimetableTab(ShiftSchedulePlan plan, PlannerService service) {
    final startClock = service.formatClock(_shiftStart.hour, _shiftStart.minute, 0);

    if (plan.ovenBatches.isEmpty && plan.thawOnlyItems.isEmpty) {
      return AppEmptyState(
        icon: Icons.schedule_outlined,
        title: 'Nenhum produto selecionado na aba "Sugestão EWMA"',
        subtitle: 'Adicione quantidades (+) para montar automaticamente a sequência 180°C → 145°C → 130°C.',
        actionLabel: 'Ir para Sugestão EWMA',
        onAction: () => _tabController.animateTo(0),
      );
    }

    return ListView(
      children: [
        if (plan.needsClimatizadora)
          Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: AppColors.warningSoft,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppColors.warning),
            ),
            child: Row(
              children: [
                const Icon(Icons.ac_unit, size: 19, color: AppColors.warning),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Climatizadora (Pão Francês): colocar bandejas na noite anterior (20h) ou no mínimo 3h antes das $startClock.',
                    style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: AppColors.warning),
                  ),
                ),
              ],
            ),
          ),
        ...plan.ovenBatches.map((batch) {
          final bakeStart = service.formatClock(_shiftStart.hour, _shiftStart.minute, batch.startOffsetMin);
          final bakeEnd = service.formatClock(_shiftStart.hour, _shiftStart.minute, batch.bakeEndOffsetMin);
          final readyAt = service.formatClock(_shiftStart.hour, _shiftStart.minute, batch.readyOffsetMin);
          final thawAt = batch.thawStartOffsetMin != null
              ? service.formatClock(_shiftStart.hour, _shiftStart.minute, batch.thawStartOffsetMin!)
              : null;

          final (Color tempColor, Color tempBg) = switch (batch.tempC) {
            180 => (AppColors.diaRed, AppColors.diaRedSoft),
            145 || 150 => (AppColors.warning, AppColors.warningSoft),
            _ => (AppColors.info, AppColors.infoSoft),
          };

          return Card(
            margin: const EdgeInsets.only(bottom: 10),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      AppStatusBadge(
                        label:
                            'Fornada #${batch.orderNumber} • ${batch.tempC}°C • ${batch.steamCount > 0 ? "${batch.steamCount} Vapor(es)" : "Sem Vapor"}',
                        color: tempColor,
                        backgroundColor: tempBg,
                        fontSize: 12,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          batch.groupLabel,
                          style: AppTextStyles.itemPrimary,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      AppStatusBadge(
                        label: '${batch.bandejasUsed}/4 bandejas',
                        color: AppColors.textPrimary,
                        backgroundColor: AppColors.surfaceSubtle,
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 16,
                    runSpacing: 6,
                    children: [
                      if (thawAt != null)
                        _timePill(Icons.ac_unit_outlined, 'Descongelar às $thawAt (${batch.thawMinutes} min)', AppColors.info),
                      _timePill(Icons.local_fire_department_outlined, 'Forno: $bakeStart – $bakeEnd (${batch.bakeMinutes} min)', AppColors.diaRed),
                      _timePill(Icons.air_outlined, 'Descanso: ${batch.coolingMinutes} min (+5m) + Emb.: ${batch.packMinutes} min', AppColors.textSecondary),
                      _timePill(Icons.storefront_outlined, 'Vitrine às $readyAt', AppColors.success),
                    ],
                  ),
                  if (batch.items.isNotEmpty) ...[
                    const Divider(height: 16),
                    ...batch.items.map(
                      (item) => Padding(
                        padding: const EdgeInsets.symmetric(vertical: 2),
                        child: Row(
                          children: [
                            AppCodeChip(code: item.product.scaleCode, fontSize: 11),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                '${item.product.name} (${item.product.brand})',
                                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                              ),
                            ),
                            Text(
                              '${item.packs} pct${item.product.category == "Pães Franceses" ? " • ${item.bandejas} band." : ""}',
                              style: AppTextStyles.metricNumber(fontSize: 13),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          );
        }),
        if (plan.thawOnlyItems.isNotEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.cake_outlined, size: 18, color: AppColors.info),
                      SizedBox(width: 8),
                      Text(
                        'Itens Sem Forno — Descongelamento & Embalagem (Paralelo ao Turno)',
                        style: AppTextStyles.itemPrimary,
                      ),
                    ],
                  ),
                  const Divider(height: 14),
                  ...plan.thawOnlyItems.map(
                    (item) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: Row(
                        children: [
                          AppCodeChip(code: item.product.scaleCode, fontSize: 11),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text('${item.product.name} (${item.product.brand})',
                                style: const TextStyle(fontSize: 13)),
                          ),
                          Text('${item.packs} pct', style: AppTextStyles.metricNumber(fontSize: 13)),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _timePill(IconData icon, String text, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 15, color: color),
        const SizedBox(width: 4),
        Text(text, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: color)),
      ],
    );
  }
}