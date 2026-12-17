import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../app/app_controller.dart';
import '../core/backup/backup_service.dart';
import '../core/backup/drive_backup.dart';
import 'common.dart';

class BackupPage extends StatefulWidget {
  const BackupPage({super.key, required this.controller});
  final AppController controller;

  @override
  State<BackupPage> createState() => _BackupPageState();
}

class _BackupPageState extends State<BackupPage> {
  final password = TextEditingController();
  final repeated = TextEditingController();
  bool busy = false;
  String? message;
  List<DriveBackupFile> driveFiles = const [];
  List<File> recoveryFiles = const [];
  bool showPassword = false;

  BackupService get service => BackupService(widget.controller.repository.db);

  @override
  void initState() {
    super.initState();
    _loadLocalRecovery();
  }

  @override
  void dispose() {
    password.dispose();
    repeated.dispose();
    super.dispose();
  }

  String get _filename =>
      'meu_oficio_${DateFormat('yyyyMMdd_HHmmss_SSS').format(DateTime.now())}.oficio';

  void _validateNewPassword() {
    if (password.text.length < 12) {
      throw ArgumentError('A senha precisa ter pelo menos 12 caracteres.');
    }
    if (password.text != repeated.text) {
      throw ArgumentError('A confirmação da senha não corresponde.');
    }
  }

  Future<void> _run(Future<void> Function() action) async {
    if (busy) return;
    setState(() {
      busy = true;
      message = null;
    });
    try {
      await action();
    } catch (error) {
      if (mounted) {
        showMessage(context, friendlyError(error));
        setState(() => message =
            error is ArgumentError || error is StateError || error is FormatException
                ? friendlyError(error)
                : 'Não foi possível concluir. Verifique a senha, '
                  'o arquivo e as configurações da conta Google.');
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  // A backup captures the structured SQLite records, not standalone PDF files.
  // Those must be exported individually from Meus documentos.
  Future<Directory> _recoveryDirectory() async {
    final home = await getApplicationDocumentsDirectory();
    final folder = Directory('${home.path}/recovery');
    if (!await folder.exists()) await folder.create(recursive: true);
    return folder;
  }

  Future<void> _loadLocalRecovery() async {
    final folder = await _recoveryDirectory();
    final files = await folder.list().where((entity) =>
        entity is File && entity.path.endsWith('.oficio')).cast<File>().toList();
    files.sort((a, b) => b.path.compareTo(a.path));
    if (mounted) setState(() => recoveryFiles = files);
  }

  Future<void> _exportLocal() => _run(() async {
        _validateNewPassword();
        final bytes = await service.encryptCurrent(password.text);
        await SharePlus.instance.share(ShareParams(
          title: 'Backup criptografado do Meu Ofício',
          files: [XFile.fromData(bytes,
              mimeType: 'application/octet-stream')],
          fileNameOverrides: [_filename],
        ));
        if (mounted) {
          setState(() => message =
              'Arquivo preparado e enviado ao compartilhamento. '
              'Confirme que foi salvo no destino escolhido.');
        }
      });

  Future<void> _uploadDrive() => _run(() async {
        _validateNewPassword();
        final bytes = await service.encryptCurrent(password.text);
        final id = await DriveBackup.instance.upload(bytes, _filename);
        if (mounted) {
          setState(() => message =
              'Backup enviado e tamanho confirmado no Drive. ID: $id');
        }
      });

  Future<void> _refreshDrive() => _run(() async {
        final files = await DriveBackup.instance.list();
        if (mounted) {
          setState(() {
            driveFiles = files;
            message = files.isEmpty
                ? 'Não há backups do Meu Ofício na pasta privada do Drive.'
                : '${files.length} cópia(s) encontradas.';
          });
        }
      });

  Future<void> _importLocal() => _run(() async {
        final picked = await FilePicker.platform.pickFiles(
          // Android may not map the custom .oficio extension to a MIME type.
          type: FileType.any,
          allowMultiple: false,
          withData: false,
        );
        if (picked == null || picked.files.isEmpty) return;
        final file = picked.files.single;
        if (!file.name.toLowerCase().endsWith('.oficio')) {
          throw const FormatException('Selecione um arquivo .oficio.');
        }
        final path = file.path;
        if (path == null) {
          throw const FormatException('O arquivo não está disponível localmente.');
        }
        final selected = File(path);
        if (await selected.length() > BackupService.maxFileBytes) {
          throw const FormatException(
            'Backup maior que o limite permitido de 64 MiB.',
          );
        }
        final bytes = await selected.readAsBytes();
        await _confirmRestore(bytes);
      });

  Future<void> _confirmRestore(Uint8List encrypted) async {
    final passphrase = password.text;
    // Decrypt and validate before touching the database.
    final snapshot = await BackupService.decryptSnapshot(
        encrypted, passphrase);
    if (!mounted) return;
    final tables = snapshot['tables'] as Map;
    final clients = (tables['clients'] as List).length;
    final jobs = (tables['jobs'] as List).length;
    final items = (tables['finance_entries'] as List).length;
    final proofs = (tables['payment_proofs'] as List?)?.length ?? 0;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Substituir dados atuais?'),
        content: Text(
          'Este backup contém $clients clientes, $jobs serviços e '
          '$items lançamentos e $proofs comprovantes.\n\n'
          'Se confirmar, os dados atuais serão substituídos. '
          'Antes disso, criaremos uma cópia criptografada de recuperação '
          'neste aparelho com a senha informada agora. A cópia será perdida '
          'se o aplicativo for desinstalado.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancelar')),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Restaurar dados')),
        ],
      ),
    );
    if (confirmed != true) return;

    // Never replace existing records unless the safety backup was written.
    final safeFile = File(
        '${(await _recoveryDirectory()).path}/pre_restore_$_filename');
    final safe = await service.encryptCurrent(passphrase);
    final temporary = File('${safeFile.path}.tmp');
    try {
      await temporary.writeAsBytes(safe, flush: true);
      await temporary.rename(safeFile.path);
    } finally {
      if (await temporary.exists()) await temporary.delete();
    }
    await service.restore(snapshot);
    // The transaction has committed. Do not report a failed restore if only
    // the in-memory view or recovery file listing could not be refreshed.
    try {
      await widget.controller.plugins.reload();
      await widget.controller.refresh();
      await _loadLocalRecovery();
    } catch (_) {
      if (mounted) {
        const warning = 'Dados restaurados. Feche e abra o aplicativo para atualizar a tela.';
        setState(() => message = warning);
        showMessage(context, warning);
      }
      return;
    }
    if (mounted) {
      setState(() => message =
          'Dados restaurados. A cópia anterior está disponível em '
          '“Cópias anteriores neste aparelho”.');
    }
  }

  Future<void> _restoreDrive(DriveBackupFile file) => _run(() async {
        final data = await DriveBackup.instance.download(file.id);
        await _confirmRestore(data);
      });

  Future<void> _restoreRecovery(File file) => _run(() async {
        if (await file.length() > BackupService.maxFileBytes) {
          throw const FormatException('Cópia acima de 64 MiB.');
        }
        await _confirmRestore(await file.readAsBytes());
      });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return PopScope(
      canPop: !busy,
      child: Scaffold(
      appBar: AppBar(title: const Text('Backup e recuperação')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 34),
        children: [
          Card(child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Proteja os seus dados',
                style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              const Text('Os backups são criptografados no celular com '
                  'uma senha sua antes de sair do aplicativo. '
                  'Guarde essa senha: não podemos recuperá-la.\n\n'
                  'Até 64 MiB, incluindo comprovantes. Copie os PDFs gerados '
                  'separadamente. Novos backups exigem a versão atual ou posterior.'),
              const SizedBox(height: 14),
              TextField(
                controller: password,
                enabled: !busy,
                obscureText: !showPassword,
                autocorrect: false,
                decoration: InputDecoration(
                  labelText: 'Senha do backup (mínimo 12 caracteres)',
                  suffixIcon: IconButton(
                    tooltip: showPassword ? 'Ocultar' : 'Mostrar',
                    onPressed: () => setState(() => showPassword = !showPassword),
                    icon: Icon(showPassword
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: repeated,
                enabled: !busy,
                obscureText: !showPassword,
                autocorrect: false,
                decoration: const InputDecoration(
                    labelText: 'Repita a senha para criar um backup'),
              ),
              const SizedBox(height: 8),
              Text('Para restaurar, basta digitar a senha no primeiro campo.',
                style: theme.textTheme.bodySmall),
            ]),
          )),
          const SizedBox(height: 14),
          FilledButton.icon(
            onPressed: busy ? null : _exportLocal,
            icon: const Icon(Icons.save_alt),
            label: const Text('Exportar arquivo criptografado'),
          ),
          const SizedBox(height: 7),
          if (DriveBackup.configured) OutlinedButton.icon(
            onPressed: busy ? null : _uploadDrive,
            icon: const Icon(Icons.cloud_upload_outlined),
            label: const Text('Salvar uma cópia no Google Drive'),
          ),
          const SizedBox(height: 7),
          OutlinedButton.icon(
            onPressed: busy ? null : _importLocal,
            icon: const Icon(Icons.folder_open_outlined),
            label: const Text('Restaurar de um arquivo .oficio'),
          ),
          const SizedBox(height: 14),
          if (DriveBackup.configured) ...[
          Text('Backups no Google Drive',
            style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          Text('Acessa somente a pasta privada deste aplicativo. '
            'Precisa de internet e configuração OAuth.',
            style: theme.textTheme.bodySmall),
          Align(alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: busy ? null : _refreshDrive,
              icon: const Icon(Icons.refresh),
              label: const Text('Consultar minhas cópias'),
            )),
          for (final file in driveFiles)
            Card(child: ListTile(
              leading: const Icon(Icons.cloud_done_outlined),
              title: Text(file.name, maxLines: 1,
                  overflow: TextOverflow.ellipsis),
              subtitle: Text(file.createdAt == null
                ? 'Data indisponível'
                : DateFormat('dd/MM/yyyy HH:mm').format(file.createdAt!.toLocal())),
              trailing: TextButton(
                onPressed: busy ? null : () => _restoreDrive(file),
                child: const Text('Restaurar')),
            )),
          const SizedBox(height: 12),
          ],
          Text('Cópias anteriores neste aparelho',
            style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold)),
          const SizedBox(height: 5),
          Text('São cópias criadas antes de restaurar outros backups. '
            'Não sobrevivem à desinstalação.',
            style: theme.textTheme.bodySmall),
          for (final file in recoveryFiles)
            Card(child: ListTile(
              leading: const Icon(Icons.history),
              title: Text(file.uri.pathSegments.last,
                maxLines: 1, overflow: TextOverflow.ellipsis),
              trailing: TextButton(
                onPressed: busy ? null : () => _restoreRecovery(file),
                child: const Text('Restaurar')),
            )),
          if (busy) const Padding(
            padding: EdgeInsets.all(18),
            child: Center(child: CircularProgressIndicator())),
          if (message != null) Padding(
            padding: const EdgeInsets.all(12),
            child: SelectableText(message!)),
        ],
      ),
    ));
  }
}
