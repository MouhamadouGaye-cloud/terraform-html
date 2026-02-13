provider "google" {
  project     = "terraform-html-demo"
  region      = "us-central1"
  credentials = file("key.json")
}

# Bucket existant (préserve ton site HTML)
resource "google_storage_bucket" "website" {
  name     = "terraform-html-demo-html-site"
  location = "US"

  website {
    main_page_suffix = "index.html"
    not_found_page   = "404.html"
  }

  uniform_bucket_level_access = true
  force_destroy = true   # <- terraform supprime la ressource 
  
}

# IAM binding pour rendre le bucket public (si nécessaire)
resource "google_storage_bucket_iam_binding" "public" {
  bucket = google_storage_bucket.website.name
  role   = "roles/storage.objectViewer"
  members = [
    "allUsers",
  ]
}

# IP statique pour le Load Balancer
resource "google_compute_global_address" "lb_ip" {
  name = "html-site-ip"
}

# Certificat SSL géré pour ton domaine
resource "google_compute_managed_ssl_certificate" "ssl_cert" {
  name = "html-site-cert"

  managed {
    domains = [
      "mouhamadougaye.com",
      "www.mouhamadougaye.com"
    ]
  }
}

# Backend bucket pour le Load Balancer
resource "google_compute_backend_bucket" "backend" {
  name        = "html-backend"
  bucket_name = google_storage_bucket.website.name
  enable_cdn  = true
}

# URL map pour le Load Balancer
resource "google_compute_url_map" "url_map" {
  name = "html-url-map"

  default_service = google_compute_backend_bucket.backend.id
}

# HTTPS proxy
resource "google_compute_target_https_proxy" "https_proxy" {
  name             = "html-https-proxy"
  url_map          = google_compute_url_map.url_map.id
  ssl_certificates = [google_compute_managed_ssl_certificate.ssl_cert.id]
}

# Forwarding rule HTTPS
resource "google_compute_global_forwarding_rule" "https_forwarding" {
  name        = "html-https-forwarding"
  target      = google_compute_target_https_proxy.https_proxy.id
  port_range  = "443"
  ip_address  = google_compute_global_address.lb_ip.address
}

resource "google_dns_managed_zone" "main" {
  name     = "main-zone"
  dns_name = "mouhamadougaye.com."
}

resource "google_dns_record_set" "root" {
  name = "mouhamadougaye.com."
  type = "A"
  ttl  = 300

  managed_zone = google_dns_managed_zone.main.name
  rrdatas      = [google_compute_global_address.lb_ip.address]
}

resource "google_dns_record_set" "www" {
  name = "www.mouhamadougaye.com."
  type = "A"
  ttl  = 300

  managed_zone = google_dns_managed_zone.main.name
  rrdatas      = [google_compute_global_address.lb_ip.address]
}
