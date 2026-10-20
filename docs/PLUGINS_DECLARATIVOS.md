# Pacotes de plugins — primeira etapa

A versão atual aceita arquivos **.oficioplugin**, em JSON UTF-8, com até 20 KB.
Eles podem ser importados em **Mais → Plugins → Instalar arquivo**. O aplicativo
confirma as permissões ao ativar; importar não autoriza nem ativa automaticamente.

Nesta etapa os pacotes são **declarativos**. Não há execução de código,
JavaScript, Dart, Lua, URLs arbitrárias ou scripts externos. Os tipos de tela são:

- `guide`: um guia offline com seções de texto, nenhuma permissão.
- `customers`: exibe o resumo de clientes do núcleo, exige `readClients`.
- `agenda`: exibe a agenda do núcleo, exige `readServices`.

O app só disponibiliza informações minimizadas pelas APIs existentes e revoga
contextos ao desativar. Identificadores iniciados em `oficio.` são reservados,
IDs duplicados são recusados e um backup restaurado exige nova autorização.

Exemplo (veja também `examples/meu_guia.oficioplugin`):

```json
{
  "schema": 1,
  "id": "exemplo.guia.manutencao",
  "name": "Checklist de manutenção",
  "version": "1.0.0",
  "description": "Checklist offline para visitas técnicas.",
  "view": "guide",
  "permissions": [],
  "sections": [
    {"title": "Antes da visita", "text": "Confira os materiais necessários."}
  ]
}
```

**Limites:** este é um instalador de pacotes de dados e telas autorizadas,
não um motor completo de plugins programáveis. Módulos que executem código
de terceiros exigirão uma sandbox separada, contrato versionado, permissões
por operação, isolamento de processos e testes adicionais. Importar arquivos
não é uma forma segura de instalar código Dart em um APK AOT.

**Dados:** definições de pacotes e concessões são armazenadas em `app_settings`
e incluídas no backup SQLite criptografado. Um pacote removido deixa seu valor
de configuração vazio, sem execução de scripts residuais.
