import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import '../../../core/theme/app_theme.dart';
import '../../../data/database/database_provider.dart';
import '../../../domain/services/app_settings_service.dart';
import '../../../domain/services/export_archive_service.dart';
import '../../../domain/services/google_drive_sync_service.dart';
import '../../../domain/services/production_service.dart';
import '../../../domain/services/sync_engine_service.dart';
import '../../shared/ui_kit.dart';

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

  Future<void> _syncGoogleDrive() async {
    setState(() => _busy = true);
    try {
      final res = await ref.read(googleDriveSyncServiceProvider).syncNow(pruneOldDriveBackups: true);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Google Drive sincronizado! ${res.pulledAndMerged} registro(s) recebidos/mesclados'
              '${res.backupsCleaned > 0 ? " • ${res.backupsCleaned} backup(s) >30d limpos no Drive" : ""}.',
            ),
            backgroundColor: AppColors.success,
            duration: const Duration(seconds: 5),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erro Google Drive: $e'), backgroundColor: AppColors.danger),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _showOAuthConfigDialog() async {
    final service = ref.read(googleDriveSyncServiceProvider);
    final current = await service.loadOAuthConfig();
    final idCtrl = TextEditingController(text: current.desktopClientId);
    final secretCtrl = TextEditingController(text: current.desktopClientSecret);

    if (!mounted) return;
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Credenciais Google Drive (OAuth Desktop)'),
        content: SizedBox(
          width: 480,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Cole o Client ID e Client Secret (tipo "App para computador / Desktop") criados no Google Cloud Console. Salvo apenas localmente em data/google_oauth_config.json.',
                style: AppTextStyles.bodySecondary,
              ),
              const SizedBox(height: 12),
              TextField(
                controller: idCtrl,
                decoration: const InputDecoration(
                  labelText: 'Desktop Client ID *',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: secretCtrl,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Desktop Client Secret *',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
        ),
        actions: [
          OutlinedButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
          FilledButton(
            onPressed: () async {
              await service.saveOAuthConfig(
                GoogleOAuthConfig(
                  desktopClientId: idCtrl.text,
                  desktopClientSecret: secretCtrl.text,
                  androidServerClientId: current.androidServerClientId,
                ),
              );
              if (ctx.mounted) Navigator.pop(ctx);
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Credenciais OAuth salvas localmente.'),
                    backgroundColor: AppColors.success,
                  ),
                );
              }
            },
            child: const Text('Salvar'),
          ),
        ],
      ),
    );
  }

  Future<void> _importManualJson() async {
    final file = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: ['json'],
    );
    final path = file?.path;
    if (path == null) return;

    setState(() => _busy = true);
    try {
      final res = await ref.read(syncEngineServiceProvider).importManualSyncFile(path);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Importado e mesclado por UUID: ${res.insertedOrUpdated} atualizados, ${res.skippedOlder} já atuais.',
            ),
            backgroundColor: AppColors.success,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erro ao importar JSON: $e'), backgroundColor: AppColors.danger),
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

  Future<void> _pickDayZero(DateTime currentDayZero) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: currentDayZero,
      firstDate: DateTime(2025, 1, 1),
      lastDate: DateTime.now(),
      locale: const Locale('pt', 'BR'),
    );
    if (picked == null) return;
    await ref.read(appSettingsServiceProvider).setRegistryDayZero(formatIsoDate(picked));
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Dia Zero de Assados & POP-14 atualizado para ${DateFormat('dd/MM/yyyy').format(picked)}.'),
          backgroundColor: AppColors.success,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final dataFolder = p.dirname(widget.itemFilePath);
    final rootFolder = p.dirname(dataFolder);
    final summaryAsync = ref.watch(catalogSummaryProvider);
    final dayZero = ref.watch(registryDayZeroProvider);
    final guardrailOn = ref.watch(weekdayGuardrailEnabledProvider);
    final syncStatus = ref.watch(syncStatusProvider);
    final exportService = ref.read(exportArchiveServiceProvider);
    final syncEngine = ref.read(syncEngineServiceProvider);
    final fileManager = ref.read(itemFileManagerProvider);
    final brFmt = DateFormat('dd/MM/yyyy');

    return ListView(
      children: [
        // 0. Sincronização Google Drive (1-Clique) + Manual JSON
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppSectionHeader(
                  title: 'Sincronização Android ↔ Windows (Google Drive & JSON)',
                  subtitle:
                      'Sincronize em 1 clique com padaria_511_data/ no Google Drive (limpeza > 30d) ou use arquivos .json offline.',
                  trailing: AppStatusBadge(
                    label: syncStatus.shortLabel,
                    color: syncStatus.needsAttention ? AppColors.warning : AppColors.success,
                    backgroundColor: syncStatus.needsAttention ? AppColors.warningSoft : AppColors.successSoft,
                  ),
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    FilledButton.icon(
                      onPressed: _busy ? null : _syncGoogleDrive,
                      icon: _busy
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                            )
                          : const Icon(Icons.cloud_sync, size: 18),
                      label: const Text('Sincronizar Google Drive'),
                    ),
                    OutlinedButton.icon(
                      onPressed: _busy ? null : _showOAuthConfigDialog,
                      icon: const Icon(Icons.key_outlined, size: 18),
                      label: const Text('Configurar Google Drive'),
                    ),
                    AppTonalButton(
                      label: 'Exportar Sync (.json)',
                      icon: Icons.upload_file_outlined,
                      color: AppColors.info,
                      backgroundColor: AppColors.infoSoft,
                      onPressed: _busy
                          ? null
                          : () => _runTask(syncEngine.exportManualSyncFile, 'Arquivo de Sync (.json) salvo:'),
                    ),
                    AppTonalButton(
                      label: 'Importar & Mesclar (.json)',
                      icon: Icons.download_outlined,
                      color: AppColors.success,
                      backgroundColor: AppColors.successSoft,
                      onPressed: _busy ? null : _importManualJson,
                    ),
                    TextButton.icon(
                      onPressed: _busy
                          ? null
                          : () async {
                              await ref.read(googleDriveSyncServiceProvider).disconnectAccount();
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(content: Text('Token Google Drive removido.')),
                                );
                              }
                            },
                      icon: const Icon(Icons.logout, size: 17),
                      label: const Text('Desconectar Drive'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),

        // 1. Dia Zero Analítico (Assados & POP-14) e Guardrail da Fornada
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppSectionHeader(
                  title: 'Dia Zero de Análises & Regras Operacionais',
                  subtitle:
                      'Define a data inicial considerada em Gráficos, Planejador EWMA, Guardrails e POP-14 sem apagar registros antigos.',
                  trailing: AppStatusBadge(
                    icon: Icons.flag_outlined,
                    label: 'Dia Zero: ${brFmt.format(dayZero)}',
                    color: AppColors.info,
                    backgroundColor: AppColors.infoSoft,
                  ),
                ),
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceSubtle,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: const Text(
                    'Nota: O Dia Zero global aplica-se somente à Padaria Fp (Assados) e POP-14. '
                    'Pães Industriais não usam Dia Zero global — cada produto industrial inicia automaticamente na data do seu 1º recebimento de caminhão do CD.',
                    style: AppTextStyles.bodySecondary,
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 10,
                  runSpacing: 8,
                  children: [
                    OutlinedButton.icon(
                      onPressed: () => _pickDayZero(dayZero),
                      icon: const Icon(Icons.calendar_today, size: 16),
                      label: Text('Alterar Dia Zero (${brFmt.format(dayZero)})'),
                    ),
                    if (formatIsoDate(dayZero) != kDefaultRegistryDayZeroIso)
                      TextButton(
                        onPressed: () =>
                            ref.read(appSettingsServiceProvider).setRegistryDayZero(kDefaultRegistryDayZeroIso),
                        child: const Text('Restaurar 07/12/2026'),
                      ),
                  ],
                ),
                const Divider(height: 22),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Aviso de Média por Dia da Semana na Fornada', style: AppTextStyles.itemPrimary),
                  subtitle: const Text(
                    'Exibe a média das últimas 4 semanas ao lançar Fornada para evitar excesso de produção.',
                    style: AppTextStyles.bodySecondary,
                  ),
                  value: guardrailOn,
                  onChanged: (v) => ref.read(appSettingsServiceProvider).setWeekdayGuardrailEnabled(v),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),

        // 2. Relatórios PDF & Exportações (Excel / CSV)
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const AppSectionHeader(
                  title: 'Relatórios PDF & Exportação de Dados',
                  subtitle:
                      'Gere PDFs prontos para impressão (Corporativo ou Equipe 3-Freezers) ou exporte as tabelas brutas para Excel (.xlsx) e CSV.',
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    AppTonalButton(
                      label: 'Inventário Corporativo (PDF)',
                      icon: Icons.picture_as_pdf_outlined,
                      color: AppColors.diaRed,
                      backgroundColor: AppColors.diaRedSoft,
                      onPressed: _busy
                          ? null
                          : () => _runTask(
                                exportService.exportCorporateInventoryPdf,
                                'PDF Corporativo salvo:',
                              ),
                    ),
                    AppTonalButton(
                      label: 'Inventário Equipe 3-Freezers (PDF)',
                      icon: Icons.kitchen_outlined,
                      color: AppColors.info,
                      backgroundColor: AppColors.infoSoft,
                      onPressed: _busy
                          ? null
                          : () => _runTask(
                                exportService.exportTeamFreezerInventoryPdf,
                                'PDF Equipe 3-Freezers salvo:',
                              ),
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

        // 3. Sincronização 2-Vias (itens_produtos.txt) & Pasta Local
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const AppSectionHeader(
                  title: 'Catálogo Mestre & Sincronização 2-Vias (itens_produtos.txt)',
                  subtitle: 'Backups pré-migração SQLite são gravados automaticamente em data/backups/.',
                ),
                const SizedBox(height: 10),
                const Text('CAMINHO DO ARQUIVO SINCRONIZADO', style: AppTextStyles.microHeader),
                const SizedBox(height: 3),
                SelectableText(
                  widget.itemFilePath,
                  style: AppTextStyles.codePill(fontSize: 12.5),
                ),
                const SizedBox(height: 10),
                summaryAsync.when(
                  loading: () => const SizedBox.shrink(),
                  error: (_, _) => const SizedBox.shrink(),
                  data: (stats) => Text(
                    'Banco SQLite (Schema v9): ${stats['productsTotal']} produtos (${stats['productsActive']} ativos) • '
                    '${stats['consumables']} consumíveis • ${stats['cleaningTasks']} tarefas POP-14.',
                    style: AppTextStyles.bodySecondary,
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

        // 4. Arquivamento 30 Dias (Backup JSON)
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const AppSectionHeader(
                  title: 'Arquivamento Automático (30 Dias) & Backup JSON',
                  subtitle:
                      'Salva registros de Fornada, Perda, Limpeza POP-14 e Alertas Resolvidos com mais de 30 dias na pasta arquivos/.',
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
                    AppTonalButton(
                      label: 'Arquivar Registros > 30 Dias',
                      icon: Icons.inventory_outlined,
                      color: AppColors.warning,
                      backgroundColor: AppColors.warningSoft,
                      onPressed: _busy ? null : _runArchive,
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