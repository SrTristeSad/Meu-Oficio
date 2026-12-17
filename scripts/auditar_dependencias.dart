import 'dart:async';
import 'dart:convert';
import 'dart:io';

/// Checks exact resolved public Pub versions against OSV. This does not scan
/// Android Maven dependencies, native SDKs or the application source code.
Future<void> main() async {
  final root = Platform.environment['FLUTTER_ROOT'];
  final flutter = root == null
      ? 'flutter'
      : '$root/bin/flutter${Platform.isWindows ? '.bat' : ''}';
  final context = SecurityContext(withTrustedRoots: true);
  // Respect an explicitly configured trust bundle (corporate proxy, etc.).
  // Never disable certificate validation.
  final trustFile = Platform.environment['SSL_CERT_FILE'];
  if (trustFile != null && trustFile.isNotEmpty) {
    context.setTrustedCertificates(trustFile);
  }
  final client = HttpClient(context: context)
    ..connectionTimeout = const Duration(seconds: 15)
    ..findProxy = HttpClient.findProxyFromEnvironment;
  try {
    final result = await Process.run(flutter, [
      'pub',
      'deps',
      '--json',
    ], runInShell: Platform.isWindows).timeout(const Duration(minutes: 2));
    if (result.exitCode != 0) {
      throw StateError('Não foi possível obter as dependências resolvidas.');
    }
    final graph = jsonDecode(result.stdout as String) as Map<String, dynamic>;
    final packages =
        (graph['packages'] as List)
            .cast<Map<String, dynamic>>()
            .where((package) => package['source'] == 'hosted')
            .toList()
          ..sort(
            (a, b) => (a['name'] as String).compareTo(b['name'] as String),
          );
    if (packages.isEmpty)
      throw StateError('Nenhuma dependência pública encontrada.');
    final request = await client
        .postUrl(Uri.https('api.osv.dev', '/v1/querybatch'))
        .timeout(const Duration(seconds: 20));
    request.headers.contentType = ContentType.json;
    request.write(
      jsonEncode({
        'queries': [
          for (final p in packages)
            {
              'package': {'ecosystem': 'Pub', 'name': p['name']},
              'version': p['version'],
            },
        ],
      }),
    );
    final response = await request.close().timeout(const Duration(seconds: 30));
    if (response.statusCode != 200) {
      throw StateError('OSV indisponível (HTTP ${response.statusCode}).');
    }
    final body = await utf8.decoder
        .bind(response)
        .join()
        .timeout(const Duration(seconds: 30));
    final data = jsonDecode(body) as Map<String, dynamic>;
    final results = data['results'] as List;
    if (results.length != packages.length) {
      throw StateError('Resposta de auditoria incompleta.');
    }
    var affected = 0;
    for (var i = 0; i < packages.length; i++) {
      final row = results[i] as Map<String, dynamic>;
      final vulns = row['vulns'] as List? ?? const [];
      if (vulns.isEmpty) continue;
      affected++;
      final p = packages[i];
      stdout.writeln(
        '${p['name']} ${p['version']}: '
        '${vulns.map((v) => (v as Map)['id']).join(', ')}',
      );
    }
    stdout.writeln(
      'Pacotes consultados: ${packages.length}. Com alertas: $affected.',
    );
    stdout.writeln(
      'A consulta não garante a ausência de vulnerabilidades desconhecidas.',
    );
    if (affected != 0) exitCode = 1;
  } catch (error) {
    stderr.writeln('Auditoria não concluída: $error');
    exitCode = 2;
  } finally {
    client.close(force: true);
  }
}
