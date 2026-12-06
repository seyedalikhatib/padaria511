import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import '../../core/theme/app_theme.dart';
import '../../data/database/database_provider.dart';
import 'cleaning/cleaning_screen.dart';
import 'industrial/industrial_breads_screen.dart';
import 'inventory/inventory_screen.dart';
import 'production/fornada_screen.dart';
import 'production/perda_screen.dart';
import 'production/venda_screen.dart';

class _NavItem {
  final String label;
  final IconData icon;
  final String subtitle;

  const _NavItem(this.label, this.icon, this.subtitle);
}

class WindowsShell extends ConsumerStatefulWidget {
  const WindowsShell({super.key});

  @override
  ConsumerState<WindowsShell> createState() => _WindowsShellState();
}

class _WindowsShellState extends ConsumerState<WindowsShell> {
  int _selectedIndex = 0;
  bool _sidebarCollapsed = false;
  bool _isReloading = false;

  static const List<_NavItem> _navItems = [
    _NavItem('Painel', Icons.dashboard_outlined, 'Resumo operacional da Loja 511'),
    _NavItem('Fornada', Icons.local_fire_department_outlined, 'Registro de assamento (sessões 2h • limite 4 bandejas)'),
    _NavItem('Perda', Icons.delete_outline, 'Descarte vinculado à fornada original e rastreio CD'),
    _NavItem('Venda', Icons.point_of_sale_outlined, 'Cálculo automático: Fornada − Perda'),
    _NavItem('Inventário', Icons.inventory_2_outlined, '3 Freezers, Abertos/Fechados e Catálogo Mestre'),
    _NavItem('Pães Industriais', Icons.bakery_dining_outlined, 'Controle de prateleira e Data de Validade (DV)'),
    _NavItem('Limpeza', Icons.cleaning_services_outlined, 'POP-14 Loja 511 e auditoria PDF'),
    _NavItem('Alertas', Icons.notifications_active_outlined, 'Estoque crítico, pedidos e lavagem semanal de óleo'),
    _NavItem('Análises', Icons.bar_chart_outlined, 'Gráficos fl_chart: Padrão Venda × Perda e Burn-Rate'),
    _NavItem('Planejador', Icons.schedule_outlined, 'Sugestão e Ordem de Fornada (180°C → 145°C → 130°C)'),
    _NavItem('Leitor de Etiquetas', Icons.document_scanner_outlined, 'Upload em lote de fotos (Barcode + OCR offline)'),
    _NavItem('Configurações', Icons.settings_outlined, 'Pasta de dados, arquivo de itens e arquivamento 30 dias'),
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

  Future<void> _openDataFolder(String itemFilePath) async {
    final folderPath = p.dirname(itemFilePath);
    if (Platform.isWindows) {
      await Process.run('explorer', [folderPath]);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bootstrapAsync = ref.watch(appBootstrapProvider);
    final currentNav = _navItems[_selectedIndex];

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
            // Barra Lateral Colapsável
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
                                  'Protótipo ${AppTheme.appVersion}',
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
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 2),
                          child: Tooltip(
                            message: _sidebarCollapsed ? item.label : '',
                            child: InkWell(
                              borderRadius: BorderRadius.circular(8),
                              onTap: () => setState(() => _selectedIndex = index),
                              child: Container(
                                height: 42,
                                padding: const EdgeInsets.symmetric(horizontal: 12),
                                decoration: BoxDecoration(
                                  color: selected ? AppColors.diaRed : Colors.transparent,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      item.icon,
                                      size: 20,
                                      color: selected ? Colors.white : AppColors.sidebarMuted,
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
                                    ],
                                  ],
                                ),
                              ),
                            ),
                          ),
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
                  // Barra Superior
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
                              Text(currentNav.subtitle, style: Theme.of(context).textTheme.bodySmall),
                            ],
                          ),
                        ),
                        OutlinedButton.icon(
                          onPressed: () => _openDataFolder(itemFilePath),
                          icon: const Icon(Icons.folder_open_outlined, size: 18),
                          label: const Text('Abrir pasta data/'),
                        ),
                        const SizedBox(width: 10),
                        FilledButton.icon(
                          onPressed: _isReloading ? null : _reloadItemFile,
                          icon: _isReloading
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                )
                              : const Icon(Icons.sync, size: 18),
                          label: const Text('Recarregar itens_produtos.txt'),
                        ),
                      ],
                    ),
                  ),

                  // Conteúdo do Módulo
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: switch (_selectedIndex) {
                        0 => _Phase1ASummaryView(itemFilePath: itemFilePath),
                        1 => const FornadaScreen(),
                        2 => const PerdaScreen(),
                        3 => const VendaScreen(),
                        4 => const InventoryScreen(),
                        5 => const IndustrialBreadsScreen(),
                        6 => const CleaningScreen(),
                        _ => _ModulePlaceholder(item: currentNav),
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

class _Phase1ASummaryView extends ConsumerWidget {
  final String itemFilePath;

  const _Phase1ASummaryView({required this.itemFilePath});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summaryAsync = ref.watch(catalogSummaryProvider);

    return summaryAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Text('Erro: $e'),
      data: (stats) => ListView(
        children: [
          Wrap(
            spacing: 16,
            runSpacing: 16,
            children: [
              _StatCard(
                title: 'Produtos no Catálogo',
                value: '${stats['productsTotal']}',
                detail: '${stats['productsActive']} ativos • ${(stats['productsTotal']! - stats['productsActive']!)} inativos',
                color: AppColors.diaRed,
                bgColor: AppColors.diaRedSoft,
                icon: Icons.bakery_dining,
              ),
              _StatCard(
                title: 'Consumíveis & Químicos',
                value: '${stats['consumables']}',
                detail: 'Embalagens, Preparo, Higienização e Sanitização',
                color: AppColors.info,
                bgColor: AppColors.infoSoft,
                icon: Icons.inventory_2,
              ),
              _StatCard(
                title: 'Tarefas POP-14',
                value: '${stats['cleaningTasks']}',
                detail: 'Diária, Semanal, Quinzenal e Mensal',
                color: AppColors.success,
                bgColor: AppColors.successSoft,
                icon: Icons.cleaning_services,
              ),
            ],
          ),
          const SizedBox(height: 24),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.check_circle, color: AppColors.success, size: 20),
                      const SizedBox(width: 8),
                      Text(
                        'Núcleo e Banco SQLite prontos',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Arquivo editável sincronizado em 2 vias:',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 4),
                  SelectableText(
                    itemFilePath,
                    style: const TextStyle(
                      fontFamily: 'Consolas',
                      fontSize: 13,
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String title;
  final String value;
  final String detail;
  final Color color;
  final Color bgColor;
  final IconData icon;

  const _StatCard({
    required this.title,
    required this.value,
    required this.detail,
    required this.color,
    required this.bgColor,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 280,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: bgColor,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: color, size: 24),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: Theme.of(context).textTheme.bodySmall),
                    const SizedBox(height: 2),
                    Text(
                      value,
                      style: Theme.of(context).textTheme.headlineMedium?.copyWith(color: color),
                    ),
                    const SizedBox(height: 2),
                    Text(detail, style: Theme.of(context).textTheme.bodySmall),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ModulePlaceholder extends StatelessWidget {
  final _NavItem item;

  const _ModulePlaceholder({required this.item});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(item.icon, size: 42, color: AppColors.diaRed),
              const SizedBox(height: 12),
              Text(item.label, style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 6),
              Text(item.subtitle, style: Theme.of(context).textTheme.bodySmall),
              const SizedBox(height: 16),
              const Text(
                'Será implementado na próxima etapa',
                style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
              ),
            ],
          ),
        ),
      ),
    );
  }
}