# tests/unit_validation.tftest.hcl

mock_provider "mgc" {}

variables {
  bucket = "mgc-unit-test-bucket"
}

# 1. Basic bucket creation with defaults
run "verify_default_creation" {
  command = plan

  assert {
    condition     = length(mgc_object_storage_buckets.this) == 1
    error_message = "Expected exactly 1 bucket resource to be planned."
  }

  assert {
    condition     = mgc_object_storage_buckets.this[0].bucket == "mgc-unit-test-bucket"
    error_message = "Planned bucket name does not match input."
  }

  assert {
    condition     = mgc_object_storage_buckets.this[0].versioning == false
    error_message = "Default versioning should be false."
  }

  assert {
    condition     = mgc_object_storage_buckets.this[0].lock == false
    error_message = "Default lock should be false."
  }
}

# 2. Behavior when create = false
run "verify_create_false" {
  command = plan

  variables {
    create = false
  }

  assert {
    condition     = length(mgc_object_storage_buckets.this) == 0
    error_message = "No bucket should be planned when create = false."
  }
}

# 3. Valid versioning + lock combination
run "verify_versioning_and_lock_valid" {
  command = plan

  variables {
    versioning = true
    lock       = true
  }

  assert {
    condition     = mgc_object_storage_buckets.this[0].versioning == true
    error_message = "Expected versioning to be true."
  }

  assert {
    condition     = mgc_object_storage_buckets.this[0].lock == true
    error_message = "Expected lock to be true."
  }
}

# 4. Reject lock = true without versioning = true
run "reject_lock_without_versioning" {
  command = plan

  variables {
    versioning = false
    lock       = true
  }

  expect_failures = [
    var.lock,
  ]
}

# 5. Reject invalid bucket names
run "reject_invalid_bucket_name_uppercase" {
  command = plan

  variables {
    bucket = "Invalid-Bucket-Name"
  }

  expect_failures = [
    var.bucket,
  ]
}

run "reject_invalid_bucket_name_too_short" {
  command = plan

  variables {
    bucket = "ab"
  }

  expect_failures = [
    var.bucket,
  ]
}

run "reject_invalid_bucket_name_ip" {
  command = plan

  variables {
    bucket = "192.168.0.1"
  }

  expect_failures = [
    var.bucket,
  ]
}
