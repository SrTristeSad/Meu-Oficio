# Arquitetura de Meu Ofício

## Regras de produto
O app-base precisa funcionar sem plugin e sem internet. Nunca bloquear acesso a dados próprios ou backup para incentivar compras. Toda cobrança Pix deverá ir diretamente para a conta do profissional; comprovantes não constituem confirmação bancária.

## Dados locais
Banco SQLite versionado; valores monetários **somente em centavos inteiros**. Clientes, serviços e lançamentos possuem IDs locais e timestamps. Receitas efetivamente recebidas não se confundem com valores a receber. Pagamentos vinculados a serviços devem ser atômicos, sem duplicação em caso de nova tentativa.

## Plugins (mais tarde)
O contrato `CorePlugin` separa o módulo do núcleo. O núcleo oferece APIs versionadas e permissões por capacidade; extensões não abrem o banco SQLite diretamente. Plugins não instalados não devem afetar o fluxo gratuito. No futuro, avaliar Play Feature Delivery e compras digitais via Google Play Billing; o contrato atual **não** instala código e **não** valida compras.

## Rede local (mais tarde)
Descoberta via NSD/mDNS, pareamento por QR, chaves por dispositivo, TLS, controle de permissões e identificação idempotente de comandos. **Nenhum servidor ou porta de rede foi aberto nesta fase.** Android pode limitar serviços em segundo plano; a conexão deve mostrar seu estado real.

## Backup (mais tarde)
Exportação independente e Google Drive opcional com criptografia, múltiplas versões e restauração verificada. Nunca mostrar "protegido" enquanto não existir backup concluído.

## Evolução do banco
Alterações de schema requerem migração `onUpgrade` explícita, testes e preservação dos dados. Nunca apagar ou recriar tabelas para corrigir atualização.
