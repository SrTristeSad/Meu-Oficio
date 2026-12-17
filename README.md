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
- Plugins nativos e pacotes declarativos importáveis com permissões; sincronização em rede local ainda não está disponível.

**Há QR Pix estático offline, anexos de comprovantes locais e PDFs. Ainda não há confirmação bancária automática, sincronização Wi-Fi, compra interna ou backup automático.** O programa não processa nem guarda dinheiro de terceiros. Os PDFs gerados não são notas fiscais.

## Como preparar Android localmente

Use Flutter stable 3.50.3, Android SDK 36 e JDK compatível com o Gradle
9.5. Os arquivos Android e as dependências já estão versionados; não execute
`flutter create` sobre o projeto.

```bash
flutter pub get --enforce-lockfile
flutter analyze --no-fatal-infos
flutter test
flutter run
```

No Windows, use `BUILDAR.bat` para gerar APK debug ou
`PUBLICAR_PLAY_STORE.bat` para gerar AAB release assinado. Configure primeiro
a chave privada conforme [o guia de publicação](docs/PUBLICACAO_PLAY_STORE.md).
Não há CI remoto nem envio automático à loja.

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

O backup criptografado atual inclui clientes, pedidos, materiais, comprovantes, configurações, catálogo e histórico financeiro. O limite é de **64 MiB por arquivo** e 50.000 registros por tabela. Copie a pasta dos PDFs gerados separadamente.

O formato OFICIO2 usa blocos de até 512 KiB protegidos por AES-256-GCM com posição autenticada e marcador final obrigatório. A extensão continua sendo `.oficio`. O app lê os arquivos JSON antigos de até 16 MiB (esquemas 2 a 5). Versões antigas do app não conseguem ler OFICIO2. Mantenha a cópia anterior até confirmar a recuperação.

Antes de substituir os dados, o app salva uma cópia local criptografada com a senha usada para abrir o arquivo selecionado. Se faltar espaço ou o banco atual ultrapassar o limite de backup, a restauração é interrompida sem substituir os dados. A importação preserva os pacotes de plugins, mas exige nova autorização neste aparelho. O Google Drive aparece somente quando a compilação inclui `GOOGLE_WEB_CLIENT_ID`.

Consulte `docs/ARCHITECTURE.md` e `docs/ROADMAP.md` antes de evoluir os módulos.

## Testar e compilar no Windows sem GitHub Actions

Execute com duplo clique `scripts/validar_android.bat` na raiz do repositório. A janela **permanece aberta**, verifica Flutter e Android, confere os arquivos Android versionados, executa `flutter analyze`, `flutter test` e tenta gerar `build/app/outputs/flutter-apk/app-debug.apk`.

O log é gravado em `build_logs/validacao_android.log`. Consulte também [as instruções de validação](docs/VALIDACAO_ANDROID.md). O APK de depuração é somente para testes, não para publicação na Google Play.

## Correção de compilação Android — file_picker

A versão 11.x do `file_picker` apresentou uma incompatibilidade com Android Gradle Plugin 9, onde `FilePickerPlugin` não é compilado. Até validar uma atualização mais recente, o projeto fixa **`file_picker: 10.3.10`** e usa a API `FilePicker.platform.pickFiles()`. Use `LIMPAR_E_BUILDAR.bat` apenas se for necessário limpar o cache. Não altere manualmente `GeneratedPluginRegistrant.java`.

## Formulários completos e correção de navegação

O banco SQLite agora é v3 e preserva registros de versões anteriores por migração. Clientes aceitam avatar por emoji ou foto opcional reduzida, contato, endereço e anotações. Serviços aceitam nome, emoji, categoria, descrição, materiais, local e data prevista. A criação/edição e os lançamentos financeiros usam páginas próprias, sem descartar controladores antes da desmontagem. Consulte [detalhes e testes](docs/FORMULARIOS_E_MIGRACAO_V3.md). Essas alterações precisam de validação Android real.

## Versão 0.2 — Materiais, cobranças e visual

- O serviço agora mantém uma lista individual de peças: nome, quantidade, custo unitário, pagador (cliente/prestador), saída prevista e **lucro líquido estimado**, calculado como preço contratado menos peças bancadas pelo prestador. Outros custos indiretos e impostos não entram nessa estimativa.
- Só ao confirmar que o prestador pagou as peças ocorre um lançamento de saída no Financeiro. Edições de despesas lançadas exigem estorno, evitando dupla contagem.
- Em Mais: **Documentos e relatórios PDF**, **Pix e comprovantes** (BR Code QR/Copia e Cola usando a chave do profissional e anexos PNG/JPG/PDF), e **Backup**. Esses itens abrem telas funcionais.
- A rede local não aparece no aplicativo-base: ficou reservada a um plugin opcional em `lib/plugins/local_network/` e não opera até ser implementada e instalada.
- Avatares: 12 retratos vetoriais originais em galeria de seleção, ou imagem própria para clientes. Perfil profissional local com nome e avatar.
- Tema renovado, com papéis claros, verde-petróleo, coral e listas personalizadas.
- Banco migrado de v1/v2/v3 para **SQLite v4**; backup de dados versão 4 aceita importação de backups antigos v2/v3. Naquela versão, fotos e anexos entravam no limite de 16 MiB.
- Versão Android **0.2.0+2**: compilada localmente com `BUILDAR.bat`, projetada para atualizar a instalação existente sem apagar dados. **Não desinstale o app anterior** antes de confirmar que seu backup é recuperável.

O Pix não verifica o pagamento. Um print, anexo ou QR não é evidência de crédito bancário; confirme sempre no aplicativo do banco antes de registrar recebimento. PDFs não substituem documentos fiscais.

**Ainda é necessário executar `flutter analyze`, `flutter test` e `flutter build apk --debug` para esta revisão**, pois não há Flutter SDK no ambiente de edição. A compilação anterior não valida automaticamente esta versão.


## Revisão 0.3.0 — Catálogo, pedidos e perfil (em validação)

- **Catálogo reutilizável:** cadastre serviços e materiais padrão uma vez; cada pedido para Maria, João ou outro cliente copia os padrões e permite negociar preço e materiais individualmente. Serviço avulso continua disponível.
- **SQLite v5:** adiciona `service_templates`, `service_template_materials` e vínculo opcional `jobs.template_id`; pedidos anteriores continuam sendo pedidos históricos, sem conversão destrutiva. Backup inclui as novas tabelas, com importação de cópias v2–v5.
- **Financeiro do Início:** alterna semana/mês/ano, destaca lucro líquido registrado (recebido menos despesas lançadas), recebido, despesas com materiais, outras despesas e saldo a receber total. Materiais planejados só viram despesa quando o profissional confirma a compra.
- **Cadastro profissional:** nome, profissão, nome do negócio, telefone, cidade, CNPJ opcional, avatar ou foto própria; sem campo de CPF. A configuração inicial surge na primeira abertura e depois pode ser editada em Meu perfil.
- **Avatares:** 60 combinações vetoriais de paleta, cabelo e acessórios, além de foto própria. Os retratos ainda precisam de revisão visual em dispositivos reais.
- **Documentos:** orçamentos, recibos e relatórios passam a ser salvos em `MeuOficio/Documentos` dentro do armazenamento privado do aplicativo, com compartilhamento explícito depois. Nome profissional e CNPJ opcional aparecem no cabeçalho. Esses PDFs não são documentos fiscais.
- **Pix:** mostra a chave já configurada, mantém cobrança por pedido e preenche o valor pendente para permitir edição. Não verifica crédito bancário automaticamente.
- **Navegação:** voltar de outra aba retorna ao Início; na aba Início, exibe confirmação antes de sair.
- **Categorias:** lista inicial ampliada e categorias personalizadas salvas localmente.
- **Nota fiscal:** plugin gratuito permanece apenas como ideia futura. Nenhuma emissão fiscal foi implementada.

### Validar antes de usar dados reais

Esta revisão foi atualizada no código do GitHub, mas **Flutter/Dart e Android SDK não estão disponíveis neste ambiente para compilar o APK ou executar a suíte**. No Windows, extraia o ZIP completo, crie um backup recuperável dos dados atuais e execute `BUILDAR.bat`. Se `flutter analyze`, `flutter test` ou `flutter build apk` falhar, não instale sobre sua versão com dados importantes; envie o log para correção. Não executamos GitHub Actions.


## Auditoria e avatares abertos — 0.3.1+4

Revisão aprofundada do app-base:

- Biblioteca **DiceBear Core**, estilo **Open Peeps** (CC0): 120 avatares SVG gerados no próprio dispositivo, sem internet. Preservados avatares anteriores `portrait:`; galeria atual utiliza IDs `dice:peeps:`. Pode-se usar uma foto própria.
- Escolha de serviço reutilizável diretamente no formulário de pedido; atalho para abrir novo pedido na tela do cliente e busca no catálogo.
- Despesas adicionais do prestador agora podem ser vinculadas ao pedido (transporte, ferramentas, deslocamento) sem alterar o preço negociado. O lucro estimado deduz custos planejados dos materiais do prestador e outras despesas efetivamente lançadas.
- Cadastro profissional gravado atomicamente, cadastro inicial pode ser adiado. CNPJ numérico ou alfanumérico, válido por dígitos verificadores; nenhum CPF solicitado em novos cadastros nem aceito como chave Pix.
- O botão de relatório financeiro também salva o PDF em Meus documentos antes de compartilhar.
- Testes de preservação do banco SQLite v4→v5, materiais, gastos extras, recebimentos, estorno, cópia/restauração e geração de avatares incluídos.
- Arquivos `.oficio` salvam banco SQLite, mas **não incluem PDFs da pasta privada**; exporte-os pela tela Meus documentos antes de desinstalar.
- **Notas fiscais permanecem fora** da versão atual. Gerar código Pix não confirma recebimento bancário.

Consulte [o relatório de auditoria](docs/AUDITORIA_V03.md) e [licenças de terceiros](THIRD_PARTY_NOTICES.md).

**Estado de validação:** alterações e testes foram publicados no GitHub, porém este ambiente não possui Flutter nem Android SDK. Ainda é obrigatório executar `BUILDAR.bat` no Windows e confirmar `flutter analyze`, `flutter test` e geração do APK. Não use dados reais nem instale sobre o app anterior antes de conferir backup e compatibilidade.


## Estado atual — interface e plugins (0.4.0+5)

- A galeria de avatares ilustrados foi retirada. Sem foto, os perfis
  mostram uma silhueta neutra; fotos opcionais continuam disponíveis.
  As descrições sobre avatares em seções anteriores são **históricas**.
- As preferências do perfil/PDF são validadas e gravadas na mesma transação.
  Documentos PDF exibem a marca pessoal, em vez de publicidade do aplicativo.
- Carregamento das configurações em uma consulta, abas criadas sob demanda
  e ativação dos plugins fora do caminho de inicialização.
- Seletores horizontais e títulos longos adaptados para larguras menores.
- **Mais → Plugins** permite ativar/desativar plugins nativos e **importar
  arquivos declarativos `.oficioplugin`** (até 20 KB) com autorização.
  Plugins externos podem usar somente telas predefinidas: guia, agenda
  e resumo de clientes. Nada de Dart, Lua, JavaScript ou ZIP executável.
- [Exemplo de guia](examples/meu_guia.oficioplugin) e
  [exemplo de clientes](examples/clientes.oficioplugin).
- [Contrato dos pacotes](docs/PLUGINS_DECLARATIVOS.md) e
  [auditoria de estabilidade](docs/AUDITORIA_UI_PLUGINS.md).

Os plugins nativos Agenda de serviços e Resumo de clientes continuam incluídos.
As concessões de dados são revogadas após restauração de backup e precisam
ser concedidas novamente. Não há loja, instalação de código executável externo,
sincronização LAN ou emissão fiscal nesta etapa.

**Validação pendente:** este ambiente não tem Flutter/Android SDK. Execute
`BUILDAR.bat` no Windows para confirmar análise, testes e build. Antes de
atualizar o APK que contém dados reais, exporte um backup recuperável.

## Editor visual de PDFs (revisão em validação)

A personalização visual fica em Mais > Personalizar documentos e também em
Documentos e relatórios > Personalizar aparência dos PDFs.
Há três modelos (Clássico, Destaque, Essencial), prévia ilustrativa,
paleta de cores e logotipo JPG/PNG opcional, além de marca e rodapé.
O modelo é usado nos novos orçamentos, recibos e relatórios financeiros.
As preferências são guardadas no SQLite local e entram no backup cifrado.

Desde esta revisão, novos PDFs são salvos em uma pasta **pública**:
**Armazenamento interno > Documents > Meu Ofício** (a interface pode exibir
"Documentos" conforme o gerenciador de arquivos), normalmente
`/storage/emulated/0/Documents/Meu Ofício/`. No Android 10+ a gravação usa
MediaStore com RELATIVE_PATH e não requer acesso geral a arquivos; no Android 9
e anteriores, a permissão de gravação é solicitada. O arquivo permanece após
desinstalar o app. A lista em Mais > Documentos e relatórios mostra os
arquivos públicos e tem uma seção para **mover PDFs antigos** da pasta privada
das versões anteriores. Uma cópia pública é confirmada antes de excluir a
cópia antiga. Os PDFs não entram automaticamente no backup .oficio:
copie a pasta ao mudar de celular. Atenção: arquivos públicos, especialmente
relatórios financeiros, podem ser acessados pelo gerenciador de arquivos e
por aplicativos com acesso autorizado ao armazenamento do dispositivo.

Esta revisão ainda requer flutter analyze, flutter test e compilação APK
no Windows. Preserve um backup recuperável antes de atualizar dados reais.

## Desempenho e armazenamento

As listas de clientes e pedidos exibem até 40 registros por página e pesquisam
em todos os registros carregados. As fotos de clientes e o conteúdo dos
comprovantes são recuperados sob demanda; continuam armazenados no SQLite e
incluídos integralmente no backup criptografado. A edição de cliente carrega
o cadastro completo antes de abrir o formulário, preservando a fotografia.
As alterações atualizam apenas os conjuntos de dados afetados. Há índices
adicionais de despesas, materiais e comprovantes, criados ao abrir o banco v5.

O carregamento inicial ainda mantém os registros textuais e os lançamentos
financeiros em memória, para preservar os relatórios e a pesquisa offline.
A paginação SQL completa e a migração de anexos para arquivos próprios são
melhorias futuras. O limite de backup permanece em 64 MiB.

## Segurança e privacidade

Em Mais > Segurança e privacidade, o bloqueio opcional utiliza o PIN,
padrão ou senha do próprio Android. Quando ativo, exige confirmação na
abertura e após o retorno do segundo plano, oculta telas e diálogos,
e solicita ao Android a proteção contra capturas de tela. O bloqueio
pode ser desativado apenas após confirmação da credencial do aparelho.

A cópia automática dos dados privados pelo Android foi desabilitada.
Exporte um backup .oficio cifrado antes de trocar de celular ou limpar
os dados. O banco SQLite não possui criptografia independente e os PDFs
públicos e arquivos compartilhados não são protegidos pelo bloqueio.

A política em docs/PRIVACIDADE.md ainda precisa de endereço público e
contato do responsável antes da publicação na Google Play.

Para validar no Android: configure a senha de tela, ative o bloqueio,
saia e retorne ao app, cancele e confirme a autenticação, verifique a
captura de tela, reinicie o processo e teste a desativação. Confira também
a exportação/restauração do backup e o compartilhamento dos PDFs.

## Revisão final de experiência e acessibilidade

O menu Mais agrupa ferramentas de trabalho, dados e extensões. As telas
de início, clientes, pedidos, materiais e finanças reorganizam controles
quando a tela é estreita ou o tamanho de fonte do Android aumenta.
Os lançamentos e materiais mantêm os valores no texto do cartão para
evitar competir por espaço com os botões de ação. O gráfico financeiro
inclui a descrição dos recebimentos e despesas por período na árvore
de acessibilidade. As mensagens do canal Android não exibem caminhos
privados nem mensagens técnicas brutas. Os dados Pix são carregados
antes de liberar o formulário, com possibilidade de tentar novamente.

Testes de widget cobrem dimensões de 320 dp, texto ampliado a 200%,
tema escuro, navegação, dados não vazios e valores longos. Esses testes
não substituem a verificação em um aparelho real com TalkBack, teclado,
tamanho de fonte do sistema, modo escuro e Android SDK 36.

## Candidata 0.5.0-rc.1+6

A versão candidata prepara o código para o teste fechado da Google Play,
sem alterar esquema do banco ou formato dos backups. A dependência
`printing` foi retirada porque a geração e o compartilhamento de PDFs
já usam `pdf` e o armazenamento de documentos existente.
Fotos e logotipos aceitam JPEG/PNG estáticos, até 5 MB e 16 megapixels;
são reduzidos em um isolate antes de salvar.

Em Mais > Sobre e licenças é possível consultar a versão e as atribuições
de bibliotecas. O inventário está em [docs/DEPENDENCIAS_RC1.md](docs/DEPENDENCIAS_RC1.md).
Execute `AUDITAR_DEPENDENCIAS.bat` no Windows para consultar os alertas
conhecidos do OSV para as versões resolvidas. A auditoria não cobre os
artefatos nativos e não garante ausência de vulnerabilidades desconhecidas.

Consulte [docs/CANDIDATA_RC1.md](docs/CANDIDATA_RC1.md) para a lista de
validação do AAB e testes em aparelhos. O envio para a Play Store
continua manual e depende da assinatura e da validação real.
