import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../../../domain/services/google_drive_sync_service.dart';
import '../../../domain/services/sync_engine_service.dart';

class AndroidSyncScreen extends ConsumerStatefulWidget {
  const AndroidSyncScreen({super.key});

  @override
  ConsumerState<AndroidSyncScreen> createState() => _AndroidSyncScreenState();
}

class _AndroidSyncScreenState extends ConsumerState<AndroidSyncScreen> {
  bool _busy = false;
  String? _statusNote;
  GoogleOAuthConfig _savedConfig = const GoogleOAuthConfig();

  @override
  void initState() {
    super.initState();
    _loadSavedConfig();
  }

  Future<void> _loadSavedConfig() async {
    final cfg = await ref.read(googleDriveSyncServiceProvider).loadOAuthConfig();
    if (mounted) {
      setState(() => _savedConfig = cfg);
    }
  }

  String _maskId(String raw) {
    final id = sanitizeGoogleClientId(raw);
    if (id.isEmpty) return 'não configurado';
    if (id.length <= 28) return id;
    return '${id.substring(0, 14)}...${id.substring(id.length - 14)}';
  }

  String _configSummaryLine() {
    if (_savedConfig.androidUseBrowserOAuth) {
      return 'Modo Navegador (igual ao Windows) • ID: ${_maskId(_savedConfig.desktopClientId)}';
    }
    return 'Modo Nativo • Web Client ID: ${_maskId(_savedConfig.androidServerClientId)}';
  }

  bool _isConfigured() {
    return _savedConfig.androidUseBrowserOAuth
        ? _savedConfig.hasDesktopConfig
        : _savedConfig.hasAndroidConfig;
  }

  Future<void> _syncGoogleDrive() async {
    setState(() {
      _busy = true;
      _statusNote = 'Conectando ao Google Drive (padaria_511_data/)...';
    });
    try {
      final res = await ref.read(googleDriveSyncServiceProvider).syncNow(pruneOldDriveBackups: false);
      if (mounted) {
        setState(() {
          _statusNote = 'Sincronizado com sucesso! ${res.pulledAndMerged} registro(s) recebidos e mesclados.';
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(_statusNote!), backgroundColor: AppColors.success),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _statusNote = 'Falha na sincronização: $e');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erro Google Drive: $e'), backgroundColor: AppColors.danger),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _exportManualJson() async {
    setState(() => _busy = true);
    try {
      final path = await ref.read(syncEngineServiceProvider).exportManualSyncFile();
      if (mounted) {
        setState(() => _statusNote = 'Backup manual salvo na pasta Downloads:\n$path');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Salvo em Downloads: $path'), backgroundColor: AppColors.success),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _statusNote = 'Exportação: $e');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erro ao exportar: $e'), backgroundColor: AppColors.danger),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _importManualJson() async {
    final file = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: ['json'],
    );
    if (file == null) return;

    setState(() => _busy = true);
    try {
      final engine = ref.read(syncEngineServiceProvider);
      final SyncMergeResult res;
      final path = file.path;
      if (path != null && await File(path).exists()) {
        res = await engine.importManualSyncFile(path);
      } else {
        final bytes = await file.readAsBytes();
        res = await engine.importManualSyncBytes(bytes);
      }
      if (mounted) {
        setState(() {
          _statusNote =
              'Importado e mesclado: ${res.insertedOrUpdated} atualizados, ${res.skippedOlder} já estavam atualizados.';
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(_statusNote!), backgroundColor: AppColors.success),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erro ao importar: $e'), backgroundColor: AppColors.danger),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _configureAndroidAuth() async {
    final service = ref.read(googleDriveSyncServiceProvider);
    final current = await service.loadOAuthConfig();

    bool useBrowser = current.androidUseBrowserOAuth;
    final webIdCtrl = TextEditingController(text: current.androidServerClientId);
    final desktopIdCtrl = TextEditingController(text: current.desktopClientId);
    final desktopSecretCtrl = TextEditingController(text: current.desktopClientSecret);

    if (!mounted) return;
    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          title: const Text('Configurar Google Drive (Android)'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SegmentedButton<bool>(
                  segments: const [
                    ButtonSegment(value: false, label: Text('Nativo')),
                    ButtonSegment(value: true, label: Text('Navegador')),
                  ],
                  selected: {useBrowser},
                  onSelectionChanged: (sel) => setD(() => useBrowser = sel.first),
                ),
                const SizedBox(height: 12),
                if (!useBrowser) ...[
                  const Text(
                    'Login Nativo: cole o Client ID do tipo "Web application" (prefixos http:// são removidos automaticamente).',
                    style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: webIdCtrl,
                    maxLines: 3,
                    minLines: 1,
                    decoration: const InputDecoration(
                      labelText: 'Web Client ID',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ] else ...[
                  const Text(
                    'Modo Navegador (Fallback): usa o mesmo Client ID e Client Secret (Desktop app) do Windows via Chrome, sem erro [28444].',
                    style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: desktopIdCtrl,
                    maxLines: 2,
                    minLines: 1,
                    decoration: const InputDecoration(
                      labelText: 'Client ID (Desktop — igual ao Windows)',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: desktopSecretCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Client Secret (Desktop — igual ao Windows)',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
            FilledButton(
              onPressed: () async {
                await service.saveOAuthConfig(
                  GoogleOAuthConfig(
                    desktopClientId: sanitizeGoogleClientId(desktopIdCtrl.text),
                    desktopClientSecret: desktopSecretCtrl.text.trim(),
                    androidServerClientId: sanitizeGoogleClientId(webIdCtrl.text),
                    androidUseBrowserOAuth: useBrowser,
                  ),
                );
                if (ctx.mounted) Navigator.pop(ctx);
                await _loadSavedConfig();
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Configuração Google Drive salva!'),
                      backgroundColor: AppColors.success,
                    ),
                  );
                }
              },
              child: const Text('Salvar'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final configured = _isConfigured();

    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.diaRed,
        foregroundColor: Colors.white,
        title: const Text('Sincronização & Backup'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(14),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.cloud_sync_outlined, color: AppColors.diaRed),
                      SizedBox(width: 8),
                      Text('Google Drive (1-Clique)',
                          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15.5)),
                    ],
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Sincroniza automaticamente com a pasta isolada padaria_511_data/ no seu Google Drive, mesclando registros por UUID sem sobrescrever nada.',
                    style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _configSummaryLine(),
                    style: TextStyle(
                      fontSize: 11.5,
                      fontFamily: 'monospace',
                      fontWeight: FontWeight.w600,
                      color: configured ? AppColors.textSecondary : AppColors.warning,
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    height: 46,
                    child: FilledButton.icon(
                      onPressed: _busy ? null : _syncGoogleDrive,
                      icon: _busy
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                            )
                          : const Icon(Icons.sync),
                      label: const Text('Sincronizar com Google Drive'),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: _busy ? null : _configureAndroidAuth,
                          child: const Text('Configurar ID'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton(
                          onPressed: _busy
                              ? null
                              : () async {
                                  await ref.read(googleDriveSyncServiceProvider).disconnectAccount();
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(content: Text('Conta Google desconectada.')),
                                    );
                                  }
                                },
                          child: const Text('Desconectar'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.import_export, color: AppColors.info),
                      SizedBox(width: 8),
                      Text('Sincronização Manual Offline (.json)',
                          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                    ],
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Salva o backup .json direto na pasta Downloads para enviar facilmente entre celular e Windows.',
                    style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _busy ? null : _exportManualJson,
                          icon: const Icon(Icons.upload_file_outlined, size: 18),
                          label: const Text('Exportar .json'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(backgroundColor: AppColors.info),
                          onPressed: _busy ? null : _importManualJson,
                          icon: const Icon(Icons.download_outlined, size: 18),
                          label: const Text('Importar .json'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          if (_statusNote != null) ...[
            const SizedBox(height: 12),
            Card(
              color: AppColors.infoSoft,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Text(_statusNote!, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
              ),
            ),
          ],
        ],
      ),
    );
  }
}