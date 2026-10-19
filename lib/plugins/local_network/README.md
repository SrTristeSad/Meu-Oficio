# Plugin opcional: Dispositivos na rede local

A comunicação entre aparelhos **não faz parte do aplicativo-base** e
não aparece no menu Mais. Este diretório é uma especificação futura
para um plugin que poderá ser gratuito ou pago, a decidir.

Quando for implementado, este plugin poderá fornecer:
- Descoberta/pairing em Wi-Fi sem depender de internet.
- Consentimento explícito e permissões por dispositivo.
- Criptografia de transporte, autenticação mútua e revogação.
- Comandos idempotentes e conciliação de conflitos para não duplicar pagamentos.

**Estado atual:** contrato apenas; nenhum dispositivo é descoberto,
nenhuma porta de rede é aberta e nenhum dado é transmitido. Não há
sincronização pronta nesta versão.

O núcleo mantém as permissões e a API genérica de plugins; a lógica de
rede especializada pertence exclusivamente à extensão opcional.
