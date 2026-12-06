import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/calendar/sp_holidays_calendar.dart';
import '../../../core/theme/app_theme.dart';
import '../../../domain/services/planner_service.dart';
import '../../../domain/services/production_service.dart';

class PlannerScreen extends ConsumerStatefulWidget {
  const PlannerScreen({super.key});

  @override
  ConsumerState<PlannerScreen> createState() => _PlannerScreenState();
}

class _PlannerScreenState extends ConsumerState<PlannerScreen> with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  late DateTime _targetDate;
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

  void _selectDate(DateTime date) {
    setState(() {
      _targetDate = DateTime(date.year, date.month, date.day);
      _packOverrides.clear();
      _bandejaOverrides.clear();
    });
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _targetDate,
      firstDate: now,
      lastDate: now.add(const Duration(days: 365)),
      locale: const Locale('pt', 'BR'),
    );
    if (picked != null) _selectDate(picked);
  }

  Future<void> _pickStartTime() async {
    final picked = await showTimePicker(context: context, initialTime: _shiftStart);
    if (picked != null) setState(() => _shiftStart = picked);
  }

  Future<void> _showHolidaysDialog() async {
    final upcoming = SpHolidaysCalendar.upcomingFrom(DateTime.now(), count: 14);
    final brFmt = DateFormat('dd/MM/yyyy');

    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Calendário SP — Feriados & Eventos Nacionais'),
        content: SizedBox(
          width: 540,
          height: 440,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Feriados oficiais (Brasil, Estado de SP e Cidade de São Paulo) e eventos/cerimônias nacionais (ex: Carnaval) isolados do padrão de dias úteis comuns:',
                style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: ListView.separated(
                  itemCount: upcoming.length,
                  separatorBuilder: (context, index) => const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final ev = upcoming[index];
                    final isOfficial = ev.isOfficialHoliday;
                    final color = isOfficial ? AppColors.diaRed : AppColors.warning;
                    final bg = isOfficial ? AppColors.diaRedSoft : AppColors.warningSoft;

                    return ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: Container(
                        width: 92,
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: bg,
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: color),
                        ),
                        child: Text(
                          brFmt.format(ev.date),
                          style: TextStyle(
                            fontFamily: 'Consolas',
                            fontWeight: FontWeight.w800,
                            fontSize: 12,
                            color: color,
                          ),
                        ),
                      ),
                      title: Text(ev.name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                      subtitle: Text(
                        '${kWeekdayFullNames[ev.date.weekday - 1]} • ${ev.typeLabel} — ${ev.trafficNote}',
                        style: const TextStyle(fontSize: 11.5),
                      ),
                      trailing: TextButton(
                        onPressed: () {
                          Navigator.pop(ctx);
                          _selectDate(ev.date);
                        },
                        child: const Text('Planejar'),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
        actions: [
          FilledButton(onPressed: () => Navigator.pop(ctx), child: const Text('Fechar')),
        ],
      ),
    );
  }

  Future<void> _exportPdf(PlannerDayResult dayResult, ShiftSchedulePlan plan) async {
    setState(() => _exportingPdf = true);
    try {
      final path = await ref.read(plannerServiceProvider).exportShiftSheetPdf(
            targetDate: dayResult.targetDate,
            specialDay: dayResult.specialDay,
            startHour: _shiftStart.hour,
            startMinute: _shiftStart.minute,
            plan: plan,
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

  @override
  Widget build(BuildContext context) {
    final targetIso = formatIsoDate(_targetDate);
    final resultAsync = ref.watch(bakingSuggestionsProvider(targetIso));
    final service = ref.read(plannerServiceProvider);
    final shortDateFmt = DateFormat('dd/MM');
    final today = DateTime.now();
    final next7Days = List.generate(7, (i) {
      final d = today.add(Duration(days: i + 1));
      return DateTime(d.year, d.month, d.day);
    });

    return resultAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Erro ao calcular sugestões: $e')),
      data: (dayResult) {
        final suggestions = dayResult.suggestions;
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
            // Barra Superior: Próximos 7 dias (com indicador de Feriado SP) + Calendário + Início + PDF
            Card(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                child: Row(
                  children: [
                    Expanded(
                      child: Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          for (final d in next7Days) ...[
                            Builder(
                              builder: (context) {
                                final isSelected = formatIsoDate(d) == targetIso;
                                final sp = SpHolidaysCalendar.getSpecialDay(d);
                                final shortDay = kWeekdayFullNames[d.weekday - 1].substring(0, 3);
                                return ChoiceChip(
                                  avatar: sp != null
                                      ? Icon(
                                          Icons.celebration,
                                          size: 15,
                                          color: sp.isOfficialHoliday ? AppColors.diaRed : AppColors.warning,
                                        )
                                      : null,
                                  label: Text('$shortDay ${shortDateFmt.format(d)}',
                                      style: const TextStyle(fontSize: 12)),
                                  selected: isSelected,
                                  onSelected: (_) => _selectDate(d),
                                );
                              },
                            ),
                          ],
                          OutlinedButton.icon(
                            onPressed: _pickDate,
                            icon: const Icon(Icons.calendar_month_outlined, size: 16),
                            label: Text(DateFormat('dd/MM/yyyy').format(_targetDate)),
                          ),
                          OutlinedButton.icon(
                            onPressed: _showHolidaysDialog,
                            icon: const Icon(Icons.celebration_outlined, size: 16, color: AppColors.diaRed),
                            label: const Text('Feriados SP'),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    OutlinedButton.icon(
                      onPressed: _pickStartTime,
                      icon: const Icon(Icons.access_time, size: 17),
                      label: Text('Início: $startClock'),
                    ),
                    const SizedBox(width: 8),
                    if (_packOverrides.isNotEmpty || _bandejaOverrides.isNotEmpty) ...[
                      TextButton(
                        onPressed: () => setState(() {
                          _packOverrides.clear();
                          _bandejaOverrides.clear();
                        }),
                        child: const Text('Restaurar'),
                      ),
                      const SizedBox(width: 4),
                    ],
                    FilledButton.icon(
                      onPressed: _exportingPdf ? null : () => _exportPdf(dayResult, plan),
                      icon: _exportingPdf
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                            )
                          : const Icon(Icons.picture_as_pdf_outlined, size: 18),
                      label: const Text('Cronograma PDF'),
                    ),
                  ],
                ),
              ),
            ),

            // Banner de Feriado / Evento Nacional de São Paulo (se a data selecionada for especial)
            if (dayResult.specialDay != null) ...[
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                decoration: BoxDecoration(
                  color: dayResult.specialDay!.isOfficialHoliday ? AppColors.diaRedSoft : AppColors.warningSoft,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: dayResult.specialDay!.isOfficialHoliday ? AppColors.diaRed : AppColors.warning,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.celebration,
                      size: 19,
                      color: dayResult.specialDay!.isOfficialHoliday ? AppColors.diaRed : AppColors.warning,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        '${dayResult.specialDay!.typeLabel}: ${dayResult.specialDay!.name} — ${dayResult.specialDay!.trafficNote}',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: dayResult.specialDay!.isOfficialHoliday ? AppColors.diaRed : AppColors.warning,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],

            // Banner da Regra de 1 Semana Completa / Aprendizado Progressivo
            const SizedBox(height: 8),
            if (!dayResult.isFirstWeekComplete)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: AppColors.infoSoft,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppColors.info),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.hourglass_top_outlined, size: 19, color: AppColors.info),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Coletando 1ª semana completa de dados (${dayResult.daysElapsedSinceStart}/7 dias concluídos)',
                            style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: AppColors.info),
                          ),
                          const Text(
                            'As sugestões automáticas serão ativadas assim que a primeira semana completar, ficando mais precisas a cada nova semana. Você ainda pode montar o turno manualmente usando "+".',
                            style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              )
            else
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                decoration: BoxDecoration(
                  color: AppColors.successSoft,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppColors.success),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.auto_graph_outlined, size: 18, color: AppColors.success),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Aprendizado semanal ativo • ${kWeekdayFullNames[_targetDate.weekday - 1]} (${DateFormat('dd/MM/yyyy').format(_targetDate)}) • '
                        'Base histórica: ${dayResult.maxWeeksForTargetDay} semana(s) completa(s) com maior peso nas semanas recentes.',
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.success),
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 10),

            // Abas: Sugestão de Fornada | Ordem de Fornada (Cronograma do Turno)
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
                    icon: const Icon(Icons.auto_awesome_outlined),
                    text: 'Sugestão de Fornada ($totalPlannedPacks pct)',
                  ),
                  Tab(
                    icon: const Icon(Icons.schedule_outlined),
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
            Text(
              'Alvo: ${kWeekdayFullNames[_targetDate.weekday - 1]} (${DateFormat('dd/MM/yyyy').format(_targetDate)}) — ajuste com + / −',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const Spacer(),
            FilterChip(
              label: const Text('Mostrar apenas selecionados (> 0)'),
              selected: _onlySuggested,
              onSelected: (v) => setState(() => _onlySuggested = v),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Expanded(
          child: visible.isEmpty
              ? const Center(
                  child: Text(
                    'Nenhum item selecionado para assar.\nDesmarque o filtro ou clique em "+" nos produtos desejados.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppColors.textSecondary),
                  ),
                )
              : ListView.separated(
                  itemCount: visible.length,
                  separatorBuilder: (context, index) => const SizedBox(height: 6),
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
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: AppColors.background,
                                          borderRadius: BorderRadius.circular(4),
                                          border: Border.all(color: AppColors.border),
                                        ),
                                        child: Text(
                                          s.product.scaleCode,
                                          style: const TextStyle(
                                            fontFamily: 'Consolas',
                                            fontWeight: FontWeight.w700,
                                            fontSize: 12,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          '${s.product.name} (${s.product.brand})',
                                          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5),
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
                                        s.sampleWeeks > 0
                                            ? 'Média pond.: ${s.avgVenda.toStringAsFixed(1).replaceAll('.', ',')} venda • ${s.avgLossPct.toStringAsFixed(0)}% perda • ${s.adjustmentNote}'
                                            : '${s.adjustmentNote} • ${s.profile.usesOven ? "${s.profile.tempC}°C" : "Sem forno"}',
                                        style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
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
                                  const Text('Band.:', style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                                  IconButton(
                                    visualDensity: VisualDensity.compact,
                                    onPressed: plannedBandejas > 0
                                        ? () => setState(() => _bandejaOverrides[s.product.id] = plannedBandejas - 1)
                                        : null,
                                    icon: const Icon(Icons.remove_circle_outline, size: 18),
                                  ),
                                  Text('$plannedBandejas', style: const TextStyle(fontWeight: FontWeight.w700)),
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
                                    color: plannedPacks > 0 ? AppColors.diaRedSoft : AppColors.background,
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    '$plannedPacks pct',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 13.5,
                                      color: plannedPacks > 0 ? AppColors.diaRed : AppColors.textSecondary,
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
      return Center(
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.schedule_outlined, size: 42, color: AppColors.textSecondary),
                const SizedBox(height: 10),
                const Text(
                  'Nenhum produto selecionado na aba "Sugestão de Fornada".',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Adicione quantidades (+) para montar automaticamente a sequência 180°C → 145°C → 130°C.',
                  style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
                ),
                const SizedBox(height: 14),
                FilledButton(
                  onPressed: () => _tabController.animateTo(0),
                  child: const Text('Ir para Sugestão de Fornada'),
                ),
              ],
            ),
          ),
        ),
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
            145 => (AppColors.warning, AppColors.warningSoft),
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
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: tempBg,
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: tempColor),
                        ),
                        child: Text(
                          'Fornada #${batch.orderNumber} • ${batch.tempC}°C • ${batch.steamCount > 0 ? "${batch.steamCount} Vapor(es)" : "Sem Vapor"}',
                          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12, color: tempColor),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          batch.groupLabel,
                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppColors.background,
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Text(
                          '${batch.bandejasUsed}/4 bandejas',
                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 16,
                    runSpacing: 6,
                    children: [
                      if (thawAt != null)
                        _timePill(
                          Icons.ac_unit_outlined,
                          'Descongelar às $thawAt (${batch.thawMinutes} min)',
                          AppColors.info,
                        ),
                      _timePill(
                        Icons.local_fire_department_outlined,
                        'Forno: $bakeStart – $bakeEnd (${batch.bakeMinutes} min)',
                        AppColors.diaRed,
                      ),
                      _timePill(
                        Icons.air_outlined,
                        'Descanso: ${batch.coolingMinutes} min (+5m) + Emb.: ${batch.packMinutes} min',
                        AppColors.textSecondary,
                      ),
                      _timePill(
                        Icons.storefront_outlined,
                        'Vitrine às $readyAt',
                        AppColors.success,
                      ),
                    ],
                  ),
                  const Divider(height: 16),
                  ...batch.items.map(
                    (item) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: Row(
                        children: [
                          Text(
                            item.product.scaleCode,
                            style: const TextStyle(
                              fontFamily: 'Consolas',
                              fontWeight: FontWeight.w700,
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              '${item.product.name} (${item.product.brand})',
                              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                            ),
                          ),
                          Text(
                            '${item.packs} pct${item.product.category == "Pães Franceses" ? " • ${item.bandejas} band." : ""}',
                            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                          ),
                        ],
                      ),
                    ),
                  ),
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
                        style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
                      ),
                    ],
                  ),
                  const Divider(height: 14),
                  ...plan.thawOnlyItems.map(
                    (item) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: Row(
                        children: [
                          Text(
                            item.product.scaleCode,
                            style: const TextStyle(fontFamily: 'Consolas', fontSize: 12, fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text('${item.product.name} (${item.product.brand})',
                                style: const TextStyle(fontSize: 13)),
                          ),
                          Text('${item.packs} pct', style: const TextStyle(fontWeight: FontWeight.w700)),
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