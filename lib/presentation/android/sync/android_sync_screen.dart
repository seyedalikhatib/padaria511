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
        setState(() => _statusNote = 'Backup manual salvo em:\n$path');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Exportado: $path'), backgroundColor: AppColors.success),
        );
      }
    } catch (e) {
      if (mounted) {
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
    final path = file?.path;
    if (path == null) return;

    setState(() => _busy = true);
    try {
      final res = await ref.read(syncEngineServiceProvider).importManualSyncFile(path);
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

  Future<void> _configureAndroidClientId() async {
    final service = ref.read(googleDriveSyncServiceProvider);
    final current = await service.loadOAuthConfig();
    final ctrl = TextEditingController(text: current.androidServerClientId);

    if (!mounted) return;
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Configurar Google Sign-In (Android)'),
        content: TextField(
          controller: ctrl,
          decoration: const InputDecoration(
            labelText: 'Web Client ID (Google Cloud Console)',
            helperText: 'Opcional se usar google-services.json',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
          FilledButton(
            onPressed: () async {
              await service.saveOAuthConfig(
                GoogleOAuthConfig(
                  desktopClientId: current.desktopClientId,
                  desktopClientSecret: current.desktopClientSecret,
                  androidServerClientId: ctrl.text,
                ),
              );
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Salvar'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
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
                      Text('Google Drive (1-Clique)', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15.5)),
                    ],
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Sincroniza automaticamente com a pasta isolada padaria_511_data/ no seu Google Drive, mesclando registros por UUID sem sobrescrever nada.',
                    style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: 14),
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
                          onPressed: _busy ? null : _configureAndroidClientId,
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
                    'Use como backup offline: exporte um arquivo .json no celular e importe no Windows (ou vice-versa).',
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