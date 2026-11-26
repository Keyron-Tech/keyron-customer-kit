# Keyron customer kit

Tudo o que a sua empresa aplica ou instala do seu lado para conectar o Keyron: módulos de OpenTofu e Terraform, e no futuro templates e scripts. É também a lista completa do acesso que o Keyron pede ao seu ambiente, para o seu time de segurança revisar antes de aplicar.

O Keyron só lê. Nenhum componente daqui dá permissão de escrita, cria chave de longa duração ou instala agente do Keyron.

## Componentes

| Componente | Para | Acesso que dá ao Keyron |
|---|---|---|
| [`aws/customer-access`](aws/customer-access/README.md) | AWS: inventário | a role `keyron-reader`, só leitura de configuração, assumida pelo Keyron com o `ExternalId` da sua empresa |
| [`gcp/customer-sink`](gcp/customer-sink/README.md) | Google Cloud: inventário e logs de auditoria Admin Activity | log sink para o tópico da sua empresa no Keyron; `roles/cloudasset.viewer` e `roles/browser` |

## Versões

Cada componente tem a própria versão (arquivo `VERSION`) e o próprio `CHANGELOG.md`. Cada versão publicada é uma tag `<área>-<nome>/vX.Y.Z` (por exemplo, `gcp-customer-sink/v1.0.0`), que nunca é movida. Referencie sempre uma tag, nunca a `main`:

```hcl
source = "git::https://github.com/Keyron-Tech/keyron-customer-kit.git//gcp/customer-sink?ref=gcp-customer-sink/v1.0.0"
```

A tela **Administração → Conectar sua nuvem** do Keyron mostra o `main.tf` já preenchido com os valores da sua empresa e a versão atual.

## Origem

Este repositório é uma cópia publicada a partir do repositório do Keyron, a cada versão nova. Pull requests aqui não são incorporados; para relatar um problema, abra uma issue.

## Licença

[Apache 2.0](LICENSE).
