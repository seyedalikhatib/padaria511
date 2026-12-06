import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/app_theme.dart';
import '../../data/database/database_provider.dart';
import '../../domain/services/alerts_service.dart';
import 'alerts/android_alerts_screen.dart';
import 'cleaning/android_cleaning_screen.dart';
import 'dashboard/android_dashboard_screen.dart';
import 'industrial/android_industrial_screen.dart';
import 'inventory/android_inventory_screen.dart';
import 'production/android_fornada_screen.dart';
import 'production/android_perda_screen.dart';
import 'production/android_venda_screen.dart';
import 'sync/android_sync_screen.dart';

class AndroidShell extends ConsumerStatefulWidget {
  const AndroidShell({super.key});

  @override
  ConsumerState<AndroidShell> createState() => _AndroidShellState();
}

class _AndroidShellState extends ConsumerState<AndroidShell> {
  int _tabIndex = 0;

  static const _titles = ['Padaria 511', 'Fornada', 'Perda', 'Inventário', 'Mais Módulos'];

  void _openPage(Widget page) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));
  }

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
            IconButton(
              tooltip: 'Ver Alertas',
              onPressed: () => _openPage(const AndroidAlertsScreen()),
              icon: Badge(
                label: Text('$liveAlertsCount'),
                backgroundColor: Colors.white,
                textColor: AppColors.diaRed,
                child: const Icon(Icons.notifications_active_outlined),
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
          3 => const AndroidInventoryScreen(),
          _ => _AndroidMoreMenu(
              liveAlertsCount: liveAlertsCount,
              onOpenVenda: () => _openPage(const AndroidVendaScreen()),
              onOpenIndustrial: () => _openPage(const AndroidIndustrialScreen()),
              onOpenCleaning: () => _openPage(const AndroidCleaningScreen()),
              onOpenAlerts: () => _openPage(const AndroidAlertsScreen()),
              onOpenSync: () => _openPage(const AndroidSyncScreen()),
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

class _AndroidMoreMenu extends StatelessWidget {
  final int liveAlertsCount;
  final VoidCallback onOpenVenda;
  final VoidCallback onOpenIndustrial;
  final VoidCallback onOpenCleaning;
  final VoidCallback onOpenAlerts;
  final VoidCallback onOpenSync;

  const _AndroidMoreMenu({
    required this.liveAlertsCount,
    required this.onOpenVenda,
    required this.onOpenIndustrial,
    required this.onOpenCleaning,
    required this.onOpenAlerts,
    required this.onOpenSync,
  });

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        _menuTile(
          icon: Icons.cloud_sync_outlined,
          color: AppColors.diaRed,
          title: 'Sincronização (Google Drive & JSON)',
          subtitle: 'Sincronizar com Windows (padaria_511_data/) ou backup manual',
          onTap: onOpenSync,
        ),
        _menuTile(
          icon: Icons.point_of_sale_outlined,
          color: AppColors.success,
          title: 'Venda (Calculada)',
          subtitle: 'Cálculo automático Fornada − Perda por dia',
          onTap: onOpenVenda,
        ),
        _menuTile(
          icon: Icons.bakery_dining_outlined,
          color: AppColors.warning,
          title: 'Pães Industriais (DV)',
          subtitle: 'Controle de prateleira, Preço Reduzido e Retirada',
          onTap: onOpenIndustrial,
        ),
        _menuTile(
          icon: Icons.cleaning_services_outlined,
          color: AppColors.info,
          title: 'Limpeza (POP-14)',
          subtitle: 'Diária, Semanal, Quinzenal, Mensal + PDF Auditoria',
          onTap: onOpenCleaning,
        ),
        _menuTile(
          icon: Icons.notifications_active_outlined,
          color: AppColors.diaRed,
          title: 'Alertas & Pipeline de Pedidos',
          subtitle: liveAlertsCount > 0
              ? '$liveAlertsCount alerta(s) ativo(s) • Aviso, Pedido e Resolvidos'
              : 'Tudo sob controle • Pipeline e Resolvidos',
          onTap: onOpenAlerts,
        ),
      ],
    );
  }

  Widget _menuTile({
    required IconData icon,
    required Color color,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: color.withValues(alpha: 0.14),
          child: Icon(icon, color: color),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5)),
        subtitle: Text(subtitle, style: const TextStyle(fontSize: 12)),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}