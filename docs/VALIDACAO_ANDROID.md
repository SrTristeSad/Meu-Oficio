# Validação do Android no Windows

**Requisito:** Flutter SDK no PATH, Android SDK/Android Studio instalados e licenças do Android aceitas. O build pode precisar de internet para baixar dependências.

1. Baixe a branch `feat/flutter-foundation` e abra a pasta raiz do projeto no Windows.
2. Execute com duplo clique: `scripts\validar_android.bat`.
3. A janela **não fecha imediatamente**; erros aparecem no terminal e ficam salvos em `build_logs\validacao_android.log`.
4. O script executa `flutter doctor`, `flutter create`, `flutter pub get`, `flutter analyze`, `flutter test` e `flutter build apk --debug`.
5. Após sucesso, o APK de teste fica em `build\app\outputs\flutter-apk\app-debug.apk`.

O arquivo `android/app/src/main/AndroidManifest.xml` contém a permissão INTERNET para o Drive; não solicita acesso amplo ao armazenamento nem rede local. Gere o projeto **sem** `flutter create --overwrite`, para preservar as telas existentes.

## Testes incluídos

- Valores monetários brasileiros (centavos inteiros).
- Contrato de permissões de plugins.
- Geração de PDFs.
- Criptografia, senha incorreta e adulteração de backup.
- Banco SQLite em ambiente de testes, pagamentos parciais, estorno, auditoria, restauração transacional e migração v1→v2.

## Pendências que impedem publicar

- Configuração do OAuth do Google Drive, teste real de autorização e restauração.
- Testes de acessibilidade, celulares modestos, migrações e segurança em dispositivos reais.
- Gerador de cobrança Pix real e anexos de comprovantes.
- PDF com identificação comercial completa e validade do orçamento.

O script **não usa GitHub Actions**, não faz deploy e não envia dados do usuário a servidores próprios.

## Erro corrigido: FilePickerPlugin não encontrado

Se o Java acusar `cannot find symbol com.mr.flutter.plugin.filepicker.FilePickerPlugin`, a versão `file_picker` 11.x pode não compilar Kotlin com certas configurações AGP 9. Nesta versão o `pubspec.yaml` fixa `file_picker: 10.3.10`, e a restauração usa `FilePicker.platform.pickFiles()`, a API suportada. O BAT executa `flutter clean` e `flutter pub get` antes de recompilar, regenerando os registradores de plugins. **Não editar `GeneratedPluginRegistrant.java` manualmente.**

Se estiver reaproveitando uma pasta extraída antiga, é preferível extrair o pacote corrigido em **uma pasta nova**, porque os diretórios `android/`, `build/` e `.dart_tool/` antigos podem conter artefatos incompatíveis.

## Teste rápido dos cadastros

Depois de extrair o ZIP atualizado, execute `TESTAR_CADASTROS.bat` na raiz
para repetir **somente os testes de navegação e salvamento**, sem limpar
arquivos Android nem recompilar todos os plugins. O resultado fica em
`build_logs/validacao_cadastros.log`.

O Flutter testa widgets num relógio simulado (`FakeAsync`). Para os testes
que acessam SQLite com `sqflite_common_ffi`, a documentação oficial indica
`databaseFactoryFfiNoIsolate` em lugar da implementação com worker isolate.
A versão anterior aguardava o fim do indicador de progresso enquanto
operações em isolate ainda estavam pendentes, provocando
`pumpAndSettle timed out`.

Se os dois testes passarem, execute `BUILDAR.bat` para validar **toda** a
suíte e gerar o APK. Os testes não foram desativados e ainda conferem os
valores efetivamente persistidos no banco de teste.
