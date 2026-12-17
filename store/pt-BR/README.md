# Material de publicação — Meu Ofício

Material em português do Brasil para a candidata 0.5.0-rc.1+6.
Não foi enviado à Google Play.

| Arquivo | Uso | Estado |
| --- | --- | --- |
| [FICHA.md](FICHA.md) | Nome, descrições, categoria sugerida | Preparado |
| [icon-512.png](icon-512.png) | Ícone, 512 × 512 PNG RGBA | Preparado |
| [feature-1024x500.png](feature-1024x500.png) | Imagem promocional, PNG RGB | Preparado |
| [screenshots/](screenshots/) | Quatro prévias de telas, 1236 × 2196 PNG | Validar/substituir no Android |

As prévias foram renderizadas pelo próprio AppShell Flutter, sem montagem
de interface, em teste de widgets com banco temporário, nomes fictícios
e sem telefones, chaves Pix, fotos ou dados de clientes reais. Não são
capturas de Android físico, nem certificam o funcionamento das integrações
nativas. Antes do envio, confira a versão assinada instalada e produza
capturas reais das mesmas telas, usando exclusivamente dados fictícios.
Use a ordem início, clientes, pedidos, finanças. Não insira informações
privadas ou uma chave Pix utilizável nas imagens.

## Reproduzir as prévias e gráficos

Com Flutter instalado, PowerShell, dependências resolvidas no projeto:

```powershell
$env:FLUTTER_ROOT = "C:\flutter"
$env:OFICIO_CAPTURE_DIR = "$PWD\store\pt-BR\screenshots"
flutter test test/loja_preview_test.dart
Remove-Item Env:OFICIO_CAPTURE_DIR
```

O teste normal percorre as telas sem gerar arquivos. A opção de captura
carrega fontes Roboto e MaterialIcons já fornecidas pelo SDK Flutter.
Nenhum dado de produção é aberto pelo teste.

Para regenerar os dois gráficos, use Python com Pillow:
```powershell
python scripts/gerar_material_loja.py C:\flutter
```

O ícone reproduz o vetor Android e a paleta de OfDesign; o gráfico
promocional usa uma ilustração, não uma promessa de funcionalidade.
As fontes são rasterizadas nos PNGs, não distribuídas como dependência do app.

## Referências e pendências

- https://support.google.com/googleplay/android-developer/answer/9866151
- https://support.google.com/googleplay/android-developer/answer/9859152
- [Guia de publicação](../../docs/PUBLICACAO_PLAY_STORE.md)
- [Validação Android](../../docs/VALIDACAO_ANDROID.md)

Não preencher declarações da Play sem conferir a configuração do build
real; contato, link público de privacidade, pacote assinado e teste Android
continuam pendentes.
