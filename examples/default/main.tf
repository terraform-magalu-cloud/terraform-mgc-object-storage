# Example: Default Object Storage bucket with versioning enabled

provider "mgc" {
  api_key         = var.api_key
  key_pair_id     = var.key_pair_id
  key_pair_secret = var.key_pair_secret
  region          = var.region
}

module "default_bucket" {
  source = "../../"

  bucket     = var.bucket
  versioning = true
  lock       = false
}
