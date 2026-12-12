output "bucket" {
  description = "Name of the created bucket."
  value       = module.complete_bucket.bucket
}

output "url" {
  description = "URL endpoint of the created bucket."
  value       = module.complete_bucket.url
}

output "region" {
  description = "Region where the bucket is located."
  value       = module.complete_bucket.region
}

output "versioning" {
  description = "Whether versioning is enabled."
  value       = module.complete_bucket.versioning
}

output "lock" {
  description = "Whether object lock is enabled."
  value       = module.complete_bucket.lock
}

output "policy" {
  description = "Bucket policy JSON applied."
  value       = module.complete_bucket.policy
}

output "cors" {
  description = "CORS configuration applied."
  value       = module.complete_bucket.cors
}

output "objects" {
  description = "Managed objects created in the bucket."
  value       = module.complete_bucket.objects
}
