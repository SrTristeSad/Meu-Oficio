# Meu Ofício

Aplicativo de gestão para trabalhadores autônomos, **offline-first**, feito em Flutter.

> Projeto em desenvolvimento. Esta branch contém a primeira fundação técnica e as primeiras telas; não há build Android validado ainda.

## O que queremos entregar

- App-base gratuito: clientes, serviços, receitas, despesas e gráficos essenciais.
- Pix para a conta do autônomo, sem custodiar pagamentos (etapa futura).
- PDFs básicos, comprovantes e backup opcional no Google Drive (etapas futuras).
- Interface clara, escura e leve, com navegação intuitiva.
- Núcleo preparado para plugins pagos opcionais de baixo custo. **Não desenvolver a loja antes do app-base.**
- Futuramente, comunicação local entre dispositivos na mesma rede Wi-Fi, com autenticação e permissões.
- Sem backend próprio e sem Docker. Não ativar GitHub Actions.

## Execução local

Instale o Flutter (Dart >= 3.7). Como o repositório nasceu sem um projeto Flutter gerado, execute uma única vez:

```sh
flutter create --platforms=android --project-name meu_oficio --org com.srtriste .
flutter pub get
flutter run
```

Esse comando gera os arquivos de plataforma Android, que devem ser revisados e versionados posteriormente. É necessário ter Flutter/Android SDK na máquina; **não foi possível executar Flutter neste ambiente**.

## Organização

- `lib/data`: SQLite e regras de consistência.
- `lib/app`: estado, tema e navegação.
- `lib/screens`: telas do núcleo gratuito.
- `lib/core/extensions`: contrato de plugins (a loja não existe ainda).
- `lib/core/network`: contratos para a futura rede local.
- `test`: testes unitários de regras importantes.

Confira [arquitetura](docs/ARCHITECTURE.md) e [roteiro](docs/ROADMAP.md).
