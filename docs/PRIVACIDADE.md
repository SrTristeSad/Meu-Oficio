# Privacidade do Meu Ofício

Texto para revisão antes da publicação. O endereço público da política e o contato
do responsável precisam ser definidos na preparação da ficha da Google Play.

O Meu Ofício organiza clientes, pedidos e finanças de trabalhadores autônomos.
Os dados profissionais, contatos, registros financeiros, chave Pix, imagens,
comprovantes e configurações são usados para prestar essas funcionalidades.

Os registros ficam no armazenamento privado do Android. Não existe conta própria
obrigatória, publicidade ou sincronização automática com um servidor do Meu Ofício.
O banco SQLite não tem criptografia própria. A proteção opcional do aplicativo usa
a credencial de tela do Android, sem receber ou guardar a credencial. Quando ativa,
cobre o conteúdo ao sair do aplicativo e impede capturas de tela. Ela não protege
arquivos já compartilhados, exportados ou acessíveis fora do aplicativo.

O backup manual é cifrado com AES-GCM e senha escolhida pelo usuário. A senha não
é recuperável pelo aplicativo. O backup automático do Android é desativado para
os dados internos, incluindo as regras de transferência entre aparelhos.
Quando configurado e solicitado pelo usuário, o Google Drive recebe o arquivo
cifrado na pasta de dados privada da própria conta Google. A autenticação é
gerenciada pelo Google. O usuário pode remover cópias e revogar acesso por meio
da sua conta Google.

PDFs gerados são salvos na pasta pública Documentos/Meu Ofício e podem ser
compartilhados por ação do usuário. Esses PDFs são externos ao backup interno.
O aplicativo gera QR Pix estático usando a chave fornecida pelo profissional.
Não movimenta dinheiro nem verifica pagamentos bancários. Os comprovantes
anexados são registros manuais.

Plugins declarativos descrevem telas e guias permitidos, sem executar código
externo arbitrário. As permissões podem ser revistas no aplicativo.

Os dados são mantidos até o usuário removê-los, restaurar uma cópia ou limpar os
dados do aplicativo nas configurações do Android. Limpar os dados remove o banco,
as configurações e as cópias internas. Backups exportados, backups no Drive e PDFs
públicos devem ser removidos separadamente. Destinos de compartilhamento podem
manter cópias sob suas próprias políticas.

O aplicativo apresenta esta informação em Mais > Segurança e privacidade.
