# Keyron: módulo `customer-access` para AWS

Módulo de OpenTofu e Terraform que conecta uma conta AWS da sua empresa ao Keyron. É tudo o que o Keyron recebe na conta:

- **a role `keyron-reader`**, que só a identidade do Keyron pode assumir, e só com o `ExternalId` da sua empresa. Cada sessão dura no máximo 15 minutos, e nenhuma chave de acesso é criada;
- **a política `keyron-inventory-read`**, com somente ações `Describe`, `List` e `Get` de configuração, para o inventário. A lista completa está em [`inventory-read.json`](inventory-read.json).

Nada aqui dá ao Keyron permissão de escrita, nem de ler dados: o Keyron não lê objetos do S3, código de funções Lambda, segredos, parâmetros nem dados de usuário de instâncias. Para desfazer, basta remover o módulo e rodar `apply`.

> Componente do [Keyron customer kit](../../README.md). Cada versão é uma tag `aws-customer-access/vX.Y.Z` que nunca é movida. Mudanças entre versões ficam no [CHANGELOG](CHANGELOG.md).

## Antes de começar

O Keyron informa, na tela **Administração → Conectar sua nuvem**:

- a **identidade do Keyron**: `arn:aws:iam::<conta-keyron>:role/<role-do-keyron>`;
- o **ExternalId** da sua empresa: `keyron-<valor-da-sua-empresa>`.

A mesma tela mostra o `main.tf` abaixo já preenchido.

**Ferramentas:** OpenTofu ou Terraform 1.10 ou mais novo e a AWS CLI, com acesso à conta que será conectada.

**Permissões de quem aplica**, na conta conectada (o Keyron não recebe essas permissões): criar e alterar roles e políticas inline do IAM (`iam:CreateRole`, `iam:PutRolePolicy`, `iam:GetRole`, `iam:GetRolePolicy`, `iam:TagRole` e, para remover, `iam:DeleteRole` e `iam:DeleteRolePolicy`).

## Uso

1. Numa pasta nova, ou no repositório de infraestrutura da sua empresa, crie o `main.tf`:

   ```hcl
   terraform {
     # Recomendado: estado remoto no seu bucket.
     # backend "s3" {
     #   bucket = "<seu-bucket-de-estado>"
     #   key    = "keyron/terraform.tfstate"
     #   region = "sa-east-1"
     # }
   }

   provider "aws" {
     region = "sa-east-1"
   }

   module "keyron" {
     source = "git::https://github.com/Keyron-Tech/keyron-customer-kit.git//aws/customer-access?ref=aws-customer-access/v1.1.0"

     keyron_principal_arn = "arn:aws:iam::<conta-keyron>:role/<role-do-keyron>"
     external_id          = "keyron-<valor-da-sua-empresa>"
   }

   output "account_id" {
     value = module.keyron.account_id
   }
   ```

   A role é global (IAM): a região do provedor não muda o que é criado.

2. Rode (com Terraform, troque `tofu` por `terraform`):

   ```sh
   tofu init
   tofu plan    # confira: 1 role e 1 política inline, nada mais
   tofu apply
   tofu output account_id
   ```

3. Em **Conectar sua nuvem**, informe o **id da conta**, as **regiões** que a sua empresa usa e, se quiser, um **nome** para a conta. O Keyron só lê essas regiões, mais os serviços globais (IAM e a lista de buckets do S3).

Para mais de uma conta, aplique o módulo em cada uma, com o mesmo `external_id`.

## O que o Keyron lê

| Serviço | O quê |
|---|---|
| EC2 | instâncias, VPCs, subnets e security groups (sem dados de usuário) |
| RDS | instâncias de banco (configuração, sem dados) |
| S3 | buckets: região, versionamento, bloqueio de acesso público, criptografia e tags (sem objetos nem políticas de bucket) |
| Lambda | funções: runtime, memória, rede e role (sem código nem variáveis de ambiente) |
| ECS | clusters e serviços |
| IAM | roles: nome, caminho e tags (sem as políticas); o alias da conta, para mostrar ao lado do id |
| SQS e SNS | filas e tópicos: configuração e tags (sem mensagens) |

Toda chamada que o Keyron faz com a role fica registrada no Keyron e aparece para a sua empresa. Na sua conta, as chamadas aparecem no CloudTrail com o nome de sessão `keyron-<sua-empresa>`.

## Remover

Remova o bloco `module "keyron"` e rode `tofu apply`, ou apague a role `keyron-reader` no console do IAM. O Keyron deixa de ler a conta na próxima leitura.
