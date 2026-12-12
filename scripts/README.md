# Scripts auxiliares

Scripts de suporte acionados pelo [`Makefile`](../Makefile) para manutenção e documentação do módulo.

## `empty-bucket.sh`

Remove **objetos ativos, versões antigas e *delete markers*** de um bucket no Magalu Cloud Object Storage antes de executar `terraform destroy`.

- **Por que é necessário:** o recurso `mgc_object_storage_buckets` (`v0.56.0`) não implementa `force_destroy`, o console oculta versões antigas/*delete markers*, e `mgc object-storage objects delete-all` não limpa histórico de versões.
- **Como funciona:** utiliza `aws s3api list-object-versions` + `delete-object --version-id` (com `jq`) apontando para `https://<regiao>.magaluobjects.com` e reaproveitando `TF_VAR_key_pair_id` / `TF_VAR_key_pair_secret` (ou `MGC_KEY_PAIR_ID` / `MGC_KEY_PAIR_SECRET`). Caso `aws` ou `jq` não estejam disponíveis, faz fallback para `mgc object-storage objects delete-all`.
- **Uso:**
  ```bash
  make empty-bucket BUCKET=meu-bucket
  # ou diretamente:
  ./scripts/empty-bucket.sh meu-bucket br-se1
  ```

## `update-badges.py`

Lê `required_version` e a versão do provider `mgc` em [`version.tf`](../version.tf) e atualiza automaticamente os badges de versão em [`docs/.header.md`](../docs/.header.md).

- **Uso:**
  ```bash
  make update-badges
  # executado automaticamente por:
  make docs
  ```
