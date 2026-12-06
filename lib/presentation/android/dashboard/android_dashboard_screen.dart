import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../../../domain/services/alerts_service.dart';
import '../../../domain/services/cleaning_service.dart';
import '../../../domain/services/production_service.dart';

class AndroidDashboardScreen extends ConsumerWidget {
  final ValueChanged<int> onSelectTab;
  final VoidCallback onOpenMore;

  const AndroidDashboardScreen({
    super.key,
    required this.onSelectTab,
    required this.onOpenMore,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = DateTime.now();
    final todayIso = formatIsoDate(now);
    final yesterdayIso = formatIsoDate(now.subtract(const Duration(days: 1)));

    final yesterdayVenda = ref.watch(vendaSummaryByDateProvider(yesterdayIso)).valueOrNull ?? [];
    final todayFornada = ref.watch(fornadaByDateProvider(todayIso)).valueOrNull ?? [];
    final todaySessions = ref.watch(sessionsByDateProvider(todayIso)).valueOrNull ?? [];
    final liveAlerts = ref.watch(liveAlertsProvider).valueOrNull ?? [];
    final allTasks = ref.watch(cleaningTasksStreamProvider).valueOrNull ?? [];
    final allLogs = ref.watch(allCleaningLogsStreamProvider).valueOrNull ?? [];
    final cleaningService = ref.read(cleaningServiceProvider);

    final yFornada = yesterdayVenda.fold<int>(0, (s, e) => s + e.fornadaPacks);
    final yPerda = yesterdayVenda.fold<int>(0, (s, e) => s + e.perdaPacks);
    final yVenda = yesterdayVenda.fold<int>(0, (s, e) => s + e.vendaPacks);
    final yLossPct = yFornada > 0 ? (yPerda / yFornada) * 100.0 : 0.0;

    final tPacks = todayFornada.fold<int>(0, (s, e) => s + e.retailPacksQty);
    final tBandejas = todayFornada.fold<int>(0, (s, e) => s + e.bandejasQty);

    final criticalCount = liveAlerts.where((a) => a.severity == AlertSeverity.critico).length;

    final dailyTasks = allTasks.where((t) => t.frequency == 'diaria').toList();
    final dailyDone = dailyTasks.where((t) {
      final log = cleaningService.findRelevantLog(task: t, allLogs: allLogs, selectedDate: now);
      return log?.status == kCleaningStatusDone;
    }).length;
    final cleanProgress = dailyTasks.isEmpty ? 0.0 : dailyDone / dailyTasks.length;

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        // 2x2 Grid de KPIs
        Row(
          children: [
            Expanded(
              child: _MobileKpiCard(
                title: 'Venda Ontem',
                value: '$yVenda pct',
                subtitle: yFornada == 0
                    ? 'Sem fornada'
                    : 'Perda: ${yLossPct.toStringAsFixed(1).replaceAll('.', ',')}%',
                icon: Icons.point_of_sale_outlined,
                color: yLossPct > 20 ? AppColors.danger : AppColors.success,
                bgColor: yLossPct > 20 ? AppColors.dangerSoft : AppColors.successSoft,
                onTap: onOpenMore,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _MobileKpiCard(
                title: 'Fornada Hoje',
                value: '$tPacks pct',
                subtitle: '${todaySessions.length} sess. • ${tBandejas}b PF',
                icon: Icons.local_fire_department_outlined,
                color: AppColors.diaRed,
                bgColor: AppColors.diaRedSoft,
                onTap: () => onSelectTab(1),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _MobileKpiCard(
                title: 'Alertas',
                value: '${liveAlerts.length}',
                subtitle: '$criticalCount crítico(s)',
                icon: Icons.notifications_active_outlined,
                color: criticalCount > 0 ? AppColors.danger : AppColors.warning,
                bgColor: criticalCount > 0 ? AppColors.dangerSoft : AppColors.warningSoft,
                onTap: onOpenMore,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _MobileKpiCard(
                title: 'POP-14 Hoje',
                value: '$dailyDone/${dailyTasks.length}',
                subtitle: dailyDone == dailyTasks.length && dailyTasks.isNotEmpty
                    ? '100% concluído'
                    : 'Diária pendente',
                icon: Icons.cleaning_services_outlined,
                color: dailyDone == dailyTasks.length && dailyTasks.isNotEmpty
                    ? AppColors.success
                    : AppColors.info,
                bgColor: dailyDone == dailyTasks.length && dailyTasks.isNotEmpty
                    ? AppColors.successSoft
                    : AppColors.infoSoft,
                progress: cleanProgress,
                onTap: onOpenMore,
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),

        // Ações Rápidas de Piso
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Ações Rápidas', style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () => onSelectTab(1),
                        icon: const Icon(Icons.local_fire_department, size: 18),
                        label: const Text('Fornada'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => onSelectTab(2),
                        icon: const Icon(Icons.delete_outline, size: 18, color: AppColors.danger),
                        label: const Text('Perda'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => onSelectTab(3),
                        icon: const Icon(Icons.inventory_2_outlined, size: 18),
                        label: const Text('Inventário'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: onOpenMore,
                        icon: const Icon(Icons.grid_view_outlined, size: 18),
                        label: const Text('Mais Módulos'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),

        // Top 5 Alertas Prioritários
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.priority_high, size: 18, color: AppColors.diaRed),
                    const SizedBox(width: 6),
                    Text('Alertas Prioritários', style: Theme.of(context).textTheme.titleMedium),
                  ],
                ),
                const Divider(height: 16),
                if (liveAlerts.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 16),
                    child: Center(
                      child: Text(
                        'Nenhum alerta pendente no momento.',
                        style: TextStyle(color: AppColors.textSecondary),
                      ),
                    ),
                  )
                else
                  ...liveAlerts.take(5).map((alert) {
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
                        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      subtitle: Text(
                        alert.detail,
                        style: const TextStyle(fontSize: 11.5),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    );
                  }),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _MobileKpiCard extends StatelessWidget {
  final String title;
  final String value;
  final String subtitle;
  final IconData icon;
  final Color color;
  final Color bgColor;
  final double? progress;
  final VoidCallback onTap;

  const _MobileKpiCard({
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
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(color: bgColor, borderRadius: BorderRadius.circular(7)),
                    child: Icon(icon, color: color, size: 17),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      title,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                value,
                style: TextStyle(fontSize: 21, fontWeight: FontWeight.w800, color: color),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              if (progress != null) ...[
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 5,
                    backgroundColor: AppColors.background,
                    color: color,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}