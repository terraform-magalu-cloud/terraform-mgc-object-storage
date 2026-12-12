# Example: Complete Object Storage bucket with versioning, CORS, structured policy, and managed objects.
# Note: 'lock' is kept false here so 'make destroy' can cleanly remove the example bucket.
# Enable 'lock = true' only when 24h COMPLIANCE immutability is intentionally required.

provider "mgc" {
  api_key         = var.api_key
  key_pair_id     = var.key_pair_id
  key_pair_secret = var.key_pair_secret
  region          = var.region
}

module "complete_bucket" {
  source = "../../"

  bucket          = var.bucket
  versioning      = true
  lock            = false
  owner_tenant_id = var.owner_tenant_id

  # On Magalu Cloud, setting a bucket policy without explicitly allowing the owner tenant
  # denies subsequent owner actions (such as SetCORS, PutObject, and DeleteBucket).
  # Provide TF_VAR_owner_tenant_id (from 'mgc auth tenant list') to enable the policy safely.
  policy_statements = var.owner_tenant_id != null ? [
    {
      sid       = "PublicReadObjects"
      effect    = "Allow"
      principal = "*"
      actions   = ["s3:GetObject"]
      resources = ["${var.bucket}/*"]
    }
  ] : []

  cors = {
    allowed_methods = ["GET", "HEAD"]
    allowed_origins = ["https://app.example.com", "https://admin.example.com"]
    allowed_headers = ["Authorization", "Content-Type"]
    expose_headers  = ["ETag"]
    max_age_seconds = 600
  }

  # Optional managed objects (mgc_object_storage_objects):
  # Known upstream bug in provider v0.56.0 (resource_objects.go): omitting
  # 'object_lock_retain_until_date' leaves it Unknown after Create and fails apply.
  # Uncomment once using a fixed provider version or when locking objects with a retain date.
  # objects = {
  #   readme = {
  #     key          = "README.txt"
  #     content      = "Managed by Terraform MGC Object Storage module."
  #     content_type = "text/plain; charset=utf-8"
  #   }
  # }
}
