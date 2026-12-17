# Validação do Android no Windows

**Requisito:** Flutter SDK no PATH, Android SDK/Android Studio instalados e licenças do Android aceitas. O build pode precisar de internet para baixar dependências.

1. Baixe a branch `main` e abra a pasta raiz do projeto no Windows.
2. Execute com duplo clique: `scripts\validar_android.bat`.
3. A janela **não fecha imediatamente**; erros aparecem no terminal e ficam salvos em `build_logs\validacao_android.log`.
4. O script executa `flutter doctor`, conferência dos arquivos Android, `flutter pub get --enforce-lockfile`, `flutter analyze`, `flutter test` e `flutter build apk --debug`.
5. Após sucesso, o APK de teste fica em `build\app\outputs\flutter-apk\app-debug.apk`.

O arquivo `android/app/src/main/AndroidManifest.xml` contém a permissão INTERNET para o Drive; não solicita acesso amplo ao armazenamento nem rede local. Os arquivos Android são versionados; não execute `flutter create` novamente. Para AAB e assinatura, veja [o guia de publicação](PUBLICACAO_PLAY_STORE.md).

## Testes incluídos

- Valores monetários brasileiros (centavos inteiros).
- Contrato de permissões de plugins.
- Geração de PDFs.
- Criptografia, senha incorreta e adulteração de backup.
- Banco SQLite em ambiente de testes, pagamentos parciais, estorno, auditoria, restauração transacional e migração v1→v2.

## Pendências de validação real

- Configuração do OAuth do Google Drive, teste real de autorização e restauração.
- Testes de acessibilidade, celulares modestos, migrações e segurança em dispositivos reais.
- Conferir QR Pix estático e anexos de comprovantes em aparelho real.
- Conferir PDFs com identificação comercial e validade do orçamento.

O script **não usa GitHub Actions**, não faz deploy e não envia dados do usuário a servidores próprios.

## Erro corrigido: FilePickerPlugin não encontrado

Se o Java acusar `cannot find symbol com.mr.flutter.plugin.filepicker.FilePickerPlugin`, a versão `file_picker` 11.x pode não compilar Kotlin com certas configurações AGP 9. Nesta versão o `pubspec.yaml` fixa `file_picker: 10.3.10`, e a restauração usa `FilePicker.platform.pickFiles()`, a API suportada. O BAT de limpeza executa `flutter clean` e `flutter pub get` antes de recompilar, regenerando os registradores de plugins. **Não editar `GeneratedPluginRegistrant.java` manualmente.**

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

## A etapa 6 parece congelada

Quando o BAT chega a `[6/6] Compilando APK Android para depuração`,
o Gradle pode ficar vários minutos trabalhando na primeira compilação.
O script anterior redirecionava **toda** a saída para o log, por isso
a janela parecia congelada. Isso não significa necessariamente erro.

Nesta versão, `BUILDAR.bat` chama um auxiliar PowerShell que imprime
mensagens de acompanhamento a cada ~15 segundos enquanto o processo
estiver em execução, preservando o log `build_logs/validacao_android.log`.

Para conferir o processo em execução na versão antiga, abra
outra janela PowerShell na raiz do projeto e rode:

```powershell
Get-Content .\build_logs\validacao_android.log -Tail 30 -Wait
```

A primeira compilação pode levar 5–20 minutos ou mais dependendo
do PC, downloads e cache. Não encerre a janela só porque não aparece
texto novo. Confira atividade de CPU/disco e novas linhas no log.

Além disso, a versão nova **preserva o cache de compilação** entre
execuções. Apenas use `LIMPAR_E_BUILDAR.bat` para forçar `flutter clean`
quando houver corrupção de cache ou incompatibilidade de plugins.
O APK de teste, quando compilado com sucesso, fica em
`build/app/outputs/flutter-apk/app-debug.apk`.
