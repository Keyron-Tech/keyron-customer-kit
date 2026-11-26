# Changelog

Versões do módulo `aws/customer-access`. Cada versão é uma tag `aws-customer-access/vX.Y.Z` imutável no repositório `keyron-customer-kit`.

## 1.0.0 (2026-11-26)

Primeira versão publicada.

- A role `keyron-reader`, que só a identidade do Keyron assume, e só com o `ExternalId` da sua empresa.
- A política `keyron-inventory-read`: somente ações `Describe`, `List` e `Get` de configuração, para o inventário. Nada que leia dados, código ou segredos.
