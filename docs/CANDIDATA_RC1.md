# Meu Ofício — 0.5.0-rc.1+6

Candidata de código, não um AAB certificado ou publicação na loja.
VersionCode 6, applicationId com.srtriste.meu_oficio. Nenhuma alteração
no esquema SQLite, na criptografia, no formato de backup ou no Pix.

## Dependências e estabilidade

- Removida a dependência `printing` (não usada no código), incluindo
  sua dependência exclusiva `pdf_widget_wrapper`. O PDF continua
  sendo produzido pela biblioteca `pdf` e compartilhado pelo fluxo existente.
- Mantidas as demais versões resolvidas para evitar regressões, inclusive
  `file_picker` 10.3.10, cuja troca depende de teste Android.
- Todos os 108 pacotes Pub hospedados do lock final possuem arquivos
  LICENSE no cache verificado; inventário em DEPENDENCIAS_RC1.md.
- Consulta OSV realizada em 17/12/2026: 108 versões consultadas,
  nenhuma com alerta retornado. Não é uma garantia de segurança.
- Auditoria repetível pelo AUDITAR_DEPENDENCIAS.bat. O script retorna
  0 quando não há alertas, 1 quando há e 2 quando a consulta falha.
- Avisos suplementares de archive, image, quiver e estilos DiceBear
  incluídos na página de licenças.
- Imagens importadas: leitura limitada a 5 MiB, JPEG/PNG estático,
  limite de 16 milhões de pixels e dimensão de até 8192, redução em
  isolate e controle de operação em andamento. Imagens acima desses
  limites precisam ser reduzidas antes de importar.

## Validação da distribuição (pendente)

- [ ] Em Windows com Flutter 3.50.3 e SDK Android 36, executar BUILDAR.bat.
- [ ] Testar atualização mantendo dados de uma instalação assinada com
  a mesma chave e migração a partir de um backup de uma versão antiga.
- [ ] Configurar chave privada e executar PUBLICAR_PLAY_STORE.bat.
- [ ] Validar AAB, alinhamento 16 KiB, ABIs, manifesto mesclado,
  dependências Maven/nativas, licenças e assinatura.
- [ ] Exercitar em aparelho físico: cadastro, pedidos, pagamentos parciais,
  cancelamento, Pix estático, PDFs, fotos/arquivos inválidos,
  backup/restore, bloqueio e interrupções, inclusive memória baixa.
- [ ] Verificar TalkBack, fonte ampliada, modo escuro, rotação
  e teclado; os testes Flutter não substituem esses testes Android.
- [ ] Publicar a política de privacidade com contato verdadeiro; revisar
  formulário Segurança de dados de acordo com a configuração de Drive.
- [x] Preparar ícone, imagem promocional e ficha PT-BR em store/pt-BR.
- [ ] Validar/substituir as prévias de tela com capturas do Android real.
- [ ] Enviar ao teste interno/fechado e corrigir regressões, antes de pedir
  acesso à produção e definir versão estável.

Fontes para manutenção:
https://dart.dev/tools/pub/security-advisories
https://osv.dev/
https://docs.flutter.dev/deployment/android
