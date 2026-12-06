import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/app_theme.dart';
import '../../data/database/database_provider.dart';
import '../../domain/services/alerts_service.dart';
import 'dashboard/android_dashboard_screen.dart';
import 'production/android_fornada_screen.dart';
import 'production/android_perda_screen.dart';

class AndroidShell extends ConsumerStatefulWidget {
  const AndroidShell({super.key});

  @override
  ConsumerState<AndroidShell> createState() => _AndroidShellState();
}

class _AndroidShellState extends ConsumerState<AndroidShell> {
  int _tabIndex = 0;

  static const _titles = ['Padaria 511', 'Fornada', 'Perda', 'Inventário', 'Mais Módulos'];

  @override
  Widget build(BuildContext context) {
    final bootstrapAsync = ref.watch(appBootstrapProvider);
    final liveAlertsCount = ref.watch(liveAlertsProvider).valueOrNull?.length ?? 0;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.diaRed,
        foregroundColor: Colors.white,
        title: Text(_titles[_tabIndex], style: const TextStyle(fontWeight: FontWeight.w700)),
        actions: [
          if (liveAlertsCount > 0)
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: Center(
                child: Badge(
                  label: Text('$liveAlertsCount'),
                  backgroundColor: Colors.white,
                  textColor: AppColors.diaRed,
                  child: const Icon(Icons.notifications_active_outlined),
                ),
              ),
            ),
        ],
      ),
      body: bootstrapAsync.when(
        loading: () => const Center(child: CircularProgressIndicator(color: AppColors.diaRed)),
        error: (err, _) => Center(child: Text('Erro: $err', style: const TextStyle(color: AppColors.danger))),
        data: (_) => switch (_tabIndex) {
          0 => AndroidDashboardScreen(
              onSelectTab: (i) => setState(() => _tabIndex = i),
              onOpenMore: () => setState(() => _tabIndex = 4),
            ),
          1 => const AndroidFornadaScreen(),
          2 => const AndroidPerdaScreen(),
          3 => const _Phase2BPlaceholder(label: 'Inventário Mobile (+ PDFs Corporativo e Equipe)'),
          _ => const _Phase2BPlaceholder(
              label: 'Venda • Pães Industriais • Limpeza POP-14 • Alertas',
            ),
        },
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tabIndex,
        onDestinationSelected: (i) => setState(() => _tabIndex = i),
        destinations: [
          const NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard),
            label: 'Painel',
          ),
          const NavigationDestination(
            icon: Icon(Icons.local_fire_department_outlined),
            selectedIcon: Icon(Icons.local_fire_department),
            label: 'Fornada',
          ),
          const NavigationDestination(
            icon: Icon(Icons.delete_outline),
            selectedIcon: Icon(Icons.delete),
            label: 'Perda',
          ),
          const NavigationDestination(
            icon: Icon(Icons.inventory_2_outlined),
            selectedIcon: Icon(Icons.inventory_2),
            label: 'Inventário',
          ),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: liveAlertsCount > 0,
              label: Text('$liveAlertsCount'),
              child: const Icon(Icons.menu),
            ),
            label: 'Mais',
          ),
        ],
      ),
    );
  }
}

class _Phase2BPlaceholder extends StatelessWidget {
  final String label;
  const _Phase2BPlaceholder({required this.label});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(
          '$label\n\nSerá conectado na próxima etapa (Fase 2B).',
          textAlign: TextAlign.center,
          style: const TextStyle(color: AppColors.textSecondary),
        ),
      ),
    );
  }
}