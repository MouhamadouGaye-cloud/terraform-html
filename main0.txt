provider "google" {
  credentials = file("key.json")
  project     = var.project_id
  region      = "us-central1"
}

resource "google_storage_bucket" "website" {
  name     = "${var.project_id}-html-site"
  location = "US"

  website {
    main_page_suffix = "index.html"
    not_found_page   = "404.html"
  }

  uniform_bucket_level_access = true
}

resource "google_storage_bucket_iam_binding" "public" {
  bucket = google_storage_bucket.website.name
  role   = "roles/storage.objectViewer"

  members = [
    "allUsers",
  ]
}
