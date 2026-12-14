import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/app_theme.dart';
import '../../data/database/database_provider.dart';
import '../../domain/services/alerts_service.dart';
import '../../domain/services/app_settings_service.dart';
import '../../domain/services/google_drive_sync_service.dart';
import '../../domain/services/notification_service.dart';
import '../shared/ui_kit.dart';
import 'alerts/android_alerts_screen.dart';
import 'cleaning/android_cleaning_screen.dart';
import 'dashboard/android_dashboard_screen.dart';
import 'industrial/android_industrial_screen.dart';
import 'inventory/android_inventory_screen.dart';
import 'production/android_padaria_fp_screen.dart';
import 'scanner/android_smart_scanner_screen.dart';
import 'sync/android_sync_screen.dart';

class AndroidShell extends ConsumerStatefulWidget {
  const AndroidShell({super.key});

  @override
  ConsumerState<AndroidShell> createState() => _AndroidShellState();
}

class _AndroidShellState extends ConsumerState<AndroidShell> {
  int _tabIndex = 0;
  int _fpSubTab = 0;
  int _fpSwitchTick = 0;
  int _invSubTab = 0;
  int _invSwitchTick = 0;

  static const _titles = ['Padaria 511', 'Padaria Fp', 'Industriais', 'Inventário', 'Mais'];

  void _pushScreen(Widget screen) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));
  }

  void _openScanner() {
    HapticFeedback.lightImpact();
    _pushScreen(const AndroidSmartScannerScreen());
  }

  void _openPadariaFpTab(int subTab) {
    setState(() {
      _tabIndex = 1;
      _fpSubTab = subTab;
      _fpSwitchTick++;
    });
  }

  void _openInventoryTab(int subTab) {
    setState(() {
      _tabIndex = 3;
      _invSubTab = subTab;
      _invSwitchTick++;
    });
  }

  Future<void> _quickSyncDrive() async {
    if (ref.read(syncStatusProvider).isSyncing) return;
    HapticFeedback.lightImpact();
    try {
      final res = await ref.read(googleDriveSyncServiceProvider).syncNow(pruneOldDriveBackups: false);
      await NotificationService.instance.rescheduleAll(ref.read(appDatabaseProvider));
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
    }
  }

  @override
  Widget build(BuildContext context) {
    final bootstrapAsync = ref.watch(appBootstrapProvider);
    final liveAlertsCount = ref.watch(liveAlertsProvider).valueOrNull?.length ?? 0;
    final syncStatus = ref.watch(syncStatusProvider);

    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.diaRed,
        foregroundColor: Colors.white,
        titleSpacing: AppLayout.mobileHorizontalPadding,
        title: Text(
          _titles[_tabIndex],
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 18),
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          Center(
            child: Padding(
              padding: const EdgeInsets.only(right: 4),
              child: AppSyncStatusPill(
                label: syncStatus.shortLabel,
                isSyncing: syncStatus.isSyncing,
                needsAttention: syncStatus.needsAttention,
                darkSurface: true,
                onTap: _quickSyncDrive,
              ),
            ),
          ),
          IconButton(
            tooltip: 'Scanner Inteligente (Câmera)',
            visualDensity: VisualDensity.compact,
            onPressed: _openScanner,
            icon: const Icon(Icons.qr_code_scanner, size: 22),
          ),
          IconButton(
            tooltip: 'Alertas',
            visualDensity: VisualDensity.compact,
            onPressed: () => _pushScreen(const AndroidAlertsScreen()),
            icon: Badge(
              isLabelVisible: liveAlertsCount > 0,
              label: Text('$liveAlertsCount'),
              backgroundColor: Colors.white,
              textColor: AppColors.diaRed,
              child: const Icon(Icons.notifications_active_outlined, size: 22),
            ),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: SafeArea(
        top: false,
        bottom: false,
        child: bootstrapAsync.when(
          loading: () => const Center(child: CircularProgressIndicator(color: AppColors.diaRed)),
          error: (err, _) => Center(child: Text('Erro: $err', style: const TextStyle(color: AppColors.danger))),
          data: (_) => switch (_tabIndex) {
            0 => AndroidDashboardScreen(
                onOpenScanner: _openScanner,
                onOpenPadariaFpTab: _openPadariaFpTab,
                onOpenIndustrial: () => setState(() => _tabIndex = 2),
                onOpenInventory: () => _openInventoryTab(0),
                onOpenInventoryAudit: () => _openInventoryTab(2),
                onOpenCleaning: () => _pushScreen(const AndroidCleaningScreen()),
                onOpenAlerts: () => _pushScreen(const AndroidAlertsScreen()),
              ),
            1 => AndroidPadariaFpScreen(
                initialSubTab: _fpSubTab,
                switchTick: _fpSwitchTick,
              ),
            2 => const AndroidIndustrialScreen(embedded: true),
            3 => AndroidInventoryScreen(
                initialTab: _invSubTab,
                switchTick: _invSwitchTick,
              ),
            _ => _AndroidMoreMenu(
                liveAlertsCount: liveAlertsCount,
                onOpenScanner: _openScanner,
                onOpenCleaning: () => _pushScreen(const AndroidCleaningScreen()),
                onOpenAlerts: () => _pushScreen(const AndroidAlertsScreen()),
                onOpenSync: () => _pushScreen(const AndroidSyncScreen()),
              ),
          },
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tabIndex,
        onDestinationSelected: (i) {
          HapticFeedback.selectionClick();
          setState(() => _tabIndex = i);
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard),
            label: 'Painel',
          ),
          NavigationDestination(
            icon: Icon(Icons.local_fire_department_outlined),
            selectedIcon: Icon(Icons.local_fire_department),
            label: 'Padaria Fp',
          ),
          NavigationDestination(
            icon: Icon(Icons.bakery_dining_outlined),
            selectedIcon: Icon(Icons.bakery_dining),
            label: 'Industriais',
          ),
          NavigationDestination(
            icon: Icon(Icons.inventory_2_outlined),
            selectedIcon: Icon(Icons.inventory_2),
            label: 'Inventário',
          ),
          NavigationDestination(
            icon: Icon(Icons.menu),
            label: 'Mais',
          ),
        ],
      ),
    );
  }
}

class _AndroidMoreMenu extends ConsumerWidget {
  final int liveAlertsCount;
  final VoidCallback onOpenScanner;
  final VoidCallback onOpenCleaning;
  final VoidCallback onOpenAlerts;
  final VoidCallback onOpenSync;

  const _AndroidMoreMenu({
    required this.liveAlertsCount,
    required this.onOpenScanner,
    required this.onOpenCleaning,
    required this.onOpenAlerts,
    required this.onOpenSync,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final guardrailOn = ref.watch(weekdayGuardrailEnabledProvider);

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppLayout.mobileHorizontalPadding,
        14,
        AppLayout.mobileHorizontalPadding,
        24,
      ),
      children: [
        _menuTile(
          icon: Icons.qr_code_scanner,
          color: AppColors.diaRed,
          bg: AppColors.diaRedSoft,
          title: 'Scanner Inteligente (Câmera)',
          subtitle: 'Ler EAN-13 ou balança • Caminhão, Check-in, Pós-Aberto',
          onTap: onOpenScanner,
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
          title: 'Alertas (Estoque & Validades)',
          subtitle: 'Pipeline de pedidos separado dos alertas de vencimento',
          badgeCount: liveAlertsCount,
          onTap: onOpenAlerts,
        ),
        const SizedBox(height: 8),
        _menuTile(
          icon: Icons.cloud_sync_outlined,
          color: AppColors.textPrimary,
          bg: AppColors.surfaceSubtle,
          title: 'Sincronização & Backup',
          subtitle: 'Google Drive (1-clique) e exportação .json para Downloads',
          onTap: onOpenSync,
        ),
        const SizedBox(height: 14),
        Card(
          child: SwitchListTile(
            title: const Text(
              'Aviso de Média por Dia na Fornada',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
            ),
            subtitle: const Text(
              'Exibe a média das últimas 4 semanas ao lançar Fornada (pode desativar a qualquer momento).',
              style: TextStyle(fontSize: 11.5),
            ),
            value: guardrailOn,
            onChanged: (v) => ref.read(appSettingsServiceProvider).setWeekdayGuardrailEnabled(v),
          ),
        ),
        const SizedBox(height: 20),
        Center(
          child: Text(
            'Padaria 511 • Android ${AppTheme.appVersion}',
            style: AppTextStyles.bodySecondary,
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
        title: Text(title, style: AppTextStyles.itemPrimary.copyWith(fontSize: 14.5)),
        subtitle: Text(subtitle, style: AppTextStyles.bodySecondary.copyWith(fontSize: 12)),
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
            const Icon(Icons.chevron_right, color: AppColors.textMuted),
          ],
        ),
      ),
    );
  }
}