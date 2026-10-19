# Roteiro de validação — Meu Ofício

Versão de referência: PR #1, branch `feat/flutter-foundation`. **Nenhum dos casos abaixo é considerado aprovado até execução em ambiente Flutter/Android.**

## Compilação
1. Execute `scripts/validar_android.bat` e confirme que a janela permanece aberta.
2. Verifique `build_logs/validacao_android.log`: não pode ter erros em `flutter pub get`, `flutter analyze` ou `flutter test`.
3. Confirme que `build/app/outputs/flutter-apk/app-debug.apk` foi criado.
4. Instale o APK em um celular Android real e teste modo avião.

## Dados e dinheiro
1. Cadastre dois clientes e dois serviços: um com R$ 150,00 e outro com R$ 1.250,90.
2. Registre recebimentos parciais e confirme saldo em aberto e gráficos.
3. Tente pagar mais que o valor restante: operação deve ser rejeitada.
4. Tente reduzir o preço de um serviço abaixo do valor recebido: deve ser rejeitado.
5. Estorne um lançamento, informe motivo, confira que ele continua no histórico, mas não nos totais.
6. Reabra/cancele serviço; confirme bloqueio de cancelamento com pagamento ativo.
7. Saia e entre no app: valores, clientes e serviços devem permanecer iguais.
8. Gere um PDF em modo avião e compartilhe por um app instalado no aparelho.
9. Confira caracteres portugueses, tabelas longas e páginas múltiplas do PDF.

## Backup e recuperação (dados de teste)
1. Faça backup criptografado e exporte arquivo `.oficio` para armazenamento fora do app.
2. Teste senha errada, arquivo alterado, arquivo muito grande e interrupção durante restore.
3. Confirme que nenhuma tentativa inválida altera o banco original.
4. Faça restauração real e verifique clientes, valores, estornos e histórico.
5. Confira a cópia de recuperação pré-restauração e a necessidade de exportá-la (é excluída ao desinstalar).
6. Repita em um segundo Android após configurar OAuth do Google Drive; valide acesso mínimo `drive.appdata`.
7. Desautorize a conta Google; a versão local deve continuar utilizável.

## Android/UX
1. Primeiro uso sem internet, sem conta, sem dados.
2. Modo claro e escuro; texto ampliado e tela pequena.
3. Aparelho modesto com centenas de clientes e lançamentos.
4. Rotação, interromper o app no meio de cadastro/backup e retomar.
5. Reiniciar dispositivo, restaurar backup, conferir histórico.
6. Validar permissões declaradas: INTERNET para backup opcional, sem acesso amplo a arquivos.

## Não incluído nesta fase
Confirmação automática Pix, envio de comprovantes por internet, backup automático, loja de plugins e rede Wi-Fi entre dispositivos. Não usar os casos futuros como pré-requisito para os testes do núcleo já entregue.

**Critério de publicação:** nenhum erro de compilação/teste, nenhuma perda de dados em migração/restauração e fluxo financeiro validado em aparelhos reais. Não publicar caso algum teste crítico falhe.

## Testar lançamento v4

1. Atualize o app sem desinstalar e confirme que clientes, serviços, estornos e fotos anteriores permanecem intactos.
2. Cadastre serviço de R$ 200,00 com resistência de R$ 48,00 e fio (2,5 x R$ 12,00) pagos pelo prestador, e parafuso de R$ 5,00 x 3 pago pelo cliente.
3. Confira: **saída prevista R$ 78,00**, **material do cliente R$ 15,00**, **lucro estimado R$ 122,00**; antes de confirmar compra, o Financeiro não deve apresentar despesa desses itens.
4. Confirme o desembolso: Financeiro registra uma única saída de R$ 78,00. A repetição do comando deve ser negada e os itens pagos não podem ser excluídos silenciosamente.
5. Estorne a despesa e confirme que as peças ficam disponíveis para novo lançamento, mantendo o estorno no histórico.
6. Salve Pix com chave própria, gere QR, teste Copia e Cola num app bancário de teste (não efetue transação sem querer) e nunca marque como recebido automaticamente.
7. Anexe imagem e PDF a um serviço; recupere-os após backup/restauração e teste limite de 1,25 MB por arquivo.
8. Confira abertura de PDF pelo menu Mais, escolha de retratos em Clientes e Meu perfil, e inexistência do item de dispositivos de rede local no Mais.
9. Rode `BUILDAR.bat` e só distribua o APK se análise, testes e build passarem. NÃO use GitHub Actions.
