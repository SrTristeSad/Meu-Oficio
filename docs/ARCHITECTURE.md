# Arquitetura de Meu Ofício

## Base gratuita
Flutter + SQLite local. `AppController` mantém visualizações atualizadas quando cadastros mudam. Persistência fica no repositório; o núcleo segue operável sem login, rede ou plugins.

## Integridade financeira
Banco v4, com migrações sequenciais v1→v2→v3→v4, v2→v3→v4 e v3→v4. Valores são guardados em centavos inteiros. Recebimento vinculado a serviço usa transação SQL. Lançamentos errados são marcados como estornados (`is_void=1`), preservando valor, motivo e auditoria. Somatórias excluem estornos. Cancelamentos com pagamentos ativos são bloqueados.

## PDF offline
`PdfDocuments`: orçamento, recibo de pagamento declarado pelo profissional e relatório por período. O pacote `printing` compartilha PDFs; não há dependência de fontes baixadas da internet. Documentos não são fiscais e não constituem verificação bancária.

## Backup criptografado
`BackupService`: snapshot consistente das sete tabelas em transação, JSON versionado e criptografia AES-256-GCM com PBKDF2-HMAC-SHA256 (310.000 iterações, salt 16 bytes). Formato .oficio; limite de 16 MiB. Senha nunca persistida. Restore valida dados e substitui as tabelas em uma transação; erros não devem deixar restauração parcial. Antes de substituir, cria cópia local criptografada com a senha informada.
`DriveBackup`: autorização OAuth Google Sign-In v7 (escopo `drive.appdata`) e upload REST resumable. Os arquivos são cifrados antes da rede; novas versões não sobrescrevem as antigas. O Google Cloud precisa ser configurado pelo mantenedor. Sem login, backups locais continuam disponíveis. Não há backup automático nem sincronização permanente.

## Plugins opcionais
`PluginRegistry` define contratos e concessões de permissões para módulos. A extensão opcional de rede local foi isolada em `lib/plugins/local_network/`. Sem transportes, portas ou menu principal. A sincronização LAN só existirá após a instalação consciente de um plugin próprio.

## Restrições
Não usar Docker nem GitHub Actions. Não guardar, transferir ou intermediar dinheiro dos autônomos. Manter funcionalidades essenciais gratuitas. Validação no Android físico é requisito antes do primeiro lançamento.

## Clientes e serviços (SQLite v3)
Os novos campos de identificação visual, contato, materiais e planejamento usam ALTER TABLE com defaults para não descartar históricos anteriores. Avatares emoji são textos Unicode; fotos opcionais são JPEG reduzidos e guardados em base64 dentro de clients, portanto acompanham o backup. A auditoria não armazena a foto anterior.

O `MaterialApp` controla o tema, enquanto formulários de cadastro, edição e pagamento são páginas com `State.dispose` próprio, evitando descartar controladores durante a animação de fechamento de modal.

## SQLite v4 — caixa e materiais
A tabela `job_materials` registra quantidade em milésimos, preço unitário em centavos, pagador (cliente ou prestador) e eventual lançamento financeiro associado. Custo do prestador e lucro estimado são **projeções**; apenas ao confirmar a compra é criado `finance_entries.type='expense'` em transação, sem incluir despesas do cliente. Materiais pagos tornam-se imutáveis até o estorno. A nova tabela `payment_proofs` guarda anexos locais (até 1,25 MB por arquivo), sem conferir liquidação bancária. `app_settings` registra nome/avatar profissional e dados de uma chave Pix estática.

O Pix é um BR Code EMV com CRC16/CCITT, mostrado por QR e Copia e Cola, sem intermediador. Nome/cidade normalizados para ASCII. O QR **solicita** um pagamento e nunca altera automaticamente o saldo.

O backup cifrado passou ao esquema de dados 4 e continua aceitando backups de dados 2/3. Arquivos grandes acima de 16 MiB devem ser gerenciados antes da exportação; não usar os anexos como arquivo ilimitado.


## Plugins v1 (revisão 0.4.0)

Foram integrados `PluginManager`, `PluginRegistry`, `OfUiPlugin` e a
tela `PluginsPage` no menu Mais. Consentimento por permissão, ativação e
revogação persistem no armazenamento SQLite existente. Plugins incluídos:
Agenda de serviços (leitura de pedidos) e Resumo de clientes (leitura de
cadastros). Ambos são gratuitos e offline. A rede local não foi ativada.

**Não é sandbox para executar Dart de origem desconhecida.** O código dos
plugins v1 é revisado e compilado no APK. O núcleo oferece somente API
limitada; novos plugins externos exigirão plataforma sandbox/declarativa ou
nova distribuição. Ver `docs/PLUGINS.md` para permissões, lifecycle e backup.
