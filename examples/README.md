# Examples

- [`default/`](default/): Criação básica de um bucket com versionamento habilitado.
- [`complete/`](complete/): Configuração completa com versionamento, CORS e bucket policy estruturada (`policy_statements` + `owner_tenant_id`).

## Como testar localmente

```bash
export TF_VAR_api_key="seu-api-key-uuidv4"
export TF_VAR_key_pair_id="seu-key-pair-id-uuidv4"
export TF_VAR_key_pair_secret="seu-key-pair-secret-uuidv4"
export TF_VAR_region="br-se1"

make init
make plan DIR=examples/default DIR2=""
make apply DIR=examples/default DIR2=""
make destroy DIR=examples/default DIR2=""
```
