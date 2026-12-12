# tests/policy_cors_validation.tftest.hcl

mock_provider "mgc" {}

variables {
  bucket = "mgc-policy-cors-test"
}

# 1. Structured policy_statements generates valid JSON with default resources
run "verify_policy_statements_generation" {
  command = plan

  variables {
    policy_id       = "PolicyTestId"
    owner_tenant_id = "123e4567-e89b-12d3-a456-426614174000"
    policy_statements = [
      {
        sid       = "PublicRead"
        effect    = "Allow"
        principal = "*"
        actions   = ["s3:GetObject"]
      }
    ]
  }

  assert {
    condition     = jsondecode(mgc_object_storage_buckets.this[0].policy).Version == "2012-10-17"
    error_message = "Generated policy must use Version 2012-10-17."
  }

  assert {
    condition     = jsondecode(mgc_object_storage_buckets.this[0].policy).Id == "PolicyTestId"
    error_message = "Generated policy must include policy_id when set."
  }

  assert {
    condition     = length(jsondecode(mgc_object_storage_buckets.this[0].policy).Statement) == 2
    error_message = "When owner_tenant_id is set, AllowOwnerFullAccess must be prepended."
  }

  assert {
    condition     = jsondecode(mgc_object_storage_buckets.this[0].policy).Statement[0].Sid == "AllowOwnerFullAccess"
    error_message = "First statement should be AllowOwnerFullAccess."
  }

  assert {
    condition     = length(jsondecode(mgc_object_storage_buckets.this[0].policy).Statement[1].Resource) == 2
    error_message = "Default resources should include both bucket and bucket/*."
  }
}

run "reject_invalid_owner_tenant_id" {
  command = plan

  variables {
    owner_tenant_id = "not-a-uuid"
  }

  expect_failures = [
    var.owner_tenant_id,
  ]
}

run "reject_owner_tenant_id_with_raw_policy" {
  command = plan

  variables {
    owner_tenant_id = "123e4567-e89b-12d3-a456-426614174000"
    policy = jsonencode({
      Version = "2012-10-17"
      Statement = [
        {
          Effect    = "Allow"
          Principal = "*"
          Action    = ["s3:GetObject"]
          Resource  = ["mgc-policy-cors-test/*"]
        }
      ]
    })
  }

  expect_failures = [
    var.owner_tenant_id,
  ]
}

# 2. Valid raw policy JSON
run "verify_raw_policy_valid" {
  command = plan

  variables {
    policy = jsonencode({
      Version = "2012-10-17"
      Statement = [
        {
          Sid       = "PublicGet"
          Effect    = "Allow"
          Principal = "*"
          Action    = ["s3:GetObject"]
          Resource  = ["mgc-policy-cors-test/*"]
        }
      ]
    })
  }

  assert {
    condition     = mgc_object_storage_buckets.this[0].policy != null
    error_message = "Expected raw policy to be planned."
  }
}

# 3. Reject setting both policy and policy_statements
run "reject_policy_and_policy_statements_both_set" {
  command = plan

  variables {
    policy = jsonencode({
      Version = "2012-10-17"
      Statement = [
        {
          Effect    = "Allow"
          Principal = "*"
          Action    = ["s3:GetObject"]
          Resource  = ["mgc-policy-cors-test/*"]
        }
      ]
    })
    policy_statements = [
      {
        effect    = "Allow"
        principal = "*"
        actions   = ["s3:GetObject"]
      }
    ]
  }

  expect_failures = [
    var.policy,
  ]
}

# 4. Reject invalid JSON in policy
run "reject_policy_invalid_json" {
  command = plan

  variables {
    policy = "{invalid-json"
  }

  expect_failures = [
    var.policy,
  ]
}

# 5. Reject policy with empty Statement array
run "reject_policy_empty_statements" {
  command = plan

  variables {
    policy = jsonencode({
      Version   = "2012-10-17"
      Statement = []
    })
  }

  expect_failures = [
    var.policy,
  ]
}

# 6. Reject Condition (silently dropped by mgc-sdk-go v1.21.1)
run "reject_policy_with_condition" {
  command = plan

  variables {
    policy = jsonencode({
      Version = "2012-10-17"
      Statement = [
        {
          Sid       = "RestrictIP"
          Effect    = "Allow"
          Principal = "*"
          Action    = ["s3:GetObject"]
          Resource  = ["mgc-policy-cors-test/*"]
          Condition = {
            IpAddress = {
              "aws:SourceIp" = ["203.0.113.0/24"]
            }
          }
        }
      ]
    })
  }

  expect_failures = [
    var.policy,
  ]
}

# 7. Reject NotAction (silently dropped by mgc-sdk-go v1.21.1)
run "reject_policy_with_not_action" {
  command = plan

  variables {
    policy = jsonencode({
      Version = "2012-10-17"
      Statement = [
        {
          Effect    = "Deny"
          Principal = "*"
          NotAction = ["s3:GetObject"]
          Resource  = ["mgc-policy-cors-test/*"]
        }
      ]
    })
  }

  expect_failures = [
    var.policy,
  ]
}

# 8. Reject invalid effect in policy_statements
run "reject_policy_statement_invalid_effect" {
  command = plan

  variables {
    policy_statements = [
      {
        effect    = "Permit"
        principal = "*"
        actions   = ["s3:GetObject"]
      }
    ]
  }

  expect_failures = [
    var.policy_statements,
  ]
}

# 9. CORS with safe defaults populates all 5 fields and normalizes methods to uppercase
run "verify_cors_with_safe_defaults" {
  command = plan

  variables {
    cors = {
      allowed_methods = ["get", "head"]
      allowed_origins = ["https://app.example.com"]
    }
  }

  assert {
    condition     = mgc_object_storage_buckets.this[0].cors.allowed_methods == tolist(["GET", "HEAD"])
    error_message = "CORS allowed_methods should be normalized to uppercase."
  }

  assert {
    condition     = mgc_object_storage_buckets.this[0].cors.allowed_headers == tolist(["*"])
    error_message = "CORS allowed_headers should default to [\"*\"]."
  }

  assert {
    condition     = mgc_object_storage_buckets.this[0].cors.expose_headers == tolist(["ETag"])
    error_message = "CORS expose_headers should default to [\"ETag\"]."
  }

  assert {
    condition     = mgc_object_storage_buckets.this[0].cors.max_age_seconds == 3600
    error_message = "CORS max_age_seconds should default to 3600."
  }
}

# 10. Reject invalid CORS HTTP method
run "reject_cors_invalid_method" {
  command = plan

  variables {
    cors = {
      allowed_methods = ["PATCH"]
      allowed_origins = ["https://app.example.com"]
    }
  }

  expect_failures = [
    var.cors,
  ]
}

# 11. Reject empty allowed_headers (prevents [] vs null drift)
run "reject_cors_empty_allowed_headers" {
  command = plan

  variables {
    cors = {
      allowed_methods = ["GET"]
      allowed_origins = ["https://app.example.com"]
      allowed_headers = []
    }
  }

  expect_failures = [
    var.cors,
  ]
}

# 12. Reject negative max_age_seconds
run "reject_cors_negative_max_age" {
  command = plan

  variables {
    cors = {
      allowed_methods = ["GET"]
      allowed_origins = ["https://app.example.com"]
      max_age_seconds = -1
    }
  }

  expect_failures = [
    var.cors,
  ]
}
