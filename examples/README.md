# Examples

- [`default/`](default/): Criação básica de um bucket com versionamento habilitado.
- [`complete/`](complete/): Configuração completa com versionamento, CORS, bucket policy estruturada (`policy_statements`) e objetos gerenciados (`objects`).
- [`invalid-antipatterns/`](invalid-antipatterns/): Exemplos de configurações inválidas bloqueadas pelas validações do módulo.

## Como testar localmente

```bash
export MGC_API_KEY="seu-api-key-uuidv4"
export MGC_KEY_PAIR_ID="seu-key-pair-id-uuidv4"
export MGC_KEY_PAIR_SECRET="seu-key-pair-secret-uuidv4"
export MGC_REGION="br-se1"

make init
make plan DIR=examples/default
make apply DIR=examples/default
make destroy DIR=examples/default
```
