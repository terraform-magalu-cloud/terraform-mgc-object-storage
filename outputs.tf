output "bucket" {
  description = "Name of the created object storage bucket."
  value       = try(mgc_object_storage_buckets.this[0].bucket, null)
}

output "url" {
  description = "The URL endpoint of the created object storage bucket."
  value       = try(mgc_object_storage_buckets.this[0].url, null)
}

output "region" {
  description = "The region where the bucket is located."
  value       = try(mgc_object_storage_buckets.this[0].region, null)
}

output "versioning" {
  description = "Whether versioning is enabled for this bucket."
  value       = try(mgc_object_storage_buckets.this[0].versioning, null)
}

output "lock" {
  description = "Whether object lock is enabled for this bucket."
  value       = try(mgc_object_storage_buckets.this[0].lock, null)
}

output "policy" {
  description = "Bucket policy document applied to the bucket, if any."
  value       = try(mgc_object_storage_buckets.this[0].policy, null)
}

output "cors" {
  description = "CORS configuration applied to the bucket, if any."
  value       = try(mgc_object_storage_buckets.this[0].cors, null)
}

output "objects" {
  description = "Map of managed objects created inside the bucket with their metadata."
  value = {
    for k, obj in mgc_object_storage_objects.this : k => {
      key           = obj.key
      etag          = obj.etag
      size          = obj.size
      last_modified = obj.last_modified
      content_type  = obj.content_type
    }
  }
}
