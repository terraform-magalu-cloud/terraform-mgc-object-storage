locals {
  has_policy_statements = length(var.policy_statements) > 0

  owner_policy_statement = var.owner_tenant_id != null ? [
    {
      Sid       = "AllowOwnerFullAccess"
      Effect    = "Allow"
      Principal = var.owner_tenant_id
      Action    = ["s3:*"]
      Resource  = [var.bucket, "${var.bucket}/*"]
    }
  ] : []

  generated_policy = local.has_policy_statements ? jsonencode(merge(
    {
      Version = "2012-10-17"
      Statement = concat(
        local.owner_policy_statement,
        [
          for s in var.policy_statements : merge(
            s.sid != null ? { Sid = s.sid } : {},
            {
              Effect    = s.effect
              Principal = s.principal
              Action    = s.actions
              Resource  = coalesce(s.resources, [var.bucket, "${var.bucket}/*"])
            }
          )
        ]
      )
    },
    var.policy_id != null ? { Id = var.policy_id } : {}
  )) : null

  effective_policy = var.policy != null ? var.policy : local.generated_policy

  effective_cors = var.cors != null ? {
    allowed_methods = var.cors.allowed_methods
    allowed_origins = var.cors.allowed_origins
    allowed_headers = var.cors.allowed_headers
    expose_headers  = var.cors.expose_headers
    max_age_seconds = var.cors.max_age_seconds
  } : null
}

resource "mgc_object_storage_buckets" "this" {
  count = var.create ? 1 : 0

  bucket     = var.bucket
  versioning = var.versioning
  lock       = var.lock
  policy     = local.effective_policy
  cors       = local.effective_cors
}

resource "mgc_object_storage_objects" "this" {
  for_each = var.create ? var.objects : {}

  bucket                        = mgc_object_storage_buckets.this[0].bucket
  key                           = coalesce(each.value.key, each.key)
  content                       = each.value.content
  source                        = each.value.source
  content_type                  = each.value.content_type
  object_lock_retain_until_date = each.value.object_lock_retain_until_date
}
