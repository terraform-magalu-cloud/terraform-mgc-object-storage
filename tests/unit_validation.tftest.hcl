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
    objects = {
      hello = {
        content = "hello world"
      }
    }
  }

  assert {
    condition     = length(mgc_object_storage_buckets.this) == 0
    error_message = "No bucket should be planned when create = false."
  }

  assert {
    condition     = length(keys(mgc_object_storage_objects.this)) == 0
    error_message = "No objects should be planned when create = false."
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

# 6. Managed objects creation
run "verify_objects_creation" {
  command = plan

  variables {
    versioning = true
    lock       = true
    objects = {
      readme = {
        key          = "docs/readme.txt"
        content      = "hello"
        content_type = "text/plain"
      }
      locked_file = {
        content                       = "immutable"
        object_lock_retain_until_date = "2027-12-31T23:59:59Z"
      }
    }
  }

  assert {
    condition     = length(keys(mgc_object_storage_objects.this)) == 2
    error_message = "Expected 2 managed objects to be planned."
  }

  assert {
    condition     = mgc_object_storage_objects.this["readme"].key == "docs/readme.txt"
    error_message = "Custom object key should be respected."
  }

  assert {
    condition     = mgc_object_storage_objects.this["locked_file"].key == "locked_file"
    error_message = "Object key should default to the map key when omitted."
  }
}

# 7. Reject invalid object configurations
run "reject_object_without_content_or_source" {
  command = plan

  variables {
    objects = {
      empty = {
        content_type = "text/plain"
      }
    }
  }

  expect_failures = [
    var.objects,
  ]
}

run "reject_object_with_both_content_and_source" {
  command = plan

  variables {
    objects = {
      both = {
        content = "abc"
        source  = "./README.md"
      }
    }
  }

  expect_failures = [
    var.objects,
  ]
}

run "reject_object_retain_without_lock" {
  command = plan

  variables {
    versioning = true
    lock       = false
    objects = {
      locked_file = {
        content                       = "immutable"
        object_lock_retain_until_date = "2027-12-31T23:59:59Z"
      }
    }
  }

  expect_failures = [
    var.objects,
  ]
}

run "reject_object_invalid_rfc3339" {
  command = plan

  variables {
    versioning = true
    lock       = true
    objects = {
      bad_date = {
        content                       = "immutable"
        object_lock_retain_until_date = "2027-12-31"
      }
    }
  }

  expect_failures = [
    var.objects,
  ]
}
