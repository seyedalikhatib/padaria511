import 'dart:convert';
import 'dart:io';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:googleapis/drive/v3.dart' as drive;
import 'package:googleapis_auth/auth_io.dart' as auth;
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'sync_engine_service.dart';

class GoogleOAuthConfig {
  final String desktopClientId;
  final String desktopClientSecret;
  final String androidServerClientId; // Opcional: Web Client ID do Google Cloud Console para Android

  const GoogleOAuthConfig({
    this.desktopClientId = '',
    this.desktopClientSecret = '',
    this.androidServerClientId = '',
  });

  bool get hasDesktopConfig => desktopClientId.trim().isNotEmpty && desktopClientSecret.trim().isNotEmpty;

  Map<String, dynamic> toJson() => {
        'desktopClientId': desktopClientId.trim(),
        'desktopClientSecret': desktopClientSecret.trim(),
        'androidServerClientId': androidServerClientId.trim(),
      };

  factory GoogleOAuthConfig.fromJson(Map<String, dynamic> json) => GoogleOAuthConfig(
        desktopClientId: (json['desktopClientId'] ?? '').toString(),
        desktopClientSecret: (json['desktopClientSecret'] ?? '').toString(),
        androidServerClientId: (json['androidServerClientId'] ?? '').toString(),
      );
}

class DriveSyncSummary {
  final int pulledAndMerged;
  final int backupsCleaned;
  final bool uploadedNewSnapshot;
  final DateTime syncedAt;

  const DriveSyncSummary({
    required this.pulledAndMerged,
    required this.backupsCleaned,
    required this.uploadedNewSnapshot,
    required this.syncedAt,
  });
}

/// Cliente HTTP simples com Bearer Token (usado no Android após GoogleSignIn v7 authorizeScopes)
class _BearerHttpClient extends http.BaseClient {
  final String accessToken;
  final http.Client _inner = http.Client();

  _BearerHttpClient(this.accessToken);

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    request.headers['Authorization'] = 'Bearer $accessToken';
    return _inner.send(request);
  }

  @override
  void close() {
    _inner.close();
    super.close();
  }
}

final googleDriveSyncServiceProvider = Provider<GoogleDriveSyncService>((ref) {
  final engine = ref.watch(syncEngineServiceProvider);
  return GoogleDriveSyncService(engine);
});

class GoogleDriveSyncService {
  static const List<String> _scopes = [drive.DriveApi.driveFileScope];
  static const String _rootFolderName = 'padaria_511_data';
  static const String _syncSubfolder = 'sync';
  static const String _backupsSubfolder = 'backups';
  static const String _latestFileName = 'latest_sync.json';

  final SyncEngineService syncEngine;
  bool _androidSignInInitialized = false;

  GoogleDriveSyncService(this.syncEngine);

  Future<Directory> _dataDir() async {
    final docs = await getApplicationDocumentsDirectory();
    final dir = Directory(p.join(docs.path, 'padaria_511', 'data'));
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir;
  }

  Future<File> _configFile() async => File(p.join((await _dataDir()).path, 'google_oauth_config.json'));
  Future<File> _tokensFile() async => File(p.join((await _dataDir()).path, 'google_drive_tokens.json'));

  Future<GoogleOAuthConfig> loadOAuthConfig() async {
    final f = await _configFile();
    if (!await f.exists()) return const GoogleOAuthConfig();
    try {
      final map = jsonDecode(await f.readAsString()) as Map<String, dynamic>;
      return GoogleOAuthConfig.fromJson(map);
    } catch (_) {
      return const GoogleOAuthConfig();
    }
  }

  Future<void> saveOAuthConfig(GoogleOAuthConfig config) async {
    final f = await _configFile();
    await f.writeAsString(const JsonEncoder.withIndent('  ').convert(config.toJson()));
  }

  Future<void> disconnectAccount() async {
    final tf = await _tokensFile();
    if (await tf.exists()) await tf.delete();
    if (Platform.isAndroid || Platform.isIOS) {
      try {
        await GoogleSignIn.instance.signOut();
      } catch (_) {}
    }
  }

  /// Abre o navegador padrão no Windows para concluir o login OAuth 2.0
  Future<void> _openBrowserWindows(String url) async {
    await Process.run('cmd', ['/c', 'start', '', url]);
  }

  Future<http.Client> _obtainAuthenticatedClient() async {
    final config = await loadOAuthConfig();

    if (Platform.isAndroid || Platform.isIOS) {
      final signIn = GoogleSignIn.instance;
      if (!_androidSignInInitialized) {
        await signIn.initialize(
          serverClientId: config.androidServerClientId.isEmpty ? null : config.androidServerClientId,
        );
        _androidSignInInitialized = true;
      }

      final account = await signIn.authenticate(scopeHint: _scopes);
      final authorization = await account.authorizationClient.authorizeScopes(_scopes);
      return _BearerHttpClient(authorization.accessToken);
    }

    // Windows Desktop: usa OAuth Desktop (Client ID + Secret) com refresh token salvo localmente
    if (!config.hasDesktopConfig) {
      throw StateError(
        'Configure primeiro o Client ID e Client Secret (OAuth Desktop) em "Configurar Google Drive".',
      );
    }

    final clientId = auth.ClientId(config.desktopClientId, config.desktopClientSecret);
    final tokenFile = await _tokensFile();

    if (await tokenFile.exists()) {
      try {
        final raw = jsonDecode(await tokenFile.readAsString()) as Map<String, dynamic>;
        final creds = auth.AccessCredentials(
          auth.AccessToken(
            raw['type'] as String,
            raw['data'] as String,
            DateTime.parse(raw['expiry'] as String).toUtc(),
          ),
          raw['refreshToken'] as String?,
          (raw['scopes'] as List).map((e) => e.toString()).toList(),
        );
        final refreshing = auth.autoRefreshingClient(clientId, creds, http.Client());
        return refreshing;
      } catch (_) {
        // Se o token salvo estiver corrompido, solicita login novamente
      }
    }

    final authClient = await auth.clientViaUserConsent(
      clientId,
      _scopes,
      (url) {
        _openBrowserWindows(url);
      },
    );

    final c = authClient.credentials;
    await tokenFile.writeAsString(
      jsonEncode({
        'type': c.accessToken.type,
        'data': c.accessToken.data,
        'expiry': c.accessToken.expiry.toUtc().toIso8601String(),
        'refreshToken': c.refreshToken,
        'scopes': c.scopes,
      }),
    );

    return authClient;
  }

  Future<String> _ensureFolder(drive.DriveApi api, String name, {String? parentId}) async {
    final parentClause = parentId != null ? " and '$parentId' in parents" : " and 'root' in parents";
    final q = "name = '$name' and mimeType = 'application/vnd.google-apps.folder' and trashed = false$parentClause";
    final res = await api.files.list(q: q, spaces: 'drive', $fields: 'files(id, name)');
    if (res.files != null && res.files!.isNotEmpty && res.files!.first.id != null) {
      return res.files!.first.id!;
    }

    final folder = drive.File()
      ..name = name
      ..mimeType = 'application/vnd.google-apps.folder'
      ..parents = parentId != null ? [parentId] : null;
    final created = await api.files.create(folder, $fields: 'id');
    return created.id!;
  }

  Future<drive.File?> _findFile(drive.DriveApi api, String name, String parentId) async {
    final q = "name = '$name' and '$parentId' in parents and trashed = false";
    final res = await api.files.list(q: q, spaces: 'drive', $fields: 'files(id, name, modifiedTime)');
    if (res.files != null && res.files!.isNotEmpty) {
      return res.files!.first;
    }
    return null;
  }

  Future<void> _uploadJsonFile(
    drive.DriveApi api, {
    required String name,
    required String parentId,
    required String jsonContent,
    String? existingFileId,
  }) async {
    final bytes = utf8.encode(jsonContent);
    final media = drive.Media(Stream.value(bytes), bytes.length, contentType: 'application/json');
    if (existingFileId != null) {
      await api.files.update(drive.File()..name = name, existingFileId, uploadMedia: media);
    } else {
      final meta = drive.File()
        ..name = name
        ..parents = [parentId];
      await api.files.create(meta, uploadMedia: media);
    }
  }

  /// Sincronização 1-Clique:
  /// 1. Garante pasta isolada padaria_511_data/{sync, backups}
  /// 2. Baixa latest_sync.json (se existir) e mescla por UUID + updatedAt
  /// 3. Salva snapshot diário backup_YYYY-MM-DD.json
  /// 4. Envia o latest_sync.json mesclado de volta ao Drive
  /// 5. No Windows, remove backups > 30 dias do Drive
  Future<DriveSyncSummary> syncNow({bool pruneOldDriveBackups = true}) async {
    final httpClient = await _obtainAuthenticatedClient();
    try {
      final api = drive.DriveApi(httpClient);
      final rootId = await _ensureFolder(api, _rootFolderName);
      final syncFolderId = await _ensureFolder(api, _syncSubfolder, parentId: rootId);
      final backupsFolderId = await _ensureFolder(api, _backupsSubfolder, parentId: rootId);

      // 1. Puxa e mescla latest_sync.json se existir
      int mergedCount = 0;
      final existingLatest = await _findFile(api, _latestFileName, syncFolderId);
      if (existingLatest?.id != null) {
        final downloaded = await api.files.get(
          existingLatest!.id!,
          downloadOptions: drive.DownloadOptions.fullMedia,
        );
        if (downloaded is drive.Media) {
          final remoteJson = await utf8.decoder.bind(downloaded.stream).join();
          if (remoteJson.trim().isNotEmpty) {
            final mergeResult = await syncEngine.mergeSyncJson(remoteJson);
            mergedCount = mergeResult.insertedOrUpdated;
          }
        }
      }

      // 2. Gera snapshot consolidado após o merge
      final mergedJson = await syncEngine.buildSyncJson();

      // 3. Atualiza latest_sync.json
      await _uploadJsonFile(
        api,
        name: _latestFileName,
        parentId: syncFolderId,
        jsonContent: mergedJson,
        existingFileId: existingLatest?.id,
      );

      // 4. Salva backup diário em backups/backup_YYYY-MM-DD.json
      final todayStamp = DateFormat('yyyy-MM-dd').format(DateTime.now());
      final backupName = 'backup_$todayStamp.json';
      final existingBackup = await _findFile(api, backupName, backupsFolderId);
      await _uploadJsonFile(
        api,
        name: backupName,
        parentId: backupsFolderId,
        jsonContent: mergedJson,
        existingFileId: existingBackup?.id,
      );

      // 5. No Windows: mantém apenas a janela móvel de 30 dias em backups/ no Drive
      int cleaned = 0;
      if (pruneOldDriveBackups && Platform.isWindows) {
        final cutoff = DateTime.now().toUtc().subtract(const Duration(days: 30));
        final listed = await api.files.list(
          q: "'$backupsFolderId' in parents and trashed = false",
          spaces: 'drive',
          $fields: 'files(id, name, modifiedTime)',
        );
        for (final f in listed.files ?? <drive.File>[]) {
          final mod = f.modifiedTime;
          if (f.id != null && mod != null && mod.isBefore(cutoff)) {
            await api.files.delete(f.id!);
            cleaned++;
          }
        }
      }

      return DriveSyncSummary(
        pulledAndMerged: mergedCount,
        backupsCleaned: cleaned,
        uploadedNewSnapshot: true,
        syncedAt: DateTime.now(),
      );
    } finally {
      httpClient.close();
    }
  }
}