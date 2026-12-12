terraform {
  required_version = ">= 1.11.1"

  required_providers {
    mgc = {
      source  = "MagaluCloud/mgc"
      version = ">= 0.56.0"
    }
  }
}
