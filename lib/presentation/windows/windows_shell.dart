import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import '../../core/theme/app_theme.dart';
import '../../data/database/database_provider.dart';
import '../../domain/services/alerts_service.dart';
import '../../domain/services/google_drive_sync_service.dart';
import 'alerts/alerts_screen.dart';
import 'analytics/analytics_screen.dart';
import 'cleaning/cleaning_screen.dart';
import 'dashboard/dashboard_screen.dart';
import 'industrial/industrial_breads_screen.dart';
import 'inventory/inventory_screen.dart';
import 'planner/planner_screen.dart';
import 'production/padaria_fp_screen.dart';
import 'scanner/label_scanner_screen.dart';
import 'settings/settings_screen.dart';

class _NavItem {
  final String label;
  final IconData icon;
  final String subtitle;
  final String group;

  const _NavItem(this.label, this.icon, this.subtitle, this.group);
}

class WindowsShell extends ConsumerStatefulWidget {
  const WindowsShell({super.key});

  @override
  ConsumerState<WindowsShell> createState() => _WindowsShellState();
}

class _WindowsShellState extends ConsumerState<WindowsShell> {
  int _selectedIndex = 0;
  int _fpSubTab = 0;
  int _fpSwitchTick = 0;
  int _invSubTab = 0;
  int _invSwitchTick = 0;
  bool _sidebarCollapsed = false;
  bool _isReloading = false;
  bool _isSyncingDrive = false;
  DateTime? _lastSyncAt;

  static const List<_NavItem> _navItems = [
    // Grupo 1: Operação (idêntico ao Android!)
    _NavItem('Painel', Icons.dashboard_outlined, 'Resumo operacional da Loja 511', 'OPERAÇÃO'),
    _NavItem('Padaria Fp', Icons.local_fire_department_outlined, 'Fornada, Perda e Venda (produção própria)', 'OPERAÇÃO'),
    _NavItem('Pães Industriais', Icons.bakery_dining_outlined, 'Prateleira (DV), Perda Ind. e Catálogo por Marca', 'OPERAÇÃO'),
    _NavItem('Inventário', Icons.inventory_2_outlined, '3 Freezers, Consumíveis e Conferência Semanal', 'OPERAÇÃO'),

    // Grupo 2: Rotina & Alertas
    _NavItem('Limpeza', Icons.cleaning_services_outlined, 'POP-14 Loja 511 e auditoria PDF', 'ROTINA & ALERTAS'),
    _NavItem('Alertas', Icons.notifications_active_outlined, 'Estoque crítico, pedidos e validades', 'ROTINA & ALERTAS'),

    // Grupo 3: Análise & Sistema
    _NavItem('Análises', Icons.bar_chart_outlined, 'Gráficos fl_chart: Padrão Venda × Perda e Burn-Rate', 'ANÁLISE & SISTEMA'),
    _NavItem('Planejador', Icons.schedule_outlined, 'Sugestão e Ordem de Fornada (180°C → 145°C → 130°C)', 'ANÁLISE & SISTEMA'),
    _NavItem('Leitor de Etiquetas', Icons.document_scanner_outlined, 'Upload em lote de fotos (Barcode + OCR offline)', 'ANÁLISE & SISTEMA'),
    _NavItem('Configurações', Icons.settings_outlined, 'PDFs, Excel/CSV, itens_produtos.txt e Google Drive', 'ANÁLISE & SISTEMA'),
  ];

  Future<void> _reloadItemFile() async {
    setState(() => _isReloading = true);
    try {
      final manager = ref.read(itemFileManagerProvider);
      final count = await manager.importFileToDatabase();
      ref.invalidate(catalogSummaryProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('itens_produtos.txt recarregado ($count registros sincronizados).'),
            backgroundColor: AppColors.success,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erro ao ler itens_produtos.txt: $e'),
            backgroundColor: AppColors.danger,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isReloading = false);
    }
  }

  Future<void> _syncGoogleDriveQuick() async {
    if (_isSyncingDrive) return;
    setState(() => _isSyncingDrive = true);
    try {
      final res = await ref.read(googleDriveSyncServiceProvider).syncNow(pruneOldDriveBackups: true);
      if (mounted) {
        setState(() => _lastSyncAt = res.syncedAt);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Google Drive sincronizado! ${res.pulledAndMerged} registro(s) recebidos e mesclados.',
            ),
            backgroundColor: AppColors.success,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erro na sincronização Drive: $e'),
            backgroundColor: AppColors.danger,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSyncingDrive = false);
    }
  }

  Future<void> _openDataFolder(String itemFilePath) async {
    final folderPath = p.dirname(itemFilePath);
    if (Platform.isWindows) {
      await Process.run('explorer', [folderPath]);
    }
  }

  void _navigateTo(int index) {
    if (index < 0 || index >= _navItems.length) return;
    setState(() => _selectedIndex = index);
  }

  void _openPadariaFpTab(int subTab) {
    setState(() {
      _selectedIndex = 1;
      _fpSubTab = subTab;
      _fpSwitchTick++;
    });
  }

  void _openInventoryTab(int subTab) {
    setState(() {
      _selectedIndex = 3;
      _invSubTab = subTab;
      _invSwitchTick++;
    });
  }

  @override
  Widget build(BuildContext context) {
    final bootstrapAsync = ref.watch(appBootstrapProvider);
    final liveAlertsCount = ref.watch(liveAlertsProvider).valueOrNull?.length ?? 0;
    final currentNav = _navItems[_selectedIndex];
    final showFileTools = _selectedIndex == 3 || _selectedIndex == 9; // Inventário ou Configurações
    final syncLabel = _lastSyncAt != null
        ? 'Drive ${DateFormat('HH:mm').format(_lastSyncAt!)}'
        : 'Sincronizar Drive';

    return Scaffold(
      body: bootstrapAsync.when(
        loading: () => const Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(color: AppColors.diaRed),
              SizedBox(height: 16),
              Text('Inicializando banco de dados e itens_produtos.txt...'),
            ],
          ),
        ),
        error: (err, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              'Erro ao inicializar Padaria 511:\n$err',
              style: const TextStyle(color: AppColors.danger),
              textAlign: TextAlign.center,
            ),
          ),
        ),
        data: (itemFilePath) => Row(
          children: [
            // Barra Lateral Colapsável com Seções Agrupadas
            AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              width: _sidebarCollapsed ? 72 : 244,
              color: AppColors.sidebarBg,
              child: Column(
                children: [
                  Container(
                    height: 64,
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    decoration: const BoxDecoration(
                      border: Border(bottom: BorderSide(color: Color(0xFF2D323A))),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: AppColors.diaRed,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          alignment: Alignment.center,
                          child: const Text(
                            '511',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                              fontSize: 13,
                            ),
                          ),
                        ),
                        if (!_sidebarCollapsed) ...[
                          const SizedBox(width: 12),
                          const Expanded(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Padaria 511',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 15,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                                Text(
                                  'Windows ${AppTheme.appVersion}',
                                  style: TextStyle(
                                    color: AppColors.sidebarMuted,
                                    fontSize: 11,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  Expanded(
                    child: ListView.builder(
                      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
                      itemCount: _navItems.length,
                      itemBuilder: (context, index) {
                        final item = _navItems[index];
                        final selected = index == _selectedIndex;
                        final showBadge = index == 5 && liveAlertsCount > 0;
                        final isNewGroup = index == 0 || _navItems[index - 1].group != item.group;

                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (isNewGroup) ...[
                              if (index > 0) const SizedBox(height: 8),
                              if (_sidebarCollapsed)
                                const Padding(
                                  padding: EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                  child: Divider(height: 1, color: Color(0xFF2D323A)),
                                )
                              else
                                Padding(
                                  padding: const EdgeInsets.fromLTRB(12, 6, 12, 4),
                                  child: Text(
                                    item.group,
                                    style: const TextStyle(
                                      color: Color(0xFF6B7280),
                                      fontSize: 10,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 0.8,
                                    ),
                                  ),
                                ),
                            ],
                            Padding(
                              padding: const EdgeInsets.only(bottom: 2),
                              child: Tooltip(
                                message: _sidebarCollapsed ? item.label : '',
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(8),
                                  onTap: () => _navigateTo(index),
                                  child: Container(
                                    height: 40,
                                    padding: const EdgeInsets.symmetric(horizontal: 12),
                                    decoration: BoxDecoration(
                                      color: selected ? AppColors.diaRed : Colors.transparent,
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Row(
                                      children: [
                                        Badge(
                                          isLabelVisible: _sidebarCollapsed && showBadge,
                                          label: Text('$liveAlertsCount'),
                                          backgroundColor: selected ? Colors.white : AppColors.diaRed,
                                          textColor: selected ? AppColors.diaRed : Colors.white,
                                          child: Icon(
                                            item.icon,
                                            size: 19,
                                            color: selected ? Colors.white : AppColors.sidebarMuted,
                                          ),
                                        ),
                                        if (!_sidebarCollapsed) ...[
                                          const SizedBox(width: 12),
                                          Expanded(
                                            child: Text(
                                              item.label,
                                              style: TextStyle(
                                                color: selected ? Colors.white : AppColors.sidebarText,
                                                fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                                                fontSize: 13.5,
                                              ),
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                          if (showBadge)
                                            Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                              decoration: BoxDecoration(
                                                color: selected ? Colors.white : AppColors.diaRed,
                                                borderRadius: BorderRadius.circular(10),
                                              ),
                                              child: Text(
                                                '$liveAlertsCount',
                                                style: TextStyle(
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.w800,
                                                  color: selected ? AppColors.diaRed : Colors.white,
                                                ),
                                              ),
                                            ),
                                        ],
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: const BoxDecoration(
                      border: Border(top: BorderSide(color: Color(0xFF2D323A))),
                    ),
                    child: IconButton(
                      onPressed: () => setState(() => _sidebarCollapsed = !_sidebarCollapsed),
                      icon: Icon(
                        _sidebarCollapsed ? Icons.chevron_right : Icons.chevron_left,
                        color: AppColors.sidebarMuted,
                      ),
                      tooltip: _sidebarCollapsed ? 'Expandir menu' : 'Recolher menu',
                    ),
                  ),
                ],
              ),
            ),

            // Área Principal
            Expanded(
              child: Column(
                children: [
                  Container(
                    height: 64,
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    decoration: const BoxDecoration(
                      color: AppColors.surface,
                      border: Border(bottom: BorderSide(color: AppColors.border)),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(currentNav.label, style: Theme.of(context).textTheme.titleLarge),
                              Text(
                                currentNav.subtitle,
                                style: Theme.of(context).textTheme.bodySmall,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                        if (showFileTools) ...[
                          OutlinedButton.icon(
                            onPressed: () => _openDataFolder(itemFilePath),
                            icon: const Icon(Icons.folder_open_outlined, size: 17),
                            label: const Text('Pasta data/'),
                          ),
                          const SizedBox(width: 8),
                          OutlinedButton.icon(
                            onPressed: _isReloading ? null : _reloadItemFile,
                            icon: _isReloading
                                ? const SizedBox(
                                    width: 15,
                                    height: 15,
                                    child: CircularProgressIndicator(strokeWidth: 2),
                                  )
                                : const Icon(Icons.description_outlined, size: 17),
                            label: const Text('Recarregar .txt'),
                          ),
                          const SizedBox(width: 8),
                        ],
                        Tooltip(
                          message: 'Sincronizar banco SQLite com Google Drive (padaria_511_data/)',
                          child: InkWell(
                            onTap: _isSyncingDrive ? null : _syncGoogleDriveQuick,
                            borderRadius: BorderRadius.circular(20),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                              decoration: BoxDecoration(
                                color: _lastSyncAt != null ? AppColors.successSoft : AppColors.background,
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: _lastSyncAt != null
                                      ? AppColors.success.withValues(alpha: 0.35)
                                      : AppColors.border,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  if (_isSyncingDrive)
                                    const SizedBox(
                                      width: 15,
                                      height: 15,
                                      child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.diaRed),
                                    )
                                  else
                                    Icon(
                                      _lastSyncAt != null ? Icons.cloud_done_outlined : Icons.cloud_sync_outlined,
                                      size: 17,
                                      color: _lastSyncAt != null ? AppColors.success : AppColors.textPrimary,
                                    ),
                                  const SizedBox(width: 7),
                                  Text(
                                    _isSyncingDrive ? 'Sincronizando...' : syncLabel,
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                      color: _lastSyncAt != null ? AppColors.success : AppColors.textPrimary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Conteúdo do Módulo
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: switch (_selectedIndex) {
                        0 => DashboardScreen(
                            itemFilePath: itemFilePath,
                            onNavigate: _navigateTo,
                            onOpenPadariaFpTab: _openPadariaFpTab,
                            onOpenInventoryTab: _openInventoryTab,
                          ),
                        1 => PadariaFpScreen(
                            initialSubTab: _fpSubTab,
                            switchTick: _fpSwitchTick,
                          ),
                        2 => const IndustrialBreadsScreen(),
                        3 => InventoryScreen(
                            initialTab: _invSubTab,
                            switchTick: _invSwitchTick,
                          ),
                        4 => const CleaningScreen(),
                        5 => AlertsScreen(onNavigate: (_) => _navigateTo(4)),
                        6 => const AnalyticsScreen(),
                        7 => const PlannerScreen(),
                        8 => const LabelScannerScreen(),
                        _ => SettingsScreen(itemFilePath: itemFilePath),
                      },
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}