variable "create" {
  description = "Controls if the object storage bucket should be created."
  type        = bool
  default     = true
}

variable "bucket" {
  description = "Name of the object storage bucket to be created. Changing this forces a new resource (replace)."
  type        = string

  validation {
    condition     = length(var.bucket) >= 3 && length(var.bucket) <= 63
    error_message = "Bucket name must be between 3 and 63 characters long."
  }

  validation {
    condition     = can(regex("^[a-z0-9]([a-z0-9-]{1,61}[a-z0-9])?$", var.bucket))
    error_message = "Bucket name must contain only lowercase letters, numbers, and hyphens, and must start and end with a letter or number."
  }

  validation {
    condition     = !can(regex("^\\d+\\.\\d+\\.\\d+\\.\\d+$", var.bucket))
    error_message = "Bucket name must not be formatted as an IP address."
  }
}

variable "versioning" {
  description = "Enable versioning for this bucket. Once enabled, setting to false suspends versioning (existing versions remain and still block destroy)."
  type        = bool
  default     = false
}

variable "lock" {
  description = "Enable Object Lock for this bucket. Requires versioning = true. WARNING: In provider v0.56.0 this applies a fixed 1-day COMPLIANCE default retention to all new objects, making them immutable for 24h and blocking destroy until expired."
  type        = bool
  default     = false

  validation {
    condition     = !var.lock || var.versioning
    error_message = "Object lock ('lock = true') requires 'versioning = true'."
  }
}

variable "policy" {
  description = "Bucket policy document as a JSON string. Mutually exclusive with 'policy_statements'. Note: 'Condition', 'NotAction', 'NotPrincipal', and 'NotResource' are rejected because mgc-sdk-go v1.21.1 silently drops them."
  type        = string
  default     = null

  validation {
    condition     = var.policy == null || length(var.policy_statements) == 0
    error_message = "Variables 'policy' and 'policy_statements' are mutually exclusive. Set only one of them."
  }

  validation {
    condition     = var.policy == null ? true : can(jsondecode(var.policy))
    error_message = "Variable 'policy' must be a valid JSON string."
  }

  validation {
    condition = var.policy == null ? true : (
      can(jsondecode(var.policy).Statement) &&
      try(length(jsondecode(var.policy).Statement) > 0, false)
    )
    error_message = "Bucket policy JSON must contain a non-empty 'Statement' array."
  }

  validation {
    condition = var.policy == null ? true : alltrue([
      for stmt in try(jsondecode(var.policy).Statement, []) : (
        !contains(keys(stmt), "Condition") &&
        !contains(keys(stmt), "NotAction") &&
        !contains(keys(stmt), "NotPrincipal") &&
        !contains(keys(stmt), "NotResource")
      )
    ])
    error_message = "Fields 'Condition', 'NotAction', 'NotPrincipal', and 'NotResource' are not supported by mgc provider v0.56.0 (mgc-sdk-go v1.21.1 silently strips them, causing overly permissive policies and perpetual plan drift)."
  }
}

variable "policy_id" {
  description = "Optional policy Id when generating the bucket policy from 'policy_statements'."
  type        = string
  default     = null
}

variable "owner_tenant_id" {
  description = "Optional Magalu Cloud owner Tenant UUID (from 'mgc auth tenant list'). When set together with 'policy_statements', automatically prepends an Allow s3:* statement for the owner tenant so you do not lose access to the bucket (required on MGC when combining bucket policy with CORS or subsequent updates/destroy). Cannot be combined with raw 'policy'."
  type        = string
  default     = null

  validation {
    condition     = var.owner_tenant_id == null ? true : can(regex("^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$", var.owner_tenant_id))
    error_message = "Variable 'owner_tenant_id' must be a valid UUID (run 'mgc auth tenant list' to find it)."
  }

  validation {
    condition     = var.owner_tenant_id == null || var.policy == null
    error_message = "Variable 'owner_tenant_id' only applies to 'policy_statements' and cannot be combined with raw 'policy'. Include the owner tenant statement directly inside 'policy' instead."
  }
}

variable "policy_statements" {
  description = "Structured list of bucket policy statements used to safely generate the policy JSON. Mutually exclusive with 'policy'. If 'resources' is omitted, defaults to [bucket, \"bucket/*\"]. On Magalu Cloud, set 'owner_tenant_id' (or include an explicit owner Allow s3:* statement) to avoid locking out the bucket owner."
  type = list(object({
    sid       = optional(string)
    effect    = string
    principal = any
    actions   = list(string)
    resources = optional(list(string))
  }))
  default = []

  validation {
    condition = alltrue([
      for s in var.policy_statements : contains(["Allow", "Deny"], s.effect)
    ])
    error_message = "Each statement 'effect' must be either 'Allow' or 'Deny'."
  }

  validation {
    condition = alltrue([
      for s in var.policy_statements : length(s.actions) > 0
    ])
    error_message = "Each statement must specify at least one action in 'actions'."
  }

  validation {
    condition = alltrue([
      for s in var.policy_statements : s.resources == null ? true : length(s.resources) > 0
    ])
    error_message = "When provided, statement 'resources' must not be empty."
  }
}

variable "cors" {
  description = "Single CORS rule configuration for the bucket (provider v0.56.0 supports only one rule). HTTP methods are normalized to uppercase, and all 5 fields receive safe non-empty defaults to avoid unknown-value errors on create and [] vs null drift."
  type = object({
    allowed_methods = list(string)
    allowed_origins = list(string)
    allowed_headers = optional(list(string), ["*"])
    expose_headers  = optional(list(string), ["ETag"])
    max_age_seconds = optional(number, 3600)
  })
  default = null

  validation {
    condition     = var.cors == null ? true : length(var.cors.allowed_methods) > 0
    error_message = "CORS 'allowed_methods' must contain at least one HTTP method."
  }

  validation {
    condition = var.cors == null ? true : alltrue([
      for m in var.cors.allowed_methods : contains(["GET", "PUT", "POST", "DELETE", "HEAD"], upper(m))
    ])
    error_message = "CORS 'allowed_methods' entries must be valid HTTP methods: GET, PUT, POST, DELETE, or HEAD."
  }

  validation {
    condition     = var.cors == null ? true : length(var.cors.allowed_origins) > 0
    error_message = "CORS 'allowed_origins' must contain at least one origin."
  }

  validation {
    condition     = var.cors == null ? true : length(var.cors.allowed_headers) > 0
    error_message = "CORS 'allowed_headers' must not be an empty list (use [\"*\"] or specific headers to avoid perpetual [] vs null drift in provider v0.56.0)."
  }

  validation {
    condition     = var.cors == null ? true : length(var.cors.expose_headers) > 0
    error_message = "CORS 'expose_headers' must not be an empty list (use [\"ETag\"] or specific headers to avoid perpetual [] vs null drift in provider v0.56.0)."
  }

  validation {
    condition     = var.cors == null ? true : var.cors.max_age_seconds >= 0
    error_message = "CORS 'max_age_seconds' must be greater than or equal to 0."
  }
}
