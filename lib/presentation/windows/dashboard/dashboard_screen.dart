import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/database/database_provider.dart';
import '../../../domain/services/alerts_service.dart';
import '../../../domain/services/cleaning_service.dart';
import '../../../domain/services/production_service.dart';
import '../../shared/daily_context_strip.dart';

class DashboardScreen extends ConsumerWidget {
  final String itemFilePath;
  final ValueChanged<int> onNavigate;

  const DashboardScreen({
    super.key,
    required this.itemFilePath,
    required this.onNavigate,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = DateTime.now();
    final todayIso = formatIsoDate(now);
    final yesterdayIso = formatIsoDate(now.subtract(const Duration(days: 1)));

    final yesterdayVendaAsync = ref.watch(vendaSummaryByDateProvider(yesterdayIso));
    final todayFornadaAsync = ref.watch(fornadaByDateProvider(todayIso));
    final todaySessionsAsync = ref.watch(sessionsByDateProvider(todayIso));
    final liveAlertsAsync = ref.watch(liveAlertsProvider);
    final pipelineAsync = ref.watch(stockAlertsStreamProvider);
    final cleaningTasksAsync = ref.watch(cleaningTasksStreamProvider);
    final cleaningLogsAsync = ref.watch(allCleaningLogsStreamProvider);
    final catalogAsync = ref.watch(catalogSummaryProvider);
    final cleaningService = ref.read(cleaningServiceProvider);

    // 1. Venda de Ontem
    final yItems = yesterdayVendaAsync.valueOrNull ?? [];
    final yFornada = yItems.fold<int>(0, (s, e) => s + e.fornadaPacks);
    final yPerda = yItems.fold<int>(0, (s, e) => s + e.perdaPacks);
    final yVenda = yItems.fold<int>(0, (s, e) => s + e.vendaPacks);
    final yLossPct = yFornada > 0 ? (yPerda / yFornada) * 100.0 : 0.0;

    // 2. Fornada de Hoje
    final tEntries = todayFornadaAsync.valueOrNull ?? [];
    final tSessions = todaySessionsAsync.valueOrNull ?? [];
    final tPacks = tEntries.fold<int>(0, (s, e) => s + e.retailPacksQty);
    final tBandejas = tEntries.fold<int>(0, (s, e) => s + e.bandejasQty);

    // 3. Alertas Ativos & Pipeline
    final liveAlerts = liveAlertsAsync.valueOrNull ?? [];
    final criticalCount = liveAlerts.where((a) => a.severity == AlertSeverity.critico).length;
    final openPipelineCount =
        (pipelineAsync.valueOrNull ?? []).where((a) => a.status != kAlertStatusResolvido).length;

    // 4. Limpeza POP-14 (Hoje)
    final allTasks = cleaningTasksAsync.valueOrNull ?? [];
    final allLogs = cleaningLogsAsync.valueOrNull ?? [];
    final dailyTasks = allTasks.where((t) => t.frequency == 'diaria').toList();
    final dailyDone = dailyTasks.where((t) {
      final log = cleaningService.findRelevantLog(task: t, allLogs: allLogs, selectedDate: now);
      return log?.status == kCleaningStatusDone;
    }).length;
    final cleaningProgress = dailyTasks.isEmpty ? 0.0 : dailyDone / dailyTasks.length;

    return ListView(
      children: [
        // Diário da Padaria (Clima, Desconto Noturno, Anomalia, Nota do Dia)
        const DailyContextStrip(compact: false),
        const SizedBox(height: 14),

        // Linha Superior: 4 Cards Principais do Painel
        Row(
          children: [
            _DashboardMetricCard(
              title: 'Venda de Ontem',
              value: '$yVenda pct',
              subtitle: yFornada == 0
                  ? 'Sem fornada registrada ontem'
                  : 'Fornada: $yFornada • Perda: $yPerda (${yLossPct.toStringAsFixed(1).replaceAll('.', ',')}%)',
              icon: Icons.point_of_sale_outlined,
              color: yLossPct > 20 ? AppColors.danger : AppColors.success,
              bgColor: yLossPct > 20 ? AppColors.dangerSoft : AppColors.successSoft,
              onTap: () => onNavigate(3),
            ),
            const SizedBox(width: 14),
            _DashboardMetricCard(
              title: 'Fornada de Hoje',
              value: '$tPacks pct',
              subtitle: tSessions.isEmpty
                  ? 'Nenhuma sessão lançada hoje'
                  : '${tSessions.length} sessão(ões) • $tBandejas bandejas (Pão Francês)',
              icon: Icons.local_fire_department_outlined,
              color: AppColors.diaRed,
              bgColor: AppColors.diaRedSoft,
              onTap: () => onNavigate(1),
            ),
            const SizedBox(width: 14),
            _DashboardMetricCard(
              title: 'Alertas & Pedidos',
              value: '${liveAlerts.length}',
              subtitle: '$criticalCount crítico(s) • $openPipelineCount no Pipeline',
              icon: Icons.notifications_active_outlined,
              color: criticalCount > 0 ? AppColors.danger : AppColors.warning,
              bgColor: criticalCount > 0 ? AppColors.dangerSoft : AppColors.warningSoft,
              onTap: () => onNavigate(7),
            ),
            const SizedBox(width: 14),
            _DashboardMetricCard(
              title: 'Limpeza POP-14 (Hoje)',
              value: '$dailyDone / ${dailyTasks.length}',
              subtitle: dailyDone == dailyTasks.length && dailyTasks.isNotEmpty
                  ? 'Rotina diária 100% concluída'
                  : 'Tarefas diárias pendentes',
              icon: Icons.cleaning_services_outlined,
              color: dailyDone == dailyTasks.length && dailyTasks.isNotEmpty
                  ? AppColors.success
                  : AppColors.info,
              bgColor: dailyDone == dailyTasks.length && dailyTasks.isNotEmpty
                  ? AppColors.successSoft
                  : AppColors.infoSoft,
              progress: cleaningProgress,
              onTap: () => onNavigate(6),
            ),
          ],
        ),
        const SizedBox(height: 18),

        // Linha Intermediária: Alertas Prioritários (Esquerda) + Ações Rápidas & Catálogo (Direita)
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 3,
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.priority_high, size: 20, color: AppColors.diaRed),
                          const SizedBox(width: 6),
                          Text('Alertas Prioritários', style: Theme.of(context).textTheme.titleMedium),
                          const Spacer(),
                          TextButton(
                            onPressed: () => onNavigate(7),
                            child: const Text('Ver todos'),
                          ),
                        ],
                      ),
                      const Divider(height: 16),
                      if (liveAlerts.isEmpty)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 28),
                          child: Center(
                            child: Text(
                              'Nenhum alerta pendente no momento.',
                              style: TextStyle(color: AppColors.textSecondary),
                            ),
                          ),
                        )
                      else
                        ...liveAlerts.take(6).map((alert) {
                          final color = switch (alert.severity) {
                            AlertSeverity.critico => AppColors.danger,
                            AlertSeverity.urgente => AppColors.warning,
                            AlertSeverity.atencao => const Color(0xFF9A3412),
                            AlertSeverity.aviso => AppColors.info,
                          };
                          return ListTile(
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                            leading: Icon(Icons.circle, size: 10, color: color),
                            title: Text(
                              alert.title,
                              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5),
                              overflow: TextOverflow.ellipsis,
                            ),
                            subtitle: Text(
                              alert.detail,
                              style: const TextStyle(fontSize: 12),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            trailing: TextButton(
                              onPressed: () => onNavigate(7),
                              child: const Text('Abrir'),
                            ),
                          );
                        }),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              flex: 2,
              child: Column(
                children: [
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Ações Rápidas', style: Theme.of(context).textTheme.titleMedium),
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              FilledButton.icon(
                                onPressed: () => onNavigate(1),
                                icon: const Icon(Icons.local_fire_department_outlined, size: 17),
                                label: const Text('Lançar Fornada'),
                              ),
                              OutlinedButton.icon(
                                onPressed: () => onNavigate(2),
                                icon: const Icon(Icons.delete_outline, size: 17),
                                label: const Text('Lançar Perda'),
                              ),
                              OutlinedButton.icon(
                                onPressed: () => onNavigate(4),
                                icon: const Icon(Icons.inventory_2_outlined, size: 17),
                                label: const Text('Inventário / CD'),
                              ),
                              OutlinedButton.icon(
                                onPressed: () => onNavigate(5),
                                icon: const Icon(Icons.bakery_dining_outlined, size: 17),
                                label: const Text('Pães Industriais'),
                              ),
                              OutlinedButton.icon(
                                onPressed: () => onNavigate(6),
                                icon: const Icon(Icons.cleaning_services_outlined, size: 17),
                                label: const Text('POP-14 Limpeza'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.storage_outlined, size: 18, color: AppColors.success),
                              const SizedBox(width: 8),
                              Text('Base Local (${AppTheme.appVersion})', style: Theme.of(context).textTheme.titleMedium),
                            ],
                          ),
                          const SizedBox(height: 10),
                          catalogAsync.when(
                            loading: () => const SizedBox.shrink(),
                            error: (_, _) => const SizedBox.shrink(),
                            data: (stats) => Text(
                              '${stats['productsActive']} produtos ativos • ${stats['consumables']} consumíveis • ${stats['cleaningTasks']} tarefas POP-14',
                              style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
                            ),
                          ),
                          const SizedBox(height: 10),
                          const Text(
                            'Arquivo editável sincronizado em 2 vias:',
                            style: TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
                          ),
                          const SizedBox(height: 2),
                          SelectableText(
                            itemFilePath,
                            style: const TextStyle(
                              fontFamily: 'Consolas',
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _DashboardMetricCard extends StatelessWidget {
  final String title;
  final String value;
  final String subtitle;
  final IconData icon;
  final Color color;
  final Color bgColor;
  final double? progress;
  final VoidCallback onTap;

  const _DashboardMetricCard({
    required this.title,
    required this.value,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.bgColor,
    this.progress,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: bgColor,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(icon, color: color, size: 20),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        title,
                        style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: AppColors.textSecondary),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  value,
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(color: color),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                if (progress != null) ...[
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: progress,
                      minHeight: 6,
                      backgroundColor: AppColors.background,
                      color: color,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}