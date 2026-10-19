# Migração v3 e novos cadastros

## Motivo da alteração
O app anterior usava pequenas janelas temporárias para inserir dados.
Após salvar, a desmontagem de widgets podia gerar a tela vermelha
`_dependents.isEmpty` no Flutter. As telas de Clientes, Serviços e
Financeiro foram convertidas para rotas próprias (com `State.dispose`
gerenciando os controladores de texto). O modo escuro agora fica em
`MaterialApp`, e não num `Theme` envolto no corpo das páginas.

Essa é uma correção baseada na arquitetura e deve ser confirmada
num Android real. Uma captura isolada não revela todo o stack trace.

## Campos novos
**Clientes:** nome, avatar emoji ou foto JPEG reduzida, tipo
pessoa/empresa, nome da empresa, telefone/WhatsApp, e-mail, endereço,
CPF/CNPJ opcional e anotações.

**Serviços:** nome do serviço, emoji, categoria, descrição,
valor em centavos, cliente opcional, data planejada, local e
materiais/peças. O serviço continua integrado a pagamentos parciais
e PDFs.

## Preservação de dados
- O banco SQLite passa de versão 2 para 3, com ALTER TABLE
  e valores padrão para clientes/serviços antigos.
- A migração desde v1 aplica sequencialmente v2 e v3.
- As fotos de clientes são codificadas como JPEG de até 240 pixels
  e guardadas dentro do SQLite em base64. Fazem parte do backup.
- O formato de backup aceita snapshots de schema v2 e v3;
  dados antigos ganham valores padrão ao serem inseridos no banco v3.
- Nenhum dado deve ser apagado para migrar o banco.
- A foto pode aumentar o tamanho do backup, que atualmente
  tem limite de 16 MiB. Teste com centenas de clientes e fotos.

## O que testar antes de aceitar
- Criar e editar cliente com emoji, foto e sem foto.
- Abrir detalhes do cliente, navegar para edição e voltar.
- Criar e editar serviço, mudar categoria/emoji/data,
  registrar pagamentos e gerar PDF.
- Registrar receita/despesa e estornar.
- Alternar tema durante navegação.
- Atualizar app com dados existentes de v2 e confirmar preservação.
- Exportar, restaurar e conferir as fotos após recuperar backup.
- Verificar que nenhum fluxo produz `_dependents.isEmpty`.

## Execução
Extraia o novo ZIP em pasta separada e rode `BUILDAR.bat`.
O script executa análise, testes e build APK debug no Windows.
NÃO usa GitHub Actions.
