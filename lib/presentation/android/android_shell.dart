import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/app_theme.dart';
import '../../data/database/database_provider.dart';
import '../../domain/services/alerts_service.dart';
import '../../domain/services/google_drive_sync_service.dart';
import 'alerts/android_alerts_screen.dart';
import 'cleaning/android_cleaning_screen.dart';
import 'dashboard/android_dashboard_screen.dart';
import 'industrial/android_industrial_screen.dart';
import 'inventory/android_inventory_screen.dart';
import 'production/android_fornada_screen.dart';
import 'production/android_perda_screen.dart';
import 'production/android_venda_screen.dart';
import 'scanner/android_smart_scanner_screen.dart';
import 'sync/android_sync_screen.dart';

class AndroidShell extends ConsumerStatefulWidget {
  const AndroidShell({super.key});

  @override
  ConsumerState<AndroidShell> createState() => _AndroidShellState();
}

class _AndroidShellState extends ConsumerState<AndroidShell> {
  int _tabIndex = 0;
  bool _isSyncing = false;

  static const _titles = ['Padaria 511', 'Fornada', 'Perda', 'Inventário', 'Mais Módulos'];

  void _pushScreen(Widget screen) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));
  }

  Future<void> _quickSyncDrive() async {
    if (_isSyncing) return;
    HapticFeedback.lightImpact();
    setState(() => _isSyncing = true);
    try {
      final res = await ref.read(googleDriveSyncServiceProvider).syncNow(pruneOldDriveBackups: false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Drive sincronizado! ${res.pulledAndMerged} registro(s) mesclados.'),
            backgroundColor: AppColors.success,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erro Google Drive: $e'),
            backgroundColor: AppColors.danger,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSyncing = false);
    }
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
          IconButton(
            tooltip: 'Scanner Inteligente (Câmera)',
            onPressed: () {
              HapticFeedback.lightImpact();
              _pushScreen(const AndroidSmartScannerScreen());
            },
            icon: const Icon(Icons.qr_code_scanner),
          ),
          IconButton(
            tooltip: 'Sincronizar Google Drive',
            onPressed: _isSyncing ? null : _quickSyncDrive,
            icon: _isSyncing
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                  )
                : const Icon(Icons.cloud_sync_outlined),
          ),
          IconButton(
            tooltip: 'Alertas',
            onPressed: () => _pushScreen(const AndroidAlertsScreen()),
            icon: Badge(
              isLabelVisible: liveAlertsCount > 0,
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
              onOpenVenda: () => _pushScreen(const AndroidVendaScreen()),
              onOpenIndustrial: () => _pushScreen(const AndroidIndustrialScreen()),
              onOpenCleaning: () => _pushScreen(const AndroidCleaningScreen()),
              onOpenAlerts: () => _pushScreen(const AndroidAlertsScreen()),
            ),
          1 => const AndroidFornadaScreen(),
          2 => const AndroidPerdaScreen(),
          3 => const AndroidInventoryScreen(),
          _ => _AndroidMoreMenu(
              liveAlertsCount: liveAlertsCount,
              onOpenScanner: () => _pushScreen(const AndroidSmartScannerScreen()),
              onOpenVenda: () => _pushScreen(const AndroidVendaScreen()),
              onOpenIndustrial: () => _pushScreen(const AndroidIndustrialScreen()),
              onOpenCleaning: () => _pushScreen(const AndroidCleaningScreen()),
              onOpenAlerts: () => _pushScreen(const AndroidAlertsScreen()),
              onOpenSync: () => _pushScreen(const AndroidSyncScreen()),
            ),
        },
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tabIndex,
        onDestinationSelected: (i) {
          HapticFeedback.selectionClick();
          setState(() => _tabIndex = i);
        },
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
  final VoidCallback onOpenScanner;
  final VoidCallback onOpenVenda;
  final VoidCallback onOpenIndustrial;
  final VoidCallback onOpenCleaning;
  final VoidCallback onOpenAlerts;
  final VoidCallback onOpenSync;

  const _AndroidMoreMenu({
    required this.liveAlertsCount,
    required this.onOpenScanner,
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
          icon: Icons.qr_code_scanner,
          color: AppColors.diaRed,
          bg: AppColors.diaRedSoft,
          title: 'Scanner Inteligente (Câmera)',
          subtitle: 'Ler EAN-13 ou etiqueta de balança (Industriais e Assados)',
          onTap: onOpenScanner,
        ),
        const SizedBox(height: 8),
        _menuTile(
          icon: Icons.point_of_sale_outlined,
          color: AppColors.success,
          bg: AppColors.successSoft,
          title: 'Venda (Fornada − Perda)',
          subtitle: 'Resumo automático de ontem e hoje com % Perda',
          onTap: onOpenVenda,
        ),
        const SizedBox(height: 8),
        _menuTile(
          icon: Icons.bakery_dining_outlined,
          color: AppColors.diaRed,
          bg: AppColors.diaRedSoft,
          title: 'Pães Industriais (DV)',
          subtitle: 'Prateleira, Catálogo por Marca, Preço Reduzido e Retirados',
          onTap: onOpenIndustrial,
        ),
        const SizedBox(height: 8),
        _menuTile(
          icon: Icons.cleaning_services_outlined,
          color: AppColors.info,
          bg: AppColors.infoSoft,
          title: 'Limpeza POP-14',
          subtitle: 'Checklists Diária, Semanal, Quinzenal, Mensal e PDF',
          onTap: onOpenCleaning,
        ),
        const SizedBox(height: 8),
        _menuTile(
          icon: Icons.notifications_active_outlined,
          color: AppColors.warning,
          bg: AppColors.warningSoft,
          title: 'Alertas & Pipeline',
          subtitle: 'Estoque crítico, pedidos e lavagem semanal de óleo',
          badgeCount: liveAlertsCount,
          onTap: onOpenAlerts,
        ),
        const SizedBox(height: 8),
        _menuTile(
          icon: Icons.cloud_sync_outlined,
          color: AppColors.textPrimary,
          bg: AppColors.background,
          title: 'Sincronização & Backup',
          subtitle: 'Google Drive (1-clique) e transferência manual .json',
          onTap: onOpenSync,
        ),
        const SizedBox(height: 20),
        Center(
          child: Text(
            'Padaria 511 • Android ${AppTheme.appVersion}',
            style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
          ),
        ),
      ],
    );
  }

  Widget _menuTile({
    required IconData icon,
    required Color color,
    required Color bg,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    int badgeCount = 0,
  }) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        onTap: onTap,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        leading: Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(10)),
          child: Icon(icon, color: color, size: 22),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5)),
        subtitle: Text(subtitle, style: const TextStyle(fontSize: 12)),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (badgeCount > 0)
              Container(
                margin: const EdgeInsets.only(right: 6),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.diaRed,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '$badgeCount',
                  style: const TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.w800),
                ),
              ),
            const Icon(Icons.chevron_right, color: AppColors.textSecondary),
          ],
        ),
      ),
    );
  }
}