<!-- BEGIN_TF_DOCS -->
## Requirements

| Name | Version |
|------|---------|
| <a name="requirement_terraform"></a> [terraform](#requirement\_terraform) | >= 1.11.1 |
| <a name="requirement_mgc"></a> [mgc](#requirement\_mgc) | >= 0.56.0 |

## Providers

No providers.

## Modules

| Name | Source | Version |
|------|--------|---------|
| <a name="module_complete_bucket"></a> [complete\_bucket](#module\_complete\_bucket) | ../../ | n/a |

## Resources

No resources.

## Inputs

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|:--------:|
| <a name="input_api_key"></a> [api\_key](#input\_api\_key) | The API Key for authentication with the Magalu Cloud API (UUIDv4). | `string` | n/a | yes |
| <a name="input_bucket"></a> [bucket](#input\_bucket) | Name of the bucket to be created (must be globally unique within the region). | `string` | `"mgc-complete-bucket-example"` | no |
| <a name="input_key_pair_id"></a> [key\_pair\_id](#input\_key\_pair\_id) | The Key Pair ID for Magalu Cloud Object Storage (UUIDv4). | `string` | n/a | yes |
| <a name="input_key_pair_secret"></a> [key\_pair\_secret](#input\_key\_pair\_secret) | The Key Pair Secret for Magalu Cloud Object Storage (UUIDv4). | `string` | n/a | yes |
| <a name="input_owner_tenant_id"></a> [owner\_tenant\_id](#input\_owner\_tenant\_id) | Optional Magalu Cloud owner Tenant UUID (from 'mgc auth tenant list'). Required to enable the bucket policy in this example without locking out the owner during CORS/object operations. | `string` | `null` | no |
| <a name="input_region"></a> [region](#input\_region) | Magalu Cloud region for Object Storage. Only 'br-se1' and 'br-ne1' are supported for S3 endpoints. | `string` | `"br-se1"` | no |

## Outputs

| Name | Description |
|------|-------------|
| <a name="output_bucket"></a> [bucket](#output\_bucket) | Name of the created bucket. |
| <a name="output_cors"></a> [cors](#output\_cors) | CORS configuration applied. |
| <a name="output_lock"></a> [lock](#output\_lock) | Whether object lock is enabled. |
| <a name="output_objects"></a> [objects](#output\_objects) | Managed objects created in the bucket. |
| <a name="output_policy"></a> [policy](#output\_policy) | Bucket policy JSON applied. |
| <a name="output_region"></a> [region](#output\_region) | Region where the bucket is located. |
| <a name="output_url"></a> [url](#output\_url) | URL endpoint of the created bucket. |
| <a name="output_versioning"></a> [versioning](#output\_versioning) | Whether versioning is enabled. |
<!-- END_TF_DOCS -->