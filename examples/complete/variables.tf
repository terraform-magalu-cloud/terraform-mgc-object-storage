variable "api_key" {
  description = "The API Key for authentication with the Magalu Cloud API (UUIDv4)."
  type        = string
  sensitive   = true
}

variable "key_pair_id" {
  description = "The Key Pair ID for Magalu Cloud Object Storage (UUIDv4)."
  type        = string
  sensitive   = true
}

variable "key_pair_secret" {
  description = "The Key Pair Secret for Magalu Cloud Object Storage (UUIDv4)."
  type        = string
  sensitive   = true
}

variable "region" {
  description = "Magalu Cloud region for Object Storage. Only 'br-se1' and 'br-ne1' are supported for S3 endpoints."
  type        = string
  default     = "br-se1"

  validation {
    condition     = contains(["br-se1", "br-ne1"], var.region)
    error_message = "Object Storage only supports regions 'br-se1' and 'br-ne1'."
  }
}

variable "bucket" {
  description = "Name of the bucket to be created (must be globally unique within the region)."
  type        = string
  default     = "mgc-complete-bucket-example"
}

variable "owner_tenant_id" {
  description = "Optional Magalu Cloud owner Tenant UUID (from 'mgc auth tenant list'). Required to enable the bucket policy in this example without locking out the owner during CORS/object operations."
  type        = string
  default     = null
}
