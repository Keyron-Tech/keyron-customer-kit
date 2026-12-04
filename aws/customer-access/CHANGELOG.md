# Changelog

Versões do módulo `aws/customer-access`. Cada versão é uma tag `aws-customer-access/vX.Y.Z` imutável no repositório `keyron-customer-kit`.

## 1.3.0 (2026-12-04)

- Opcional: o pgAudit do RDS. Com `pgaudit_destination_arn` e `pgaudit_log_groups`, o módulo cria uma assinatura `keyron-pgaudit` em cada log group `postgresql`, só com as linhas `AUDIT:`, para o destino da sua empresa no Keyron. O Keyron guarda quem, quando, o objeto e o tipo de comando, nunca o texto do comando. Sem essas variáveis, nada muda.

## 1.2.0 (2026-12-03)

- Opcional: os eventos do CloudTrail. Com `event_bus_arn`, o módulo cria a role `keyron-events`, que só o EventBridge desta conta assume e que só envia eventos ao barramento da sua empresa no Keyron. O novo módulo `events-region` cria, em cada região, a regra que encaminha as chamadas de escrita. Sem `event_bus_arn`, nada muda.

## 1.1.0 (2026-12-03)

- A política `keyron-inventory-read` ganha `iam:ListAccountAliases`, para o Keyron mostrar o alias da conta ao lado do id. Só leitura. Sem essa versão, o Keyron mostra só o id ou o nome informado na tela.

## 1.0.0 (2026-11-26)

Primeira versão publicada.

- A role `keyron-reader`, que só a identidade do Keyron assume, e só com o `ExternalId` da sua empresa.
- A política `keyron-inventory-read`: somente ações `Describe`, `List` e `Get` de configuração, para o inventário. Nada que leia dados, código ou segredos.
