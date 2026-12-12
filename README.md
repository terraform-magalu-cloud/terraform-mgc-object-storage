<img title="Magalu Cloud" alt="Logo da Magalu Cloud" src="https://raw.githubusercontent.com/terraform-magalu-cloud/.github/61d26ff88c3d74c97d46c0957afd36894b8bbed1/profile/img/magalu.png" width="100" height="100">  <img title="Terraform" alt="Logo do Terraform" src="https://raw.githubusercontent.com/terraform-magalu-cloud/.github/61d26ff88c3d74c97d46c0957afd36894b8bbed1/profile/img/terraform.png" width="100" height="100">

[![License](https://img.shields.io/github/license/terraform-magalu-cloud/terraform-mgc-object-storage?style=flat-square)](LICENSE)
[![Release](https://img.shields.io/github/v/release/terraform-magalu-cloud/terraform-mgc-object-storage?style=flat-square)](https://github.com/terraform-magalu-cloud/terraform-mgc-object-storage/releases)
[![Terraform Version](https://img.shields.io/badge/Terraform-%3E%3D%201.11.1-623CE4.svg?logo=terraform&style=flat-square)](https://www.terraform.io/)
[![MGC Version](https://img.shields.io/badge/MGC%20Provider-%3E%3D%200.56.0-0086FF.svg?style=flat-square)](https://registry.terraform.io/providers/MagaluCloud/mgc/latest)

## Summary

Terraform module to provision and manage **Object Storage Buckets** (`mgc_object_storage_buckets`) and optional managed objects (`mgc_object_storage_objects`) on **Magalu Cloud (MGC)**, with built-in safeguards for versioning, object lock, bucket policies, and CORS.

## Key Safeguards (Provider `>= 0.56.0`)

Based on the technical analysis in [`docs/estudo-mgc_object_storage_buckets.md`](docs/estudo-mgc\_object\_storage\_buckets.md):

- **Object Lock (`lock = true`)**: validated to require `versioning = true`. Note that provider `v0.56.0` applies a fixed **1-day COMPLIANCE** default retention to new objects (immutable for 24h, blocking `terraform destroy` until expired).
- **Bucket Policy**: rejects `Condition`, `NotAction`, `NotPrincipal`, and `NotResource` because `mgc-sdk-go v1.21.1` silently strips them (which would create overly permissive policies and perpetual plan drift). Prefer `policy_statements` for safe structured policy generation.
- **CORS**: provider `v0.56.0` supports a single CORS rule. All 5 sub-fields receive safe non-empty defaults (`allowed_headers = ["*"]`, `expose_headers = ["ETag"]`, `max_age_seconds = 3600`) to avoid unknown-value errors on create and `[]` vs `null` drift.
- **Regions**: Magalu Cloud Object Storage supports only `br-se1` and `br-ne1`.
- **Destruction**: `mgc_object_storage_buckets` has no `force_destroy`. Buckets must be empty (no objects, old versions, or delete markers) before `terraform destroy`. Use `make empty-bucket BUCKET=<name>` when needed.
- **Managed Objects (`mgc_object_storage_objects` in v0.56.0)**: upstream bug in `resource_objects.go` leaves `object_lock_retain_until_date` as *unknown* after `Create` when omitted (`null`), causing `Provider returned invalid result object after apply`. Only use `objects` with a fixed provider release or when explicitly setting `object_lock_retain_until_date`.

## Usage

### Basic Bucket

```hcl
module "bucket" {
  source = "git::https://github.com/terraform-magalu-cloud/terraform-mgc-object-storage.git?ref=v1.0.0"

  bucket     = "my-app-assets-bucket"
  versioning = true
}
```

### Complete Bucket (Versioning + Policy + CORS + Managed Objects)

```hcl
module "bucket" {
  source = "git::https://github.com/terraform-magalu-cloud/terraform-mgc-object-storage.git?ref=v1.0.0"

  bucket     = "my-app-public-assets"
  versioning = true
  lock       = false

  policy_statements = [
    {
      sid       = "PublicReadObjects"
      effect    = "Allow"
      principal = "*"
      actions   = ["s3:GetObject"]
      resources = ["my-app-public-assets/*"]
    }
  ]

  cors = {
    allowed_methods = ["GET", "HEAD"]
    allowed_origins = ["https://app.example.com"]
    allowed_headers = ["Authorization", "Content-Type"]
    expose_headers  = ["ETag"]
    max_age_seconds = 600
  }

  objects = {
    config = {
      key          = "config/settings.json"
      content      = jsonencode({ environment = "prod" })
      content_type = "application/json"
    }
  }
}
```

## Lifecycle Management with `Makefile`

O [`Makefile`](Makefile) centraliza criação, edição, manutenção, destruição, testes e documentação.
As credenciais seguem a precedência: `TF_ARGS` → `*.tfvars` → `TF_VAR_*` → `MGC_*` → fallback mock UUIDv4 (usado apenas em `plan`/`validate`/`test` e bloqueado automaticamente por `check-creds` em `apply`/`destroy`).

```bash
export TF_VAR_api_key="<api-key-uuidv4>"
export TF_VAR_key_pair_id="<key-pair-id-uuidv4>"
export TF_VAR_key_pair_secret="<key-pair-secret-uuidv4>"
export TF_VAR_region="br-se1"

make help                                                   # Lista todos os comandos
make init                                                   # Inicializa módulo raiz e exemplos
make validate                                               # Valida módulo raiz e exemplos
make test                                                   # Executa testes unitários (offline, mock_provider)
make plan DIR=examples/default DIR2=""                      # Planeja criação/edição apenas de default
make apply DIR=examples/default DIR2=""                     # Aplica criação/edição apenas de default
make refresh DIR=examples/default                           # Detecta drift (manutenção)
make import DIR=examples/default BUCKET=meu-bucket          # Importa bucket existente
make empty-bucket BUCKET=meu-bucket                         # Remove objetos, versões antigas e delete markers (scripts/empty-bucket.sh)
make destroy DIR=examples/default DIR2=""                   # Destrói recursos
make docs                                                   # Atualiza badges e READMEs com terraform-docs
```

Consulte [`scripts/README.md`](scripts/README.md) para detalhes sobre os scripts auxiliares (`empty-bucket.sh` e `update-badges.py`).

## Requirements

| Name | Version |
|------|---------|
| <a name="requirement_terraform"></a> [terraform](#requirement\_terraform) | >= 1.11.1 |
| <a name="requirement_mgc"></a> [mgc](#requirement\_mgc) | >= 0.56.0 |

## Providers

| Name | Version |
|------|---------|
| <a name="provider_mgc"></a> [mgc](#provider\_mgc) | 0.56.0 |

## Modules

No modules.

## Resources

| Name | Type |
|------|------|
| [mgc_object_storage_buckets.this](https://registry.terraform.io/providers/MagaluCloud/mgc/latest/docs/resources/object_storage_buckets) | resource |
| [mgc_object_storage_objects.this](https://registry.terraform.io/providers/MagaluCloud/mgc/latest/docs/resources/object_storage_objects) | resource |

## Inputs

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|:--------:|
| <a name="input_bucket"></a> [bucket](#input\_bucket) | Name of the object storage bucket to be created. Changing this forces a new resource (replace). | `string` | n/a | yes |
| <a name="input_cors"></a> [cors](#input\_cors) | Single CORS rule configuration for the bucket (provider v0.56.0 supports only one rule). All 5 fields are populated with safe defaults to avoid unknown-value errors on create and [] vs null drift. | <pre>object({<br>    allowed_methods = list(string)<br>    allowed_origins = list(string)<br>    allowed_headers = optional(list(string), ["*"])<br>    expose_headers  = optional(list(string), ["ETag"])<br>    max_age_seconds = optional(number, 3600)<br>  })</pre> | `null` | no |
| <a name="input_create"></a> [create](#input\_create) | Controls if the object storage bucket and its managed objects should be created. | `bool` | `true` | no |
| <a name="input_lock"></a> [lock](#input\_lock) | Enable Object Lock for this bucket. Requires versioning = true. WARNING: In provider v0.56.0 this applies a fixed 1-day COMPLIANCE default retention to all new objects, making them immutable for 24h and blocking destroy until expired. | `bool` | `false` | no |
| <a name="input_objects"></a> [objects](#input\_objects) | Optional map of objects to manage inside the bucket using 'mgc\_object\_storage\_objects'. Each entry must define either 'content' or 'source' (not both). | <pre>map(object({<br>    key                           = optional(string)<br>    content                       = optional(string)<br>    source                        = optional(string)<br>    content_type                  = optional(string)<br>    object_lock_retain_until_date = optional(string)<br>  }))</pre> | `{}` | no |
| <a name="input_owner_tenant_id"></a> [owner\_tenant\_id](#input\_owner\_tenant\_id) | Optional Magalu Cloud owner Tenant UUID (from 'mgc auth tenant list'). When set together with 'policy\_statements', automatically prepends an Allow s3:* statement for the owner tenant so you do not lose access to the bucket (required on MGC when combining bucket policy with CORS/objects/destroy). | `string` | `null` | no |
| <a name="input_policy"></a> [policy](#input\_policy) | Bucket policy document as a JSON string. Mutually exclusive with 'policy\_statements'. Note: 'Condition', 'NotAction', 'NotPrincipal', and 'NotResource' are rejected because mgc-sdk-go v1.21.1 silently drops them. | `string` | `null` | no |
| <a name="input_policy_id"></a> [policy\_id](#input\_policy\_id) | Optional policy Id when generating the bucket policy from 'policy\_statements'. | `string` | `null` | no |
| <a name="input_policy_statements"></a> [policy\_statements](#input\_policy\_statements) | Structured list of bucket policy statements used to safely generate the policy JSON. Mutually exclusive with 'policy'. If 'resources' is omitted, defaults to [bucket, "bucket/*"]. | <pre>list(object({<br>    sid       = optional(string)<br>    effect    = string<br>    principal = any<br>    actions   = list(string)<br>    resources = optional(list(string))<br>  }))</pre> | `[]` | no |
| <a name="input_versioning"></a> [versioning](#input\_versioning) | Enable versioning for this bucket. Once enabled, setting to false suspends versioning (existing versions remain and still block destroy). | `bool` | `false` | no |

## Outputs

| Name | Description |
|------|-------------|
| <a name="output_bucket"></a> [bucket](#output\_bucket) | Name of the created object storage bucket. |
| <a name="output_cors"></a> [cors](#output\_cors) | CORS configuration applied to the bucket, if any. |
| <a name="output_lock"></a> [lock](#output\_lock) | Whether object lock is enabled for this bucket. |
| <a name="output_objects"></a> [objects](#output\_objects) | Map of managed objects created inside the bucket with their metadata. |
| <a name="output_policy"></a> [policy](#output\_policy) | Bucket policy document applied to the bucket, if any. |
| <a name="output_region"></a> [region](#output\_region) | The region where the bucket is located. |
| <a name="output_url"></a> [url](#output\_url) | The URL endpoint of the created object storage bucket. |
| <a name="output_versioning"></a> [versioning](#output\_versioning) | Whether versioning is enabled for this bucket. |

## License

Apache 2.0 licensed. See [LICENSE](LICENSE) for details.
