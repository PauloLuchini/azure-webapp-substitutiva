#!/usr/bin/env bash
# Configuração única: cria a identidade que o GitHub Actions usa para acessar a Azure
# via OIDC (federated credentials). Nenhuma senha ou chave é gerada.
#
# Pré-requisitos: Azure CLI logado (az login). GitHub CLI (gh) é opcional:
# se estiver instalado e logado, os secrets e variables já são gravados no repositório.
#
# Uso: bash scripts/setup-azure-oidc.sh <usuario/repositorio> <nome-do-webapp>
# Ex.: bash scripts/setup-azure-oidc.sh seu-usuario/azure-webapp-substitutiva substitutiva-seu-nome
#
# Pode ser executado mais de uma vez: reaproveita o que já existir.

set -euo pipefail

REPO="${1:?Informe o repositório no formato usuario/repositorio}"
APP_NAME="${2:?Informe o nome do Web App (minúsculas, números e hífen)}"
SP_NAME="gh-${REPO//\//-}"

retry() {
  # Tenta o comando até 10 vezes (a Azure leva alguns segundos para propagar uma nova identidade)
  local n=1
  until "$@"; do
    if [ "$n" -ge 10 ]; then echo "Falhou após $n tentativas: $*"; return 1; fi
    echo "   aguardando propagação na Azure... (tentativa $n/10)"
    sleep 15
    n=$((n + 1))
  done
}

SUBSCRIPTION_ID=$(az account show --query id -o tsv)
TENANT_ID=$(az account show --query tenantId -o tsv)

echo ">> App Registration '$SP_NAME'"
CLIENT_ID=$(az ad app list --display-name "$SP_NAME" --query "[0].appId" -o tsv)
if [ -z "$CLIENT_ID" ]; then
  CLIENT_ID=$(az ad app create --display-name "$SP_NAME" --query appId -o tsv)
  echo "   criado: $CLIENT_ID"
else
  echo "   já existia: $CLIENT_ID"
fi

echo ">> Service Principal"
if ! az ad sp show --id "$CLIENT_ID" --output none 2>/dev/null; then
  retry az ad sp create --id "$CLIENT_ID" --output none
fi

echo ">> Permissão de Contributor na assinatura"
EXISTING_ROLE=$(az role assignment list --assignee "$CLIENT_ID" --role Contributor \
  --scope "/subscriptions/$SUBSCRIPTION_ID" --query "[0].id" -o tsv 2>/dev/null || true)
if [ -z "$EXISTING_ROLE" ]; then
  retry az role assignment create --assignee "$CLIENT_ID" --role Contributor \
    --scope "/subscriptions/$SUBSCRIPTION_ID" --output none
fi

echo ">> Credencial federada para a branch main"
if [ -z "$(az ad app federated-credential list --id "$CLIENT_ID" --query "[?name=='github-main'].name" -o tsv)" ]; then
  az ad app federated-credential create --id "$CLIENT_ID" --parameters "{
    \"name\": \"github-main\",
    \"issuer\": \"https://token.actions.githubusercontent.com\",
    \"subject\": \"repo:${REPO}:ref:refs/heads/main\",
    \"audiences\": [\"api://AzureADTokenExchange\"]
  }" --output none
fi

if command -v gh >/dev/null 2>&1 && gh auth status >/dev/null 2>&1; then
  echo ">> Gravando secrets e variables no GitHub"
  gh secret set AZURE_CLIENT_ID --repo "$REPO" --body "$CLIENT_ID"
  gh secret set AZURE_TENANT_ID --repo "$REPO" --body "$TENANT_ID"
  gh secret set AZURE_SUBSCRIPTION_ID --repo "$REPO" --body "$SUBSCRIPTION_ID"
  gh variable set APP_NAME --repo "$REPO" --body "$APP_NAME"
  echo ">> Pronto."
else
  cat <<EOF

Cadastre no GitHub (Settings > Secrets and variables > Actions):

  Secrets:
    AZURE_CLIENT_ID       = $CLIENT_ID
    AZURE_TENANT_ID       = $TENANT_ID
    AZURE_SUBSCRIPTION_ID = $SUBSCRIPTION_ID

  Variables:
    APP_NAME              = $APP_NAME
EOF
fi
