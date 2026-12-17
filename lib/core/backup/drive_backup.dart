import 'dart:convert';
import 'dart:typed_data';

import 'package:google_sign_in/google_sign_in.dart';
import 'package:http/http.dart' as http;

import 'backup_service.dart';

/// The user authorizes access exclusively to this app's hidden Drive folder.
/// It does not require any backend under our control.
class DriveBackup {
  DriveBackup._();
  static final DriveBackup instance = DriveBackup._();

  static const _scope = 'https://www.googleapis.com/auth/drive.appdata';
  static const _webClientId =
      String.fromEnvironment('GOOGLE_WEB_CLIENT_ID', defaultValue: '');

  static bool get configured => _webClientId.isNotEmpty;

  Future<void>? _initialized;
  GoogleSignInAccount? _account;

  Future<void> _ensureInitialized() {
    if (_webClientId.isEmpty) {
      throw StateError(
        'Google Drive não configurado. Informe GOOGLE_WEB_CLIENT_ID '
        'depois de cadastrar o app e habilitar a API Google Drive.',
      );
    }
    return _initialized ??=
        GoogleSignIn.instance.initialize(serverClientId: _webClientId);
  }

  Future<String> _authorizationToken() async {
    await _ensureInitialized();
    _account ??= await GoogleSignIn.instance.authenticate();
    final user = _account!;
    final authorization = await user.authorizationClient
            .authorizationForScopes(const [_scope]) ??
        await user.authorizationClient.authorizeScopes(const [_scope]);
    return authorization.accessToken;
  }

  /// Uploads a new encrypted version; never overwrites old backups.
  /// Returns the remote file identifier after verifying its stored size.
  Future<String> upload(Uint8List encrypted, String fileName) async {
    if (!RegExp(r'^meu_oficio_[0-9_]+\.oficio$').hasMatch(fileName)) {
      throw ArgumentError('Nome de backup inválido.');
    }
    final token = await _authorizationToken();
    final metadataUri = Uri.https(
      'www.googleapis.com', '/upload/drive/v3/files',
      {'uploadType': 'resumable', 'fields': 'id,name,size'},
    );
    final metadata = await http.post(
      metadataUri,
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json; charset=UTF-8',
        'X-Upload-Content-Type': 'application/octet-stream',
        'X-Upload-Content-Length': '${encrypted.length}',
      },
      body: jsonEncode({
        'name': fileName,
        'mimeType': 'application/octet-stream',
        'parents': ['appDataFolder'],
      }),
    );
    if (metadata.statusCode != 200 && metadata.statusCode != 201) {
      throw StateError('Drive rejeitou o envio: HTTP ${metadata.statusCode}.');
    }
    final location = metadata.headers['location'];
    if (location == null) {
      throw StateError('Drive não retornou o endereço de upload.');
    }
    final target = Uri.parse(location);
    if (target.scheme != 'https' ||
        !(target.host == 'googleapis.com' ||
            target.host.endsWith('.googleapis.com'))) {
      throw StateError('Endereço de upload não reconhecido.');
    }
    final uploaded = await http.put(
      target,
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/octet-stream',
        'Content-Length': '${encrypted.length}',
      },
      body: encrypted,
    );
    if (uploaded.statusCode != 200 && uploaded.statusCode != 201) {
      throw StateError('Falha ao concluir o envio: HTTP ${uploaded.statusCode}.');
    }
    final result = jsonDecode(uploaded.body) as Map<String, dynamic>;
    final id = result['id'] as String?;
    if (id == null || id.isEmpty) {
      throw StateError('Drive não confirmou o arquivo criado.');
    }
    final size = int.tryParse('${result['size'] ?? ''}');
    if (size != encrypted.length) {
      throw StateError('O tamanho enviado não foi confirmado pelo Drive.');
    }
    return id;
  }

  /// Enumerate all available backup pages without silently hiding older
  /// versions. The application itself never deletes cloud backups.
  Future<List<DriveBackupFile>> list() async {
    final token = await _authorizationToken();
    final all = <DriveBackupFile>[];
    String? pageToken;

    do {
      final query = <String, String>{
        'spaces': 'appDataFolder',
        'pageSize': '100',
        'orderBy': 'createdTime desc',
        'fields': 'nextPageToken,files(id,name,size,createdTime)',
      };
      if (pageToken != null) query['pageToken'] = pageToken;
      final uri = Uri.https('www.googleapis.com', '/drive/v3/files', query);
      final response = await http.get(uri, headers: {
        'Authorization': 'Bearer $token',
      });
      if (response.statusCode != 200) {
        throw StateError(
          'Não foi possível consultar o Drive: HTTP ${response.statusCode}.',
        );
      }
      final body = jsonDecode(response.body) as Map<String, dynamic>;
      final files = (body['files'] as List<dynamic>? ?? const []);
      for (final item in files) {
        if (item is! Map<String, dynamic>) {
          continue;
        }
        final id = item['id'];
        final name = item['name'];
        if (id is! String || name is! String ||
            !name.startsWith('meu_oficio_') ||
            !name.endsWith('.oficio')) {
          continue;
        }
        all.add(DriveBackupFile(
          id: id,
          name: name,
          createdAt: DateTime.tryParse(item['createdTime'] as String? ?? ''),
        ));
      }
      pageToken = body['nextPageToken'] as String?;
    } while (pageToken != null);

    return all;
  }

  Future<Uint8List> download(String fileId) async {
    if (!RegExp(r'^[A-Za-z0-9_-]+$').hasMatch(fileId)) {
      throw ArgumentError('ID de arquivo inválido.');
    }
    final token = await _authorizationToken();
    final uri = Uri.https('www.googleapis.com', '/drive/v3/files/$fileId',
        {'alt': 'media'});
    final client = http.Client();
    try {
      final request = http.Request('GET', uri)
        ..headers['Authorization'] = 'Bearer $token';
      final response = await client.send(request);
      if (response.statusCode != 200) {
        throw StateError('Não foi possível baixar o backup: HTTP ${response.statusCode}.');
      }
      final bytes = BytesBuilder(copy: false);
      await for (final chunk in response.stream) {
        if (bytes.length + chunk.length > BackupService.maxFileBytes) {
          throw StateError('Backup do Drive acima de 64 MiB.');
        }
        bytes.add(chunk);
      }
      return bytes.takeBytes();
    } finally {
      client.close();
    }
  }
}

class DriveBackupFile {
  const DriveBackupFile({
    required this.id,
    required this.name,
    required this.createdAt,
  });
  final String id;
  final String name;
  final DateTime? createdAt;
}
