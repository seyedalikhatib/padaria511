import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import '../../../core/theme/app_theme.dart';
import '../../../data/database/database_provider.dart';
import '../../../domain/services/export_archive_service.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  final String itemFilePath;

  const SettingsScreen({super.key, required this.itemFilePath});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  bool _busy = false;
  bool _purgeAfterArchive = false;

  Future<void> _openFolder(String folderPath) async {
    if (Platform.isWindows) {
      final dir = Directory(folderPath);
      if (!await dir.exists()) await dir.create(recursive: true);
      await Process.run('explorer', [folderPath]);
    }
  }

  Future<void> _runTask(Future<String> Function() action, String successPrefix) async {
    setState(() => _busy = true);
    try {
      final resultPath = await action();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('$successPrefix\n$resultPath'),
            backgroundColor: AppColors.success,
            duration: const Duration(seconds: 5),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erro: $e'), backgroundColor: AppColors.danger),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _runArchive() async {
    setState(() => _busy = true);
    try {
      final summary = await ref.read(exportArchiveServiceProvider).archiveOlderThanDays(
            days: 30,
            purgeFromActiveDb: _purgeAfterArchive,
          );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Arquivo JSON gerado (${summary.totalArchived} registros > 30d'
              '${summary.purgedFromActiveDb ? " • limpos do banco ativo" : " • backup preservado"}):\n${summary.filePath}',
            ),
            backgroundColor: AppColors.success,
            duration: const Duration(seconds: 5),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erro no arquivamento: $e'), backgroundColor: AppColors.danger),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final dataFolder = p.dirname(widget.itemFilePath);
    final rootFolder = p.dirname(dataFolder);
    final summaryAsync = ref.watch(catalogSummaryProvider);
    final exportService = ref.read(exportArchiveServiceProvider);
    final fileManager = ref.read(itemFileManagerProvider);

    return ListView(
      children: [
        // 1. Relatórios PDF & Exportações (Excel / CSV)
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.file_download_outlined, color: AppColors.diaRed, size: 22),
                    const SizedBox(width: 8),
                    Text('Relatórios PDF & Exportação de Dados', style: Theme.of(context).textTheme.titleMedium),
                  ],
                ),
                const SizedBox(height: 6),
                const Text(
                  'Gere PDFs prontos para impressão (Corporativo ou Equipe 3-Freezers) ou exporte as tabelas brutas para Excel (.xlsx) e CSV.',
                  style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    FilledButton.icon(
                      onPressed: _busy
                          ? null
                          : () => _runTask(
                                exportService.exportCorporateInventoryPdf,
                                'PDF Corporativo salvo:',
                              ),
                      icon: const Icon(Icons.picture_as_pdf_outlined, size: 18),
                      label: const Text('Inventário Corporativo (PDF)'),
                    ),
                    FilledButton.icon(
                      style: FilledButton.styleFrom(backgroundColor: AppColors.info),
                      onPressed: _busy
                          ? null
                          : () => _runTask(
                                exportService.exportTeamFreezerInventoryPdf,
                                'PDF Equipe 3-Freezers salvo:',
                              ),
                      icon: const Icon(Icons.kitchen_outlined, size: 18),
                      label: const Text('Inventário Equipe 3-Freezers (PDF)'),
                    ),
                    OutlinedButton.icon(
                      onPressed: _busy
                          ? null
                          : () => _runTask(
                                exportService.exportExcelWorkbook,
                                'Planilha Excel (.xlsx) salva:',
                              ),
                      icon: const Icon(Icons.table_chart_outlined, size: 18, color: AppColors.success),
                      label: const Text('Exportar Excel (.xlsx)'),
                    ),
                    OutlinedButton.icon(
                      onPressed: _busy
                          ? null
                          : () => _runTask(
                                exportService.exportCsvBundle,
                                'Pacote CSV salvo em:',
                              ),
                      icon: const Icon(Icons.text_snippet_outlined, size: 18),
                      label: const Text('Exportar CSV (PT-BR)'),
                    ),
                    TextButton.icon(
                      onPressed: () => _openFolder(p.join(rootFolder, 'exportacoes')),
                      icon: const Icon(Icons.folder_open_outlined, size: 17),
                      label: const Text('Abrir pasta exportacoes/'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),

        // 2. Sincronização 2-Vias (itens_produtos.txt) & Pasta Local
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.sync_outlined, color: AppColors.info, size: 22),
                    const SizedBox(width: 8),
                    Text('Catálogo Mestre & Sincronização 2-Vias (itens_produtos.txt)',
                        style: Theme.of(context).textTheme.titleMedium),
                  ],
                ),
                const SizedBox(height: 10),
                const Text('Caminho do arquivo sincronizado:', style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                const SizedBox(height: 2),
                SelectableText(
                  widget.itemFilePath,
                  style: const TextStyle(fontFamily: 'Consolas', fontSize: 13, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 10),
                summaryAsync.when(
                  loading: () => const SizedBox.shrink(),
                  error: (_, __) => const SizedBox.shrink(),
                  data: (stats) => Text(
                    'Banco SQLite: ${stats['productsTotal']} produtos (${stats['productsActive']} ativos) • '
                    '${stats['consumables']} consumíveis • ${stats['cleaningTasks']} tarefas POP-14.',
                    style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
                  ),
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    OutlinedButton.icon(
                      onPressed: _busy
                          ? null
                          : () => _runTask(() async {
                                await fileManager.exportDatabaseToFile();
                                return widget.itemFilePath;
                              }, 'Banco SQLite gravado em itens_produtos.txt:'),
                      icon: const Icon(Icons.upload_file_outlined, size: 18),
                      label: const Text('Exportar Banco → itens_produtos.txt'),
                    ),
                    OutlinedButton.icon(
                      onPressed: _busy
                          ? null
                          : () => _runTask(() async {
                                final count = await fileManager.importFileToDatabase();
                                ref.invalidate(catalogSummaryProvider);
                                return '$count registros importados de ${widget.itemFilePath}';
                              }, 'Sincronização concluída:'),
                      icon: const Icon(Icons.download_for_offline_outlined, size: 18),
                      label: const Text('Importar itens_produtos.txt → Banco'),
                    ),
                    TextButton.icon(
                      onPressed: () => _openFolder(dataFolder),
                      icon: const Icon(Icons.folder_open_outlined, size: 17),
                      label: const Text('Abrir pasta data/'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),

        // 3. Arquivamento 30 Dias (Backup JSON)
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.archive_outlined, color: AppColors.warning, size: 22),
                    const SizedBox(width: 8),
                    Text('Arquivamento Automático (30 Dias) & Backup JSON',
                        style: Theme.of(context).textTheme.titleMedium),
                  ],
                ),
                const SizedBox(height: 6),
                const Text(
                  'Salva registros de Fornada, Perda, Limpeza POP-14 e Alertas Resolvidos com mais de 30 dias em um arquivo JSON na pasta arquivos/.',
                  style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
                ),
                const SizedBox(height: 8),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: _purgeAfterArchive,
                  onChanged: (v) => setState(() => _purgeAfterArchive = v ?? false),
                  title: const Text(
                    'Limpar do banco ativo após salvar o arquivo JSON (mantém o SQLite leve)',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 10,
                  children: [
                    FilledButton.icon(
                      style: FilledButton.styleFrom(backgroundColor: AppColors.warning),
                      onPressed: _busy ? null : _runArchive,
                      icon: const Icon(Icons.inventory_outlined, size: 18),
                      label: const Text('Arquivar Registros > 30 Dias'),
                    ),
                    TextButton.icon(
                      onPressed: () => _openFolder(p.join(rootFolder, 'arquivos')),
                      icon: const Icon(Icons.folder_open_outlined, size: 17),
                      label: const Text('Abrir pasta arquivos/'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}