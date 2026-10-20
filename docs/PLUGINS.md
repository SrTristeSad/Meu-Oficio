# Plugins do Meu Ofício — Sistema v1

## Objetivo
O aplicativo principal funciona normalmente sem plugins, com dados SQLite e
recursos essenciais disponíveis gratuitamente. No menu **Mais → Plugins
gratuitos**, módulos extras podem ser ativados **somente depois de consentimento
explícito sobre as permissões**. Ativação e desativação são gratuitas.

## Módulos funcionais incluídos
- **Agenda de serviços** (`oficio.agenda`): lê pedidos para mostrar atrasados,
  compromissos de hoje e futuros; não grava nada nem faz notificações.
  Permissão: `readServices`.
- **Resumo de clientes** (`oficio.clientes`): lê clientes para mostrar totais,
  distribuição entre pessoas/empresas e nomes; não faz exportação nem rede.
  Permissão: `readClients`.

Nenhum dos dois é ativado na primeira instalação. A extensão de rede local
contém apenas contrato futuro: **não há sincronização LAN nesta versão**.
Emissão de nota fiscal **não foi implementada**.

## Arquitetura
- `OfPlugin` oferece manifesto (`id`, nome, versão, descrição, API mínima e
  capacidades) e ativação. `PluginLifecycle` é opcional para encerrar recursos.
- `OfUiPlugin` cria uma tela Flutter, usando somente o `PluginContext`
  concedido. Plugins **não recebem `Database` nem `ManagementRepository`**.
- O adaptador de dados **minimiza informações**: `readClients` entrega apenas
  nome, tipo e identificação local; não entrega CPF, CNPJ, telefone, e-mail,
  endereços, anotações nem fotos. `readServices` entrega apenas título,
  cliente, status e datas, sem preços ou informações financeiras.
- `PluginRegistry` rejeita duplicados, IDs inválidos, incompatibilidade de API
  e permissões incompletas/excessivas. Desativação revoga o contexto inclusive
  se o plugin reteve uma referência. Acesso é checado antes **e depois** de
  leituras assíncronas.
- `PluginManager` registra módulos incluídos no APK, gerencia permissões e
  salva `plugin.v1.<id>` em `app_settings` via transação SQL. Assim não é
  necessária migração de schema v5 e os registros existentes não são apagados.
  Falhas de ativação não persistem um plugin como ativo.
- As configurações entram no backup de SQLite; **ao restaurar um backup**,
  permissões de plugins são revogadas e devem ser autorizadas novamente.

## Segurança e limites reais
O isolamento funciona no nível da **API contratual** para módulos auditados e
compilados no APK. Não é uma sandbox contra código malicioso embutido no
processo. Flutter em release executa Dart AOT; **não há importação/executação
segura de código Dart externo por ZIP**. Adicionar novos módulos requer
integrá-los no código, fazer testes e publicar uma nova versão do aplicativo
para executar código próprio. Em paralelo, já existe a **importação de
pacotes declarativos** `.oficioplugin`, que descrevem telas implementadas
pelo núcleo e nunca executam código externo. Consulte
[PLUGINS_DECLARATIVOS.md](PLUGINS_DECLARATIVOS.md).

Plugins nunca podem contornar as permissões concedidas usando a API pública
do núcleo; só os contextos autorizados são expostos aos módulos. As capacidades
`readFinance`, `writeServices`, `createReceipts` e `localNetwork` estão
reservadas, mas suas APIs ainda não foram disponibilizadas aos plugins.

Desabilitar um plugin não remove clientes, pedidos, notas ou histórico. A
revogação impede novas leituras, mas não apaga dados que o módulo já teve
acesso enquanto estava ativo. Não há carregamento de código remoto, loja
externa, pagamento, rede ou serviço de terceiros.

## Validação
- `flutter analyze`
- `flutter test`
- `flutter build apk --debug`
- Android real: abrir Mais → Plugins; conferir diálogo de permissões, ativar,
  abrir, desativar, reiniciar o app, exportar/restaurar backup, conferir que os
  plugins voltam **desativados** depois da restauração.
- Não instalar atualização sobre dados importantes antes de confirmar a
  recuperação de um backup e a integridade dos registros.

O ambiente de autoria atual não possui Flutter SDK; o resultado dos comandos
acima precisa ser confirmado pelo `BUILDAR.bat` no Windows.

## Pacotes externos de dados — etapa 0.4.0

Em **Mais → Meus plugins**, toque em **Instalar arquivo .oficioplugin**.
O arquivo de até 20 KB é validado antes de ser guardado em `app_settings`.
Ele entra na lista desativado e exige autorização específica antes de
consultar clientes ou serviços. É possível desativar e remover. Pacotes
importados sobrevivem à reinicialização e entram no backup, mas após
restauração devem ser autorizados novamente. Não executam código Dart,
JavaScript, Lua ou binário do arquivo.

Os exemplos estão em `examples/meu_guia.oficioplugin` e
`examples/clientes.oficioplugin`.
