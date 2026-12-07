import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/app_theme.dart';
import '../../data/database/app_database.dart';
import '../../domain/services/daily_context_service.dart';
import '../../domain/services/production_service.dart';
import 'ui_kit.dart';

class DailyContextStrip extends ConsumerStatefulWidget {
  final bool compact; // true no Android (retrátil), false no Windows (expandido)

  const DailyContextStrip({super.key, this.compact = false});

  @override
  ConsumerState<DailyContextStrip> createState() => _DailyContextStripState();
}

class _DailyContextStripState extends ConsumerState<DailyContextStrip> {
  bool _yesterday = false;
  late bool _expanded;

  @override
  void initState() {
    super.initState();
    _expanded = !widget.compact;
  }

  String _activeDateIso() {
    final now = DateTime.now();
    return formatIsoDate(_yesterday ? now.subtract(const Duration(days: 1)) : now);
  }

  Future<void> _editLabNoteDialog(String dateIso, DailyContext? ctx) async {
    final ctrl = TextEditingController(text: ctx?.labNote ?? '');
    final saved = await showDialog<String?>(
      context: context,
      builder: (dCtx) => AlertDialog(
        title: Text('Nota do Dia (${_yesterday ? "Ontem" : "Hoje"})'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          maxLines: 3,
          decoration: const InputDecoration(
            hintText: 'Ex: Forno atrasou 20 min, dia de pagamento, teste de fornada...',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          if ((ctx?.labNote ?? '').isNotEmpty)
            TextButton(
              onPressed: () => Navigator.pop(dCtx, ''),
              child: const Text('Limpar', style: TextStyle(color: AppColors.danger)),
            ),
          TextButton(onPressed: () => Navigator.pop(dCtx, null), child: const Text('Cancelar')),
          FilledButton(
            onPressed: () => Navigator.pop(dCtx, ctrl.text),
            child: const Text('Salvar'),
          ),
        ],
      ),
    );

    if (saved != null) {
      await ref.read(dailyContextServiceProvider).saveContext(
            dateIso: dateIso,
            labNote: saved,
            updateLabNote: true,
          );
    }
  }

  @override
  Widget build(BuildContext context) {
    final dateIso = _activeDateIso();
    final ctxAsync = ref.watch(dailyContextByDateProvider(dateIso));
    final ctx = ctxAsync.valueOrNull;

    final weather = ctx?.weather ?? kWeatherNormal;
    final eveningDiscount = ctx?.eveningSupervisorDiscount ?? false;
    final isAnomaly = ctx?.isAnomaly ?? false;
    final anomalyReason = ctx?.anomalyReason;
    final labNote = ctx?.labNote ?? '';

    final weatherColor = switch (weather) {
      kWeatherTempestade => AppColors.danger,
      kWeatherChuva => AppColors.info,
      _ => AppColors.success,
    };
    final weatherBg = switch (weather) {
      kWeatherTempestade => AppColors.dangerSoft,
      kWeatherChuva => AppColors.infoSoft,
      _ => AppColors.successSoft,
    };

    return Card(
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: widget.compact ? 12 : 16,
          vertical: widget.compact ? 10 : 12,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Cabeçalho compacto com resumo rápido + alternador Hoje/Ontem
            InkWell(
              onTap: widget.compact ? () => setState(() => _expanded = !_expanded) : null,
              borderRadius: BorderRadius.circular(8),
              child: Row(
                children: [
                  const Icon(Icons.wb_cloudy_outlined, size: 18, color: AppColors.diaRed),
                  const SizedBox(width: 8),
                  const Text(
                    'Diário da Padaria',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
                  ),
                  const SizedBox(width: 10),
                  // Alternador Hoje / Ontem
                  ChoiceChip(
                    visualDensity: VisualDensity.compact,
                    label: const Text('Hoje', style: TextStyle(fontSize: 11.5)),
                    selected: !_yesterday,
                    onSelected: (_) => setState(() => _yesterday = false),
                  ),
                  const SizedBox(width: 4),
                  ChoiceChip(
                    visualDensity: VisualDensity.compact,
                    label: const Text('Ontem', style: TextStyle(fontSize: 11.5)),
                    selected: _yesterday,
                    onSelected: (_) => setState(() => _yesterday = true),
                  ),
                  const Spacer(),
                  if (widget.compact && !_expanded) ...[
                    AppStatusBadge(
                      label: kWeatherLabels[weather] ?? 'Normal',
                      color: weatherColor,
                      backgroundColor: weatherBg,
                      fontSize: 11,
                    ),
                    if (eveningDiscount) ...[
                      const SizedBox(width: 4),
                      const AppStatusBadge(
                        label: 'Desc. Noite',
                        color: AppColors.warning,
                        backgroundColor: AppColors.warningSoft,
                        fontSize: 11,
                      ),
                    ],
                  ],
                  if (widget.compact)
                    Icon(
                      _expanded ? Icons.expand_less : Icons.expand_more,
                      size: 20,
                      color: AppColors.textSecondary,
                    ),
                ],
              ),
            ),

            if (_expanded) ...[
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  // 1. Clima: Normal / Chuva / Tempestade
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text('Clima:', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                      const SizedBox(width: 6),
                      for (final w in [kWeatherNormal, kWeatherChuva, kWeatherTempestade]) ...[
                        ChoiceChip(
                          visualDensity: VisualDensity.compact,
                          label: Text(kWeatherLabels[w]!, style: const TextStyle(fontSize: 12)),
                          selected: weather == w,
                          onSelected: (_) {
                            HapticFeedback.selectionClick();
                            ref.read(dailyContextServiceProvider).saveContext(
                                  dateIso: dateIso,
                                  weather: w,
                                );
                          },
                        ),
                        const SizedBox(width: 4),
                      ],
                    ],
                  ),

                  // 2. Desconto Noturno (Sim / Não)
                  FilterChip(
                    visualDensity: VisualDensity.compact,
                    avatar: Icon(
                      eveningDiscount ? Icons.nightlight_round : Icons.nightlight_outlined,
                      size: 16,
                      color: eveningDiscount ? AppColors.warning : AppColors.textSecondary,
                    ),
                    label: Text(
                      eveningDiscount ? 'Desconto Noturno: Sim' : 'Desconto Noturno: Não',
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                    ),
                    selected: eveningDiscount,
                    selectedColor: AppColors.warningSoft,
                    onSelected: (v) {
                      HapticFeedback.selectionClick();
                      ref.read(dailyContextServiceProvider).saveContext(
                            dateIso: dateIso,
                            eveningDiscount: v,
                          );
                    },
                  ),

                  // 3. Anomalia (Dia atípico / equipamento quebrado)
                  FilterChip(
                    visualDensity: VisualDensity.compact,
                    avatar: Icon(
                      Icons.warning_amber_outlined,
                      size: 16,
                      color: isAnomaly ? AppColors.danger : AppColors.textSecondary,
                    ),
                    label: const Text('Anomalia', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                    selected: isAnomaly,
                    selectedColor: AppColors.dangerSoft,
                    onSelected: (v) {
                      HapticFeedback.selectionClick();
                      ref.read(dailyContextServiceProvider).saveContext(
                            dateIso: dateIso,
                            isAnomaly: v,
                            anomalyReason: v ? (anomalyReason ?? kAnomalyReasons.first) : null,
                            clearAnomalyReason: !v,
                          );
                    },
                  ),

                  // 4. Nota do Dia (Diário de Experimentos)
                  ActionChip(
                    visualDensity: VisualDensity.compact,
                    avatar: Icon(
                      labNote.isNotEmpty ? Icons.sticky_note_2 : Icons.sticky_note_2_outlined,
                      size: 16,
                      color: labNote.isNotEmpty ? AppColors.info : AppColors.textSecondary,
                    ),
                    label: Text(
                      labNote.isNotEmpty ? 'Nota: $labNote' : 'Adicionar Nota',
                      style: const TextStyle(fontSize: 12),
                      overflow: TextOverflow.ellipsis,
                    ),
                    onPressed: () => _editLabNoteDialog(dateIso, ctx),
                  ),
                ],
              ),

              // Se Anomalia estiver ativa, mostra seletor rápido de motivo (incluindo Equipamento essencial quebrado)
              if (isAnomaly) ...[
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    const Text(
                      'Motivo da anomalia:',
                      style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: AppColors.danger),
                    ),
                    for (final r in kAnomalyReasons)
                      ChoiceChip(
                        visualDensity: VisualDensity.compact,
                        label: Text(r, style: const TextStyle(fontSize: 11.5)),
                        selected: anomalyReason == r,
                        selectedColor: AppColors.dangerSoft,
                        onSelected: (_) {
                          HapticFeedback.selectionClick();
                          ref.read(dailyContextServiceProvider).saveContext(
                                dateIso: dateIso,
                                isAnomaly: true,
                                anomalyReason: r,
                              );
                        },
                      ),
                  ],
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }
}