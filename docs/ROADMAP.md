# Roadmap — Meu Ofício

### Implementado em código; ainda não validado no Android
- [x] Núcleo Flutter, interface e SQLite local.
- [x] Clientes/serviços: cadastrar, consultar e editar.
- [x] Financeiro com pagamentos parciais, estornos auditados e migração v1→v2.
- [x] Gráficos locais por semana, mês e ano.
- [x] Orçamento, recibo não fiscal e relatório em PDF offline.
- [x] Exportação/importação de backup cifrado, recuperação transacional.
- [x] Fluxo manual para enviar/listar/restaurar backups no Drive após consentimento OAuth.

### Prioridades obrigatórias antes de uso comercial
- [x] Manifest Android básico e script de validação para Windows adicionados.
- [x] Testes SQLite FFI para migração, estorno e rollback escritos (não executados).
- [ ] Gerar projeto Android nativo e testar com Flutter SDK.
- [ ] `flutter analyze`, `flutter test`, `flutter build apk` e testes em aparelhos físicos.
- [ ] Configurar Google Cloud OAuth Android/Web e verificar upload/restore real.
- [ ] Testar migração de um banco antigo, backup corrompido, senha perdida, arquivos grandes e interrupção de rede.
- [ ] Vincular dados de pagamento e PDFs a versão/documento de origem; garantir trilha de auditoria completa.
- [ ] QR Pix real, Pix Copia e Cola e anexos de comprovantes, sem confirmação bancária automática.
- [ ] Perfil do profissional, validade de orçamento, impressão e personalização documental.
- [ ] Comparar períodos equivalentes e criar filtros avançados.
- [ ] Melhorar busca, acessibilidade e desempenho em celular modesto.
- [ ] Backup automatizado opcional com estratégia de chave/consentimento segura, política de privacidade e termos.
- [ ] Testar desistalação, troca de celular, reembolsos e limites de armazenamento.

### Depois do aplicativo-base estável
- [ ] Loja e instalação opcional de plugins de serviço.
- [ ] Pagamentos de plugins pela Play Store.
- [ ] Transporte autenticado por Wi-Fi local e integração com apps auxiliares.

### Revisão dos cadastros (v3, sem testes Android nesta sessão)
- [x] Novos campos de clientes com avatar emoji e foto opcional.
- [x] Serviços com nome, emoji, categoria, descrição, data, local e materiais.
- [x] Rotas próprias para criar/editar/receber/estornar, sem modal descartado prematuramente.
- [x] Migrador v1/v2→v3, snapshots v2/v3 e testes adicionados.
- [ ] Testar em Android após executar o build e capturar possíveis erros de navegação.

## Revisão visual e financeira v4 (código enviado; validar no Android)
- [x] Identidade visual própria em papel quente/verde profundo e cartões de trabalho.
- [x] Doze retratos ilustrados originais em galeria de escolha, com foto opcional para clientes e perfil local.
- [x] Materiais listados, preço unitário, quantidade e pagador; projeção de saída e lucro estimado por serviço.
- [x] Registrar saída real somente sob confirmação; proteger peças já pagas de edição silenciosa.
- [x] Ferramenta de PDF, QR Pix estático e anexos de comprovantes no menu Mais.
- [x] Remover menus de funcionalidades não implementadas; rede local fica como plugin opcional, não aplicativo-base.
- [ ] Executar análise, testes e build APK da versão v4 no Windows.
- [ ] Validar QR Pix em banco real, sem marcar automaticamente valores recebidos.
- [ ] Testar migrações v1/v2/v3→v4 e restauração cifrada com anexos.


## Sistema de plugins 0.4.0 (código integrado, aguarda Flutter)

- [x] Catálogo gratuito na tela Mais com módulos integrados e botão de ativar.
- [x] Consentimento explícito antes da ativação e persistência de permissões.
- [x] Revogação dos contextos de leitura quando um módulo é desativado.
- [x] Agenda de serviços com hoje, atrasados e próximos agendamentos.
- [x] Resumo de clientes com pessoas, empresas e lista cadastrada.
- [x] Permissões novamente solicitadas depois de restaurar backup.
- [x] Testes automatizados de registro, persistência, revogação e tela adicionados.
- [ ] Validar `flutter analyze`, `flutter test`, APK Android e interação real.
- [ ] Formato seguro de módulos externos, se desejado futuramente; Dart de ZIP não é executável diretamente.
- [ ] Transporte seguro LAN e plugin de notas fiscais continuam fora desta versão.
