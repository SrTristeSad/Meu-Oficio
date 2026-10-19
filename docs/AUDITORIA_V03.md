# Meu Ofício — Auditoria e correções da revisão 0.3

**Escopo:** estrutura dos pedidos, catálogo de serviços, integridade SQLite/backup, custos de materiais, despesas extras, privacidade, CNPJ, Pix, PDFs, experiência móvel e avatares.

## Correções aplicadas na branch feat/flutter-foundation

- Adotado **DiceBear Core + estilo Open Peeps (CC0 1.0)**, com 120 variações SVG, geração offline e seleção paginada em grupos de 40. IDs legados `portrait:` permanecem renderizáveis; novos IDs têm prefixo `dice:peeps:`.
- O catálogo passou a ser selecionável diretamente no formulário de um novo pedido. Pedidos antigos não são convertidos em modelos reutilizáveis.
- O cadastro do cliente oferece atalho para criar pedido associado. O catálogo tem pesquisa por título e categoria.
- Lançamentos de **outras despesas** podem ser vinculados ao pedido; o lucro estimado desconta peças bancadas pelo profissional e essas despesas registradas. A saída das peças só ocorre quando a compra é confirmada. Materiais do cliente não alteram automaticamente o preço negociado.
- Registros de receitas gerais não quitam pedidos; pagamentos de contratos devem usar `registerJobPayment` para validar limite e situação.
- CNPJ aceita numérico e alfanumérico, com dígitos verificadores. O novo formato foi introduzido no Brasil em 2026. O app não pede CPF e não permite CPF como chave Pix.
- Perfil é salvo em uma transação SQLite, evitando gravação parcial. Na primeira abertura, dados opcionais podem ser preenchidos depois.
- Orçamentos e relatórios são guardados no diretório privado do app; compartilhamento é uma ação separada. PDFs **não** estão no backup SQLite criptografado e devem ser exportados antes de apagar o aplicativo.
- `flutter_svg` fica limitado à série compatível com Dart 3.7; DiceBear executa offline. Não atualizamos dependências alheias sem testes.

## Riscos e validações pendentes

1. Este ambiente não dispõe de Flutter/Dart/Android SDK, portanto **não há confirmação de `flutter analyze`, `flutter test` ou APK compilado** após esta revisão.
2. Executar `BUILDAR.bat` no Windows com a pasta completa e conferir o relatório de análise/testes antes de instalar sobre dados existentes.
3. Confirmar no dispositivo físico: geração do SVG, rolagem e seleção na galeria, salvamento de foto própria, modal de documentos, Voltar Android e formulário em telas pequenas.
4. Antes de qualquer atualização ou reinstalação, exportar o backup `.oficio` e verificar a senha e a restauração num dispositivo de testes; compartilhar também os PDFs que quiser conservar.
5. Ainda não existe emissão fiscal, integração bancária que confirme Pix, sincronização automática ou backup automático. São recursos distintos do app-base e não devem ser anunciados como concluídos.
6. Migração de dados legados preserva registros anteriores; campos de documentos pessoais existentes em backups antigos podem permanecer no histórico até o usuário os revisar. Novos cadastros pessoais não coletam documento.

## Licenças / proveniência do avatar

- **DiceBear Core:** MIT — https://github.com/dicebear/dicebear
- **Open Peeps por Pablo Stanley:** CC0 1.0 — https://www.dicebear.com/styles/open-peeps/
- **Biblioteca Flutter SVG:** MIT — https://pub.dev/packages/flutter_svg

Não há chamadas de rede para gerar avatares nem necessidade de enviar identificações de clientes a terceiros.

## Casos de teste adicionados

- Cobrança de Maria com materiais pagos por ela e pelo prestador; gasto de combustível, recebimento parcial, backup/restauração e estorno.
- Bloqueio de receita associada arbitrariamente ao pedido (evita desvio da verificação de saldo).
- Perfil gravado atomicamente e validação de CNPJ alfanumérico com referência oficial.
- Compatibilidade visual para IDs antigos e novos, SVG gerado localmente.
