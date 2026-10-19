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
