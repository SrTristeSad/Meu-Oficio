# Auditoria de interface, abertura e plugins — 0.4.0+5

## Alterações realizadas

| Área | Situação identificada | Alteração |
| --- | --- | --- |
| Abertura | 13 consultas individuais de preferências, além do carregamento de plugins no início | `settingsSnapshot()` em consulta única; plugins somente ao abrir seu gerenciador |
| Abas | Todas as cinco páginas eram construídas na abertura | `IndexedStack` conserva estado, mas só monta cada aba após a primeira visita |
| Navegação | Cinco rótulos visíveis em tela estreita | Em menos de 410 px, mostra texto apenas para o destino selecionado |
| Formulários | Botões segmentados maiores que a largura | Rolagem horizontal para os seletores de cliente, serviço e período |
| Finanças | Título e botão competiam por espaço | Título flexível; legenda em `Wrap` |
| Perfil e PDF | Configurações de documentos eram salvas antes do cadastro profissional | Validação única e transação atômica |
| Plugins | Somente módulos incluídos no APK | Importação de pacotes de dados `.oficioplugin`, com tipos autorizados e permissões |
| Segurança | Importações externas não tinham contrato | Validação de esquema, limites, id, versão, capabilities e revogação ao desinstalar ou restaurar |

## Limites do instalador

Os arquivos importados não executam código. Esquema 1 aceita somente
`guide` (conteúdo offline), `customers` (resumo minimizado) e
`agenda` (títulos, nomes de clientes e datas, sem dados financeiros).
A autorização ocorre na ativação, nunca na importação. Os pacotes são
armazenados como preferências no banco SQLite e fazem parte de seu
backup cifrado; concessões são revogadas ao restaurar.

Arquivos `ZIP`, `APK`, `Lua`, `Dart` e `JavaScript` **não** são plugins
executáveis nesta fase. Próximas fases exigem runtime isolado e contrato
de chamadas da API. Consulte `PLUGINS_DECLARATIVOS.md`.

## Testes publicados, mas ainda não executados neste ambiente

- `test/declarative_plugin_test.dart`: esquema, limites, permissões e remoção
- `test/plugin_package_storage_test.dart`: persistência SQLite, reinicialização, backup e revogação
- `test/responsive_shell_test.dart`: navegação e renderização com larguras 320, 390 e 480
- Testes anteriores de navegação, Pix, PDF, migração e finanças continuam presentes

## Roteiro para validar no Windows / Android

1. Extrair a branch em uma **pasta limpa** e executar `BUILDAR.bat`.
2. Confirmar `flutter analyze`, `flutter test` e geração do APK;
   se falhar, enviar `build_logs/validacao_android.log`.
3. Em emulador ou aparelho, verificar largura equivalente a 320, 360 e
   480 dp, orientação retrato, fonte ampliada (1,3–1,5x), teclado aberto,
   campos longos, alternância entre abas e formulários.
4. Em Mais → Plugins, importar `examples/meu_guia.oficioplugin`,
   ativar, abrir, fechar, desativar e remover.
5. Importar `examples/clientes.oficioplugin`, conferir permissão e
   dados minimizados; reiniciar o aplicativo e confirmar a persistência.
6. Exportar e restaurar cópia cifrada e conferir necessidade de
   autorização dos plugins novamente.
7. Conferir que uma alteração inválida no perfil não salva parcialmente
   configurações de marca ou rodapé.

Não houve teste em Android nem análise visual baseada em capturas reais nesta
revisão: foram inspecionados o código e os layouts declarados. O desempenho
da abertura e a ausência de sobreposições **ainda precisam ser medidos** em
aparelhos reais. Nenhum teste deve ser marcado como aprovado só por existir.
