<img title="Magalu Cloud" alt="Logo da Magalu Cloud" src="https://raw.githubusercontent.com/terraform-magalu-cloud/.github/61d26ff88c3d74c97d46c0957afd36894b8bbed1/profile/img/magalu.png" width="100" height="100">  <img title="Terraform" alt="Logo do Terraform" src="https://raw.githubusercontent.com/terraform-magalu-cloud/.github/61d26ff88c3d74c97d46c0957afd36894b8bbed1/profile/img/terraform.png" width="100" height="100">

[![License](https://img.shields.io/github/license/terraform-magalu-cloud/terraform-mgc-object-storage?style=flat-square)](LICENSE)
[![Release](https://img.shields.io/github/v/release/terraform-magalu-cloud/terraform-mgc-object-storage?style=flat-square)](https://github.com/terraform-magalu-cloud/terraform-mgc-object-storage/releases)
[![Terraform Version](https://img.shields.io/badge/Terraform-%3E%3D%201.11.1-623CE4.svg?logo=terraform&style=flat-square)](https://www.terraform.io/)
[![MGC Version](https://img.shields.io/badge/MGC%20Provider-%3E%3D%200.56.0-0086FF.svg?style=flat-square)](https://registry.terraform.io/providers/MagaluCloud/mgc/latest)

## Summary

Terraform module to provision and manage **Object Storage Buckets** (`mgc_object_storage_buckets`) on **Magalu Cloud (MGC)**, supporting versioning, object lock, structured or raw bucket policies, and CORS with built-in input validations.

This module is maintained by the community. If you want to contribute, check our repository:
[terraform-magalu-cloud/how-can-help](https://github.com/terraform-magalu-cloud/how-can-help)

## Key Safeguards (Provider `>= 0.56.0`)

- **Bucket Naming**: validates S3 naming rules (3–63 chars, lowercase letters/numbers/hyphens, no IP format). Changing `bucket` forces replacement.
- **Object Lock (`lock = true`)**: validated to require `versioning = true`. Note that provider `v0.56.0` applies a fixed **1-day COMPLIANCE** default retention to new objects (immutable for 24h, blocking `terraform destroy` until expired).
- **Bucket Policy**: rejects `Condition`, `NotAction`, `NotPrincipal`, and `NotResource` because the underlying SDK silently strips them (which would create overly permissive policies and perpetual plan drift). Prefer `policy_statements` together with `owner_tenant_id` so the bucket owner automatically keeps `s3:*` access.
- **CORS**: provider `v0.56.0` supports a single CORS rule. HTTP methods are normalized to uppercase, and all 5 sub-fields receive safe non-empty defaults (`allowed_headers = ["*"]`, `expose_headers = ["ETag"]`, `max_age_seconds = 3600`) to avoid unknown-value errors on create and `[]` vs `null` drift.
- **Regions**: Magalu Cloud Object Storage supports only `br-se1` and `br-ne1`.
- **Destruction**: `mgc_object_storage_buckets` has no `force_destroy`. Buckets must be empty (no active objects, old versions, or delete markers) before `terraform destroy`. Use `make empty-bucket BUCKET=<name>` when needed.

## Usage

### Basic Bucket

```hcl
module "bucket" {
  source = "git::https://github.com/terraform-magalu-cloud/terraform-mgc-object-storage.git?ref=v1.0.0"

  bucket     = "my-app-assets-bucket"
  versioning = true
}
```

### Complete Bucket (Versioning + Policy + CORS)

```hcl
module "bucket" {
  source = "git::https://github.com/terraform-magalu-cloud/terraform-mgc-object-storage.git?ref=v1.0.0"

  bucket          = "my-app-public-assets"
  versioning      = true
  lock            = false
  owner_tenant_id = var.owner_tenant_id # from `mgc auth tenant list`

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
}
```

## Examples

- [`examples/default`](examples/default/): Basic bucket with versioning enabled.
- [`examples/complete`](examples/complete/): Bucket with versioning, CORS, and optional structured policy (`owner_tenant_id` + `policy_statements`).

## Lifecycle Management with `Makefile`

The [`Makefile`](Makefile) centralizes creation, editing, maintenance, destruction, offline tests, and documentation generation.
Credential precedence: `TF_ARGS` → `*.tfvars` → `TF_VAR_*` → `MGC_*` → mock UUIDv4 fallback (used only for `plan`/`validate`/`test` and automatically blocked by `check-creds` on `apply`/`refresh`/`import`/`destroy`/`empty-bucket`).

```bash
export TF_VAR_api_key="<api-key-uuidv4>"
export TF_VAR_key_pair_id="<key-pair-id-uuidv4>"
export TF_VAR_key_pair_secret="<key-pair-secret-uuidv4>"
export TF_VAR_region="br-se1"

make help                                                   # List all available targets
make init                                                   # Initialize root module and examples
make validate                                               # Validate root module and examples
make test                                                   # Run offline unit tests (mock_provider)
make plan DIR=examples/default DIR2=""                      # Plan creation/updates for default example
make apply DIR=examples/default DIR2=""                     # Apply creation/updates for default example
make refresh DIR=examples/default                           # Detect drift (maintenance)
make import DIR=examples/default BUCKET=my-bucket           # Import an existing bucket into state
make empty-bucket BUCKET=my-bucket                          # Delete objects, old versions, and delete markers
make destroy DIR=examples/default DIR2=""                   # Destroy resources
make docs                                                   # Update badges and regenerate READMEs
```

See [`scripts/README.md`](scripts/README.md) for details on the helper scripts (`empty-bucket.sh` and `update-badges.py`).

## Requirements

| Name | Version |
|------|---------|
| <a name="requirement_terraform"></a> [terraform](#requirement\_terraform) | >= 1.11.1 |
| <a name="requirement_mgc"></a> [mgc](#requirement\_mgc) | >= 0.56.0 |

## Providers

| Name | Version |
|------|---------|
| <a name="provider_mgc"></a> [mgc](#provider\_mgc) | >= 0.56.0 |

## Modules

No modules.

## Resources

| Name | Type |
|------|------|
| [mgc_object_storage_buckets.this](https://registry.terraform.io/providers/MagaluCloud/mgc/latest/docs/resources/object_storage_buckets) | resource |

## Inputs

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|:--------:|
| <a name="input_bucket"></a> [bucket](#input\_bucket) | Name of the object storage bucket to be created. Changing this forces a new resource (replace). | `string` | n/a | yes |
| <a name="input_cors"></a> [cors](#input\_cors) | Single CORS rule configuration for the bucket (provider v0.56.0 supports only one rule). HTTP methods are normalized to uppercase, and all 5 fields receive safe non-empty defaults to avoid unknown-value errors on create and [] vs null drift. | <pre>object({<br>    allowed_methods = list(string)<br>    allowed_origins = list(string)<br>    allowed_headers = optional(list(string), ["*"])<br>    expose_headers  = optional(list(string), ["ETag"])<br>    max_age_seconds = optional(number, 3600)<br>  })</pre> | `null` | no |
| <a name="input_create"></a> [create](#input\_create) | Controls if the object storage bucket should be created. | `bool` | `true` | no |
| <a name="input_lock"></a> [lock](#input\_lock) | Enable Object Lock for this bucket. Requires versioning = true. WARNING: In provider v0.56.0 this applies a fixed 1-day COMPLIANCE default retention to all new objects, making them immutable for 24h and blocking destroy until expired. | `bool` | `false` | no |
| <a name="input_owner_tenant_id"></a> [owner\_tenant\_id](#input\_owner\_tenant\_id) | Optional Magalu Cloud owner Tenant UUID (from 'mgc auth tenant list'). When set together with 'policy\_statements', automatically prepends an Allow s3:* statement for the owner tenant so you do not lose access to the bucket (required on MGC when combining bucket policy with CORS or subsequent updates/destroy). Cannot be combined with raw 'policy'. | `string` | `null` | no |
| <a name="input_policy"></a> [policy](#input\_policy) | Bucket policy document as a JSON string. Mutually exclusive with 'policy\_statements'. Note: 'Condition', 'NotAction', 'NotPrincipal', and 'NotResource' are rejected because mgc-sdk-go v1.21.1 silently drops them. | `string` | `null` | no |
| <a name="input_policy_id"></a> [policy\_id](#input\_policy\_id) | Optional policy Id when generating the bucket policy from 'policy\_statements'. | `string` | `null` | no |
| <a name="input_policy_statements"></a> [policy\_statements](#input\_policy\_statements) | Structured list of bucket policy statements used to safely generate the policy JSON. Mutually exclusive with 'policy'. If 'resources' is omitted, defaults to [bucket, "bucket/*"]. On Magalu Cloud, set 'owner\_tenant\_id' (or include an explicit owner Allow s3:* statement) to avoid locking out the bucket owner. | <pre>list(object({<br>    sid       = optional(string)<br>    effect    = string<br>    principal = any<br>    actions   = list(string)<br>    resources = optional(list(string))<br>  }))</pre> | `[]` | no |
| <a name="input_versioning"></a> [versioning](#input\_versioning) | Enable versioning for this bucket. Once enabled, setting to false suspends versioning (existing versions remain and still block destroy). | `bool` | `false` | no |

## Outputs

| Name | Description |
|------|-------------|
| <a name="output_bucket"></a> [bucket](#output\_bucket) | Name of the created object storage bucket. |
| <a name="output_cors"></a> [cors](#output\_cors) | CORS configuration applied to the bucket, help application or website load objects this bucket, if any. |
| <a name="output_lock"></a> [lock](#output\_lock) | Whether object lock is enabled for this bucket. |
| <a name="output_policy"></a> [policy](#output\_policy) | Bucket policy document applied to the bucket, if any. |
| <a name="output_region"></a> [region](#output\_region) | The region where the bucket is located. |
| <a name="output_url"></a> [url](#output\_url) | The URL endpoint of the created object storage bucket. |
| <a name="output_versioning"></a> [versioning](#output\_versioning) | Whether versioning is enabled for this bucket. |

## License

Apache 2.0 licensed. See [LICENSE](LICENSE) for details.
