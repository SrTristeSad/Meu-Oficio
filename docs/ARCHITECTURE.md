# Arquitetura de Meu Ofício

## Base gratuita
Flutter + SQLite local. `AppController` mantém visualizações atualizadas quando cadastros mudam. Persistência fica no repositório; o núcleo segue operável sem login, rede ou plugins.

## Integridade financeira
Banco v3, com migrações sequenciais v1→v2→v3 e v2→v3. Valores são guardados em centavos inteiros. Recebimento vinculado a serviço usa transação SQL. Lançamentos errados são marcados como estornados (`is_void=1`), preservando valor, motivo e auditoria. Somatórias excluem estornos. Cancelamentos com pagamentos ativos são bloqueados.

## PDF offline
`PdfDocuments`: orçamento, recibo de pagamento declarado pelo profissional e relatório por período. O pacote `printing` compartilha PDFs; não há dependência de fontes baixadas da internet. Documentos não são fiscais e não constituem verificação bancária.

## Backup criptografado
`BackupService`: leitura consistente das quatro tabelas em transação, JSON versionado e criptografia AES-256-GCM com PBKDF2-HMAC-SHA256 (310.000 iterações, salt 16 bytes). Formato .oficio; limite de 16 MiB. Senha nunca persistida. Restore valida dados e substitui as tabelas em uma transação; erros não devem deixar restauração parcial. Antes de substituir, cria cópia local criptografada com a senha informada.
`DriveBackup`: autorização OAuth Google Sign-In v7 (escopo `drive.appdata`) e upload REST resumable. Os arquivos são cifrados antes da rede; novas versões não sobrescrevem as antigas. O Google Cloud precisa ser configurado pelo mantenedor. Sem login, backups locais continuam disponíveis. Não há backup automático nem sincronização permanente.

## Futuro: plugins e rede local
`PluginRegistry` define interfaces/permissionamento básico para plugins embutidos, mas não instala ou vende extensões.
`LocalNetworkGateway` é só contrato: mDNS, TLS, pareamento, permissões por aparelho e idempotência ficam para depois. Nenhuma porta local aberta nesta fase.

## Restrições
Não usar Docker nem GitHub Actions. Não guardar, transferir ou intermediar dinheiro dos autônomos. Manter funcionalidades essenciais gratuitas. Validação no Android físico é requisito antes do primeiro lançamento.

## Clientes e serviços (SQLite v3)
Os novos campos de identificação visual, contato, materiais e planejamento usam ALTER TABLE com defaults para não descartar históricos anteriores. Avatares emoji são textos Unicode; fotos opcionais são JPEG reduzidos e guardados em base64 dentro de clients, portanto acompanham o backup. A auditoria não armazena a foto anterior.

O `MaterialApp` controla o tema, enquanto formulários de cadastro, edição e pagamento são páginas com `State.dispose` próprio, evitando descartar controladores durante a animação de fechamento de modal.
