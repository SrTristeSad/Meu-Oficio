# Meu Ofício

Aplicativo Android de gestão de trabalhadores autônomos, **offline-first**, com base gratuita e arquitetura preparada para plugins opcionais.

> **Em desenvolvimento:** a implementação foi enviada ao GitHub, porém NÃO foi compilada nem testada em Android neste ambiente. Não armazene dados reais antes de validar testes de integridade, backup e migração.

## Código já incluído nesta branch

- Interface Flutter com tema claro/escuro, painel Início, Clientes, Serviços, Finanças e Mais.
- SQLite: cadastro e edição de clientes/serviços, status, valores a receber, receitas, despesas e pagamentos parciais.
- Migrações SQLite v1→v2→v3: estornos marcados e auditados, sem apagar a história financeira.
- Gráficos semanais, mensais e anuais com receitas/despesas reais.
- Geração de orçamento, recibo de **recebimento registrado manualmente** e relatório financeiro em **PDF offline**, compartilháveis.
- Backups portáteis criptografados (.oficio), restauração completa com confirmação e cópia pré-restauração local.
- Envio e consulta manual de backups cifrados à `appDataFolder` do próprio usuário no Google Drive, sujeito à configuração OAuth.
- Contratos de módulos/plugins e comunicação em rede local: **preparados, ainda não operacionais**.

**Ainda não há Pix operacional, anexos, sincronização Wi-Fi, plugin comercial, compra interna ou backup automático.** O programa não processa nem guarda dinheiro de terceiros. Os PDFs gerados não são notas fiscais.

## Como preparar Android localmente

Tenha Flutter SDK (Dart >=3.7), Android SDK e Java/Gradle adequados. O repositório ainda não contém os arquivos Android gerados; produza-os na raiz:

```bash
flutter create --platforms=android --project-name meu_oficio --org com.srtriste .
flutter pub get
flutter analyze
flutter test
flutter run
```

Em seguida, valide e versione os arquivos Android gerados, com permissões de rede e assinaturas correspondentes. Não execute GitHub Actions (não usamos CI remoto neste projeto).

## Como ativar o Google Drive (não exige backend)

1. Crie um projeto no **Google Cloud Console** e ative a **Google Drive API**.
2. Configure consentimento OAuth para o escopo mínimo `https://www.googleapis.com/auth/drive.appdata`.
3. Cadastre um OAuth Android para `com.srtriste.meu_oficio` com SHA-1 de depuração e de produção (incluindo Play App Signing quando aplicável).
4. Cadastre também um cliente OAuth **Web** no mesmo projeto.
5. Passe o ID público do cliente Web via `--dart-define=GOOGLE_WEB_CLIENT_ID=xxxx.apps.googleusercontent.com` ou configure equivalente na compilação. **Nunca envie segredo de cliente nem tokens ao GitHub.**
6. Teste autorização, upload, consulta, restauração e permissão revogada em aparelho real.

A rotina Drive é **manual**. Cada cópia é cifrada no celular com AES-256-GCM; a senha é derivada com PBKDF2 (salt aleatório) e **não é guardada**. Perder a senha significa perder o acesso aos backups. O app salva também cópias pré-restauração no armazenamento interno, mas elas são apagadas na desinstalação.

## Segurança e limites atuais

Valores financeiros usam centavos inteiros. Um serviço com pagamentos não pode ser reduzido para valor menor que o já recebido. Os estornos têm justificativa e as somas ignoram lançamentos estornados. Nenhum comprovante de imagem confirma automaticamente um pagamento.

O formato de backup atual inclui quatro tabelas (clientes, serviços, lançamentos e eventos de auditoria), não inclui anexos e possui limite de 16 MiB.

Consulte `docs/ARCHITECTURE.md` e `docs/ROADMAP.md` antes de evoluir os módulos.

## Testar e compilar no Windows sem GitHub Actions

Execute com duplo clique `scripts/validar_android.bat` na raiz do repositório. A janela **permanece aberta**, verifica Flutter e Android, prepara o scaffolding nativo, executa `flutter analyze`, `flutter test` e tenta gerar `build/app/outputs/flutter-apk/app-debug.apk`.

O log é gravado em `build_logs/validacao_android.log`. Consulte também [as instruções de validação](docs/VALIDACAO_ANDROID.md). O APK de depuração é somente para testes, não para publicação na Google Play.

## Correção de compilação Android — file_picker

A versão 11.x do `file_picker` apresentou uma incompatibilidade com Android Gradle Plugin 9, onde `FilePickerPlugin` não é compilado. Até validar uma atualização mais recente, o projeto fixa **`file_picker: 10.3.10`** e usa a API `FilePicker.platform.pickFiles()`. O script `BUILDAR.bat` agora executa limpeza `flutter clean` antes de reinstalar dependências. Não altere manualmente `GeneratedPluginRegistrant.java`.

## Formulários completos e correção de navegação

O banco SQLite agora é v3 e preserva registros de versões anteriores por migração. Clientes aceitam avatar por emoji ou foto opcional reduzida, contato, endereço e anotações. Serviços aceitam nome, emoji, categoria, descrição, materiais, local e data prevista. A criação/edição e os lançamentos financeiros usam páginas próprias, sem descartar controladores antes da desmontagem. Consulte [detalhes e testes](docs/FORMULARIOS_E_MIGRACAO_V3.md). Essas alterações precisam de validação Android real.
