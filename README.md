# Avaliação Substitutiva · Azure Web App com Terraform e GitHub Actions

Aplicação estática publicada em um **Azure Web App (Linux, Node 20)**. A infraestrutura é provisionada com **Terraform** e tanto o provisionamento quanto a publicação são automatizados por workflows de **CI/CD no GitHub Actions**.

## 🔗 Aplicação publicada

**URL:** https://SEU-APP-NAME.azurewebsites.net  <!-- substitua pelo valor da variável APP_NAME -->

A página mostra o **commit**, o **número da execução do workflow** e a **data da publicação**, o que permite confirmar qual versão está no ar.

## Estrutura do repositório

```
.
├── .github/workflows/
│   ├── infra.yml        # CI/CD da infraestrutura (Terraform)
│   └── deploy.yml       # CI/CD da aplicação (deploy no Web App)
├── infra/               # Arquivos Terraform
│   ├── versions.tf      # Providers e backend remoto do estado
│   ├── variables.tf     # Variáveis (nome do app, região, plano)
│   ├── main.tf          # Resource Group, App Service Plan e Linux Web App
│   └── outputs.tf       # URL e nomes dos recursos criados
├── app/                 # Aplicação
│   ├── server.js        # Servidor estático em Node, sem dependências
│   ├── package.json
│   └── public/          # HTML, CSS e version.json
└── scripts/
    └── setup-azure-oidc.sh   # Configuração inicial da identidade Azure ↔ GitHub
```

## Workflows

| Workflow | Arquivo | Quando executa | O que faz |
|---|---|---|---|
| **Infra - Terraform** | `.github/workflows/infra.yml` | Push na `main` alterando `infra/**` ou execução manual | Login na Azure via OIDC → cria o backend do estado (Storage Account) se não existir → `terraform fmt`, `init`, `validate`, `plan` e `apply` |
| **App - Deploy** | `.github/workflows/deploy.yml` | Push na `main` alterando `app/**`, execução manual, ou ao final de uma execução bem-sucedida do workflow de infra | Gera o `version.json` com o commit → teste de fumaça local → deploy no Azure Web App → confere se a nova versão está no ar |

Os workflows ficam na aba **Actions** do repositório.

### Recursos provisionados pelo Terraform

- `azurerm_resource_group`: Resource Group da aplicação
- `azurerm_service_plan`: App Service Plan Linux (F1 gratuito por padrão)
- `azurerm_linux_web_app`: Web App com Node 20 LTS, HTTPS obrigatório e FTP desativado

O estado do Terraform fica em um Storage Account separado (`rg-substitutiva-tfstate`), criado automaticamente pelo workflow, para que execuções seguidas reaproveitem o mesmo estado.

## Segurança das credenciais

Nenhuma senha, token ou chave está no repositório:

- A autenticação na Azure usa **OIDC (federated credentials)**. O GitHub gera um token temporário a cada execução, sem client secret.
- Os identificadores ficam em **GitHub Secrets**: `AZURE_CLIENT_ID`, `AZURE_TENANT_ID` e `AZURE_SUBSCRIPTION_ID`.
- O `.gitignore` bloqueia `*.tfstate`, `*.tfvars`, `.env` e arquivos de chave.

## Como reproduzir

1. **Criar a identidade na Azure** (uma vez só, com o Azure CLI logado):
   ```bash
   bash scripts/setup-azure-oidc.sh <usuario>/<repositorio> <nome-do-webapp>
   ```
   O script cria o App Registration, dá permissão de *Contributor* na assinatura e cadastra a credencial federada da branch `main`. Se o GitHub CLI estiver logado, ele também grava os secrets e a variável no repositório.

2. **Conferir no GitHub** (*Settings → Secrets and variables → Actions*):
   - Secrets: `AZURE_CLIENT_ID`, `AZURE_TENANT_ID`, `AZURE_SUBSCRIPTION_ID`
   - Variables: `APP_NAME` (obrigatória; precisa ser única na Azure). Opcionais: `AZURE_LOCATION` (padrão `brazilsouth`) e `APP_SKU` (padrão `F1`)

3. **Provisionar e publicar:** em *Actions → Infra - Terraform → Run workflow*. Ao terminar, o workflow **App - Deploy** é disparado automaticamente.

4. **Demonstrar a atualização automática:** altere a mensagem em `app/public/index.html` (por exemplo, `Versão 1` → `Versão 2`), faça commit e push na `main`. O workflow **App - Deploy** roda sozinho e, ao abrir a URL, a página mostra a nova mensagem e o novo commit.

## Executar localmente

```bash
cd app
node server.js
# http://localhost:8080
```
