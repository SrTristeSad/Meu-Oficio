# Preparação da publicação — Meu Ofício

## Ambiente e versão

- Flutter stable 3.50.3, Dart 3.14.3, JDK 17 ou compatível com o Gradle 9.5.
- Android Studio com Android SDK 36, licenças aceitas e NDK solicitado pelo Flutter.
- Identificador preservado: com.srtriste.meu_oficio.
- Android mínimo: API 24 (Android 7.0, conforme a versão atual do Flutter).
- Target/compile SDK: 36 (Android 16). Não altere o identificador para atualizar o app.
- O versionCode e versionName vêm de pubspec.yaml (atualmente 0.5.0-rc.1+6).
  Aumente o número após o sinal + antes de cada novo envio que exija uma versão maior.
- O Gradle e as dependências Dart estão versionados; não rode flutter create sobre este projeto.

## 1. Chave de upload

Se já existe uma chave de upload cadastrada, **reuse-a**. Não gere outra
para tentar atualizar uma instalação assinada com chave diferente.
Para o primeiro envio, usando o JDK, crie uma chave em uma pasta privada:

```powershell
keytool -genkeypair -v -keystore C:/chaves/meu-oficio-upload.jks -keyalg RSA -keysize 2048 -validity 10000 -alias meu-oficio-upload
```

Crie a pasta primeiro e escolha as senhas no próprio prompt. Copie
`android/key.properties.example` para `android/key.properties`.
Preencha caminho, alias e senhas. Use barras normais no caminho Windows.
Guarde a chave e as senhas em backup seguro e separado. Nunca envie ao
GitHub, ChatGPT ou ao usuário final. O Gradle bloqueia release sem chave.
Ative Play App Signing ao cadastrar o primeiro AAB. A assinatura de
distribuição da Play e a chave de upload podem ser diferentes.

## 2. Compilar no Windows

- `BUILDAR.bat` gera APK debug para teste local, sem chave de produção.
- `PUBLICAR_PLAY_STORE.bat` instala dependências bloqueadas, analisa, testa,
  gera o AAB assinado, verifica a assinatura com jarsigner e registra SHA-256.
  O arquivo fica em `build/app/outputs/bundle/release/app-release.aab`.
  O log fica em `build_logs/publicacao_android.log`.
  O BAT não envia nada para a Play Store.
- Para habilitar o Drive, configure o OAuth conforme README. Antes de chamar
  o BAT no PowerShell, defina `$env:GOOGLE_WEB_CLIENT_ID` com o ID **público**
  do cliente Web; sem isso o Drive permanece desabilitado.
  Para distribuição pela Play, cadastre a impressão digital do certificado
  de assinatura do app da Play, não apenas a chave de upload.
  Confirme consentimento, revogação e backup real antes de habilitar o Drive.

Um APK debug não pode atualizar um APK assinado com outra chave. Exporte
e confirme um backup recuperável antes de mudar de assinatura. Não desinstale
uma versão com dados reais sem verificar a recuperação.

## 3. Validação do pacote

Ainda é necessário gerar um AAB em ambiente com Android SDK e chave real.
Valide com bundletool oficial:

```powershell
java -jar bundletool.jar validate --bundle=build/app/outputs/bundle/release/app-release.aab
java -jar bundletool.jar dump config --bundle=build/app/outputs/bundle/release/app-release.aab
```

Confirme PAGE_ALIGNMENT_16K no resultado e a presença das bibliotecas arm64-v8a.
Além do alinhamento do pacote, verifique o alinhamento ELF das bibliotecas
nativas e execute o app em dispositivo/emulador Android com páginas de 16 KiB.
No Android Studio use APK Analyzer em APKs derivados do bundle e siga o guia
oficial abaixo. A configuração atual não prova compatibilidade de todas
as dependências. Teste também SDK 36, navegação por gestos, botões, teclado,
telas pequenas, interrupções, permissões, PDF público, Pix, backups e migração.
Verifique o manifesto final mesclado e os relatórios de pré-lançamento.

## 4. Ficha da loja e declarações

Sugestão de título: Meu Ofício
Descrição curta: Organize clientes, pedidos, cobranças Pix e finanças, mesmo offline.
Categoria sugerida: Produtividade.

Descrição base: Organize seus serviços e cadastros, acompanhe receitas e
despesas, gere orçamentos e recibos em PDF e prepare cobranças por QR Pix
estático. Os dados são mantidos no aparelho e podem ser exportados em
backup protegido por senha. O app não é um banco, não recebe pagamentos,
não confirma transferências e não emite notas fiscais.

Pendências na conta Play Console:

- [ ] Identidade e contato verdadeiro do desenvolvedor.
- [ ] Política pública de privacidade em página web acessível sem login
  (texto inicial em PRIVACIDADE.md; informar contato real).
- [x] Ícone da loja 512x512, imagem promocional 1024x500 e ficha PT-BR
  preparados em [store/pt-BR](../store/pt-BR/README.md).
- [ ] Validar/substituir as quatro prévias Flutter por capturas reais do
  aplicativo instalado em Android, sem dados pessoais reais.
- [ ] Segurança de dados: declarar conforme o comportamento **do build enviado**.
  Revisar dados de clientes, identidade, fotos, comprovantes e finanças locais,
  exportações voluntárias e Drive opcional, inclusive o SDK de autenticação.
  Não declarar coleta ou compartilhamento sem verificar os critérios da Play.
- [ ] Declarações de anúncios, acesso ao app, público-alvo, classificação
  indicativa e funcionalidades financeiras conforme o uso real. O Pix é
  apenas QR estático; não há processamento ou verificação bancária.
- [ ] Teste interno e relatório de pré-lançamento.
- [ ] Se a conta pessoal foi criada após 13/11/2023, teste fechado com pelo
  menos 12 testadores inscritos continuamente durante 14 dias, seguido
  do pedido de acesso à produção.
- [ ] Revisão e distribuição gradual após aprovação.

Referências oficiais (consultadas em 17/12/2026):

- https://support.google.com/googleplay/android-developer/answer/11926878
- https://docs.flutter.dev/deployment/android
- https://developer.android.com/guide/practices/page-sizes
- https://support.google.com/googleplay/android-developer/answer/14151465
- https://support.google.com/googleplay/android-developer/answer/10144311
- https://support.google.com/googleplay/android-developer/answer/10787469

## 5. GitHub Actions — compilação automática de teste

O workflow `.github/workflows/android.yml` roda em pushes na main e também
pode ser iniciado manualmente em Actions. Usa Flutter 3.50.3 com revisão e
SHA-256 do SDK verificados, Java 17 e SDK Android 36, executa análise estática
e testes antes de compilar.

Ao concluir, abra Actions → Android - testes e build → execução desejada →
Artifacts. O ZIP contém APK debug, AAB release **assinado com chave
descartável de CI**, SHA256SUMS.txt e informações da compilação.
O AAB de CI tem o sufixo NAO-PUBLICAR e nunca deve ser enviado à Play Store.
A chave temporária não é incluída nos artefatos nem no repositório.
O AAB oficial continua sendo construído com a chave de upload privada
pelo PUBLICAR_PLAY_STORE.bat. Os builds CI não habilitam Drive.

O APK debug pode ter assinatura diferente de instalações anteriores.
Não desinstale uma instalação com dados reais sem backup recuperável.
A CI confirma compilação, testes Flutter e verificações estáticas de
alinhamento nativo de 16 KiB; não substitui teste físico/emulador Android
de 16 KiB nem validação final com bundletool e Play Console.

### Resultado da candidata em 17/12/2026

A execução [50159052659](https://github.com/SrTristeSad/Meu-Oficio/actions/runs/50159052659)
do commit c4b89f1 passou nos 109 testes Flutter e na compilação do APK debug
e AAB release de teste. A análise estática registrou 52 apontamentos
informativos, sem erros ou warnings fatais. Assinaturas verificadas na CI;
os dois SHA-256 conferidos no ZIP baixado. A verificação estática local
confirmou 10 bibliotecas do APK, 9 do AAB e PAGE_ALIGNMENT_16K no BundleConfig.
O APK debug possui bibliotecas nativas descomprimidas alinhadas no ZIP.
Nenhuma afirmação de teste físico ou aprovação da loja é feita.

O verificador independente em `scripts/validar_alinhamento_android.py`
usa a biblioteca padrão Python e o esquema BundleConfig do bundletool 1.18.3.
A CI executa seus testes, o verificador e zipalign oficial; disponibiliza
os relatórios no ZIP de cada build bem-sucedida. Para verificar localmente
os dois pacotes disponíveis:

```powershell
python scripts/validar_alinhamento_android.py meu-oficio-debug.apk meu-oficio-ci-NAO-PUBLICAR.aab
```

Referência do esquema:
https://github.com/google/bundletool/blob/1.18.3/src/main/proto/config.proto
