#!/usr/bin/env bash
# ==============================================================================
# empty-bucket.sh
# ==============================================================================
# Esvazia completamente um bucket do Magalu Cloud Object Storage (S3),
# removendo objetos ativos, versões antigas e delete markers.
#
# Por que este script existe?
#   - O recurso `mgc_object_storage_buckets` (provider v0.56.0) não possui
#     `force_destroy` e falha com `BucketNotEmpty` se houver qualquer objeto,
#     versão histórica ou delete marker no bucket.
#   - O console web lista apenas objetos ativos, ocultando versões/delete markers.
#   - O comando `mgc object-storage objects delete-all` não limpa versões antigas.
#
# Uso:
#   ./scripts/empty-bucket.sh <nome-do-bucket> [regiao]
#   make empty-bucket BUCKET=<nome-do-bucket>
#
# Variáveis de ambiente utilizadas:
#   TF_VAR_key_pair_id     (ou MGC_KEY_PAIR_ID)     - Access Key S3 (UUIDv4)
#   TF_VAR_key_pair_secret (ou MGC_KEY_PAIR_SECRET) - Secret Key S3 (UUIDv4)
#   TF_VAR_region          (ou MGC_REGION)          - Região S3 (padrão: br-se1)
#
# Dependências:
#   - Preferencial: `aws` CLI + `jq` (remove versões antigas e delete markers).
#   - Fallback:     `mgc` CLI (remove apenas objetos ativos).
#
# Aviso:
#   Buckets com Object Lock ativo (modo COMPLIANCE de 1 dia no provider v0.56.0)
#   recusarão a remoção de versões até a expiração da retenção.
# ==============================================================================

set -euo pipefail

BUCKET="${1:-}"
REGION="${2:-${TF_VAR_region:-${MGC_REGION:-br-se1}}}"
ACCESS_KEY="${TF_VAR_key_pair_id:-${MGC_KEY_PAIR_ID:-}}"
SECRET_KEY="${TF_VAR_key_pair_secret:-${MGC_KEY_PAIR_SECRET:-}}"

if [[ -z "$BUCKET" ]]; then
  echo "Uso: $0 <bucket> [region]" >&2
  exit 1
fi

ENDPOINT="https://${REGION}.magaluobjects.com"

# Caminho preferencial: API S3 via AWS CLI + jq para listar e remover
# tanto Versions quanto DeleteMarkers paginando de 1000 em 1000 itens.
if command -v aws >/dev/null 2>&1 && command -v jq >/dev/null 2>&1 && [[ -n "$ACCESS_KEY" ]] && [[ -n "$SECRET_KEY" ]]; then
  echo "Removendo objetos, versões antigas e delete markers de '${BUCKET}' (${ENDPOINT})..."
  export AWS_ACCESS_KEY_ID="$ACCESS_KEY"
  export AWS_SECRET_ACCESS_KEY="$SECRET_KEY"
  export AWS_DEFAULT_REGION="$REGION"
  export AWS_EC2_METADATA_DISABLED=true

  deleted=0
  while true; do
    payload="$(aws s3api list-object-versions \
      --endpoint-url "$ENDPOINT" \
      --bucket "$BUCKET" \
      --max-items 1000 \
      --output json)"

    items="$(echo "$payload" | jq -c '[(.Versions // [])[], (.DeleteMarkers // [])[] | {Key: .Key, VersionId: .VersionId}]')"
    count="$(echo "$items" | jq 'length')"

    if [[ "$count" -eq 0 ]]; then
      break
    fi

    # Remove cada versão/delete marker individualmente para evitar
    # incompatibilidades de Content-MD5 do endpoint S3 em deleções em lote.
    while IFS= read -r item; do
      key="$(echo "$item" | jq -r '.Key')"
      vid="$(echo "$item" | jq -r '.VersionId')"
      aws s3api delete-object \
        --endpoint-url "$ENDPOINT" \
        --bucket "$BUCKET" \
        --key "$key" \
        --version-id "$vid" >/dev/null
      deleted=$((deleted + 1))
    done < <(echo "$items" | jq -c '.[]')
  done

  echo "Concluído: ${deleted} versão(ões)/delete marker(s) removido(s) de '${BUCKET}'."
else
  # Fallback via mgc CLI quando aws/jq ou credenciais S3 não estiverem disponíveis.
  echo "Aviso: 'aws' CLI ou credenciais S3 não encontrados; usando 'mgc object-storage objects delete-all'."
  echo "Nota: o comando do mgc CLI pode não remover versões antigas/delete markers de buckets versionados."
  mgc object-storage objects delete-all "$BUCKET" --region "$REGION"
fi
