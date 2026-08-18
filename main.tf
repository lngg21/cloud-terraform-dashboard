provider "aws" {
  access_key                  = "desafio3"
  secret_key                  = "desafio3"
  region                      = "us-east-1"
  s3_use_path_style           = true
  skip_credentials_validation = true
  skip_metadata_api_check     = true
  skip_requesting_account_id  = true
  endpoints {
    s3 = "http://s3.localhost.localstack.cloud:4566"
  }
}

locals {
  bucket_name = "aws-cloud-dashboard"

  mime_types = {
    html = "text/html"
    css  = "text/css"
    js   = "application/javascript"
  }

  frontend_files = setunion(
    fileset("${path.module}", "*.html"),
    fileset("${path.module}", "*.css"),
    fileset("${path.module}", "*.js"),
  )
}

resource "aws_s3_bucket" "cloud-dashboard" {
  bucket = local.bucket_name
}

resource "aws_s3_bucket_website_configuration" "dashboard" {
  bucket = aws_s3_bucket.cloud-dashboard.id

  index_document {
    suffix = "index.html"
  }
}



resource "aws_s3_bucket_public_access_block" "dashboard" {
  bucket = aws_s3_bucket.cloud-dashboard.id

  block_public_acls       = false
  block_public_policy     = false
  ignore_public_acls      = false
  restrict_public_buckets = false
}

resource "aws_s3_bucket_policy" "allow_public-read" {
  bucket     = aws_s3_bucket.cloud-dashboard.id
  depends_on = [aws_s3_bucket_public_access_block.dashboard]
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid       = "PublicReadGetObject"
        Effect    = "Allow"
        Principal = "*"
        Action    = "s3:GetObject"
        Resource  = "${aws_s3_bucket.cloud-dashboard.arn}/*"
      }
    ]
  })
}

resource "aws_s3_object" "frontend_files" {
  for_each = local.frontend_files
  bucket   = aws_s3_bucket.cloud-dashboard.id
  key      = each.value
  source   = "${path.module}/${each.value}"
  content_type = lookup(
    local.mime_types,
    element(split(".", each.value), length(split(".", each.value)) - 1),
    "binary/octet-stream"
  )
  etag = filemd5("${path.module}/${each.value}")
}


output "name" {
  value       = "http://${aws_s3_bucket.cloud-dashboard.id}.s3-website.localhost.localstack.cloud:4566"
  description = ""
}


