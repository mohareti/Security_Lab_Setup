terraform {
  required_version = ">= 1.6.0"

  required_providers {
    google = {
      source  = "hashicorp/google"
      version = "~> 6.0"
    }
  }

  # Recommended for anything beyond a throwaway lab: remote state in a
  # versioned, access-controlled GCS bucket. Create the bucket first, then
  # uncomment and set your own bucket/prefix. State can contain sensitive
  # values -- never commit *.tfstate to git.
  #
  # backend "gcs" {
  #   bucket = "REPLACE-ME-lab-tfstate"
  #   prefix = "security-lab-setup"
  # }
}

provider "google" {
  project = var.project_id
  region  = var.region
  zone    = var.zone
}
