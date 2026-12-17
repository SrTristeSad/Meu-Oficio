import 'package:flutter/material.dart';

import 'privacy_gate.dart';
import 'common.dart';

/// Local disclosure. The public policy URL and developer contact are supplied
/// when the real Play Store listing is configured.
class PrivacyPage extends StatelessWidget {
  const PrivacyPage({super.key});

  @override
  Widget build(BuildContext context) {
    final lock = DeviceLockScope.maybeOf(context);
    final available = lock != null && lock.platform.supported && lock.ready;
    return Scaffold(
      appBar: AppBar(title: const Text('Segurança e privacidade')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 10, 18, 28),
        children: [
          Text(
            'Proteção neste aparelho',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Bloqueio ao abrir o aplicativo'),
            subtitle: const Text(
              'Usa o PIN, padrão ou senha do Android. '
              'Também bloqueia ao sair do app e impede capturas de tela.',
            ),
            value: lock?.enabled ?? false,
            onChanged:
                available && !lock.busy
                    ? (value) async {
                      final changed = await lock.configure(value);
                      if (!changed &&
                          context.mounted &&
                          lock.error != null &&
                          !lock.locked) {
                        showMessage(context, lock.error!);
                      }
                    }
                    : null,
          ),
          if (!available)
            const Text(
              'A proteção por bloqueio de tela está disponível no Android.',
            ),
          if (lock?.busy == true) const LinearProgressIndicator(),
          if (lock?.enabled == true)
            OutlinedButton.icon(
              onPressed: lock!.busy ? null : lock.lockNow,
              icon: const Icon(Icons.lock_outline),
              label: const Text('Bloquear agora'),
            ),
          const SizedBox(height: 10),
          const Text(
            'A proteção controla o acesso pelo aplicativo. '
            'O banco SQLite usa o armazenamento privado do Android, '
            'sem criptografia própria. Documentos e cópias exportadas '
            'podem permanecer acessíveis fora do aplicativo.',
          ),
          const SizedBox(height: 20),
          Text(
            'Privacidade do Meu Ofício',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const _Section(
            'Dados utilizados',
            'O app guarda dados profissionais, contatos e informações de clientes, '
                'pedidos, registros financeiros, chave Pix, fotos, comprovantes e '
                'preferências para organizar seu trabalho. Os dados permanecem '
                'no aparelho, salvo quando você escolhe exportar, compartilhar '
                'ou fazer backup no Google Drive.',
          ),
          const _Section(
            'Pix e comprovantes',
            'O código Pix é gerado localmente com a sua chave. O app não '
                'confirma pagamentos no banco, não movimenta dinheiro e não '
                'guarda a senha bancária. Comprovantes são anexos informados por você.',
          ),
          const _Section(
            'Internet e compartilhamento',
            'Não há conta própria obrigatória, publicidade ou sincronização '
                'automática com servidor do Meu Ofício. O Google Drive, quando '
                'disponível e escolhido por você, recebe uma cópia criptografada '
                'na pasta privada do app em sua conta Google. O login é gerenciado '
                'pelo Google. Ao compartilhar um PDF ou backup, o destino escolhido '
                'pode guardar sua própria cópia.',
          ),
          const _Section(
            'Backups e retenção',
            'Os backups manuais usam criptografia AES-GCM e uma senha que '
                'você escolhe. A senha não pode ser recuperada pelo app. '
                'O backup automático do Android para os dados internos é desativado. '
                'As informações ficam no aparelho até você removê-las, restaurar '
                'ou apagar os dados do app. PDFs públicos não entram no backup.',
          ),
          const _Section(
            'Apagar seus dados',
            'Nas configurações do Android, abra Informações do aplicativo, '
                'Armazenamento e Limpar dados. Isso remove os cadastros locais '
                'e as cópias de recuperação internas. Faça um backup antes se '
                'quiser conservar os dados. Para excluir completamente suas '
                'cópias, remova também PDFs da pasta Documentos/Meu Ofício, '
                'arquivos .oficio exportados e backups da sua conta Google Drive. '
                'Cópias compartilhadas precisam ser removidas nos respectivos destinos.',
          ),
          const _Section(
            'Plugins',
            'Plugins declarativos importados descrevem telas e guias '
                'permitidos pelo app. Você pode rever suas permissões em '
                'Mais > Plugins gratuitos. Eles não executam código de terceiros.',
          ),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section(this.title, this.body);
  final String title;
  final String body;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 5),
        Text(body),
      ],
    ),
  );
}
