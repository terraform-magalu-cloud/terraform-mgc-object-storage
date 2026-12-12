output "bucket" {
  description = "Name of the created bucket."
  value       = module.default_bucket.bucket
}

output "url" {
  description = "URL endpoint of the created bucket."
  value       = module.default_bucket.url
}

output "region" {
  description = "Region where the bucket is located."
  value       = module.default_bucket.region
}

output "versioning" {
  description = "Whether versioning is enabled."
  value       = module.default_bucket.versioning
}
