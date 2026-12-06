resource "random_id" "bucket_suffix" {
  byte_length = 4
}

resource "aws_s3_bucket" "lab" {
  provider = aws.s3

  bucket = "${var.lab_name}-${data.aws_caller_identity.current.account_id}-${random_id.bucket_suffix.hex}"
  tags   = local.common_tags
}

resource "aws_s3_bucket_public_access_block" "lab" {
  provider = aws.s3

  bucket = aws_s3_bucket.lab.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_versioning" "lab" {
  provider = aws.s3

  bucket = aws_s3_bucket.lab.id

  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "lab" {
  provider = aws.s3

  bucket = aws_s3_bucket.lab.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

resource "aws_s3_bucket_policy" "lab" {
  provider = aws.s3

  bucket = aws_s3_bucket.lab.id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "AllowLabRoleList"
        Effect = "Allow"
        Principal = {
          AWS = aws_iam_role.ec2_ssm.arn
        }
        Action   = ["s3:*"]
        Resource = aws_s3_bucket.lab.arn
      },
      {
        Sid    = "AllowLabRoleObjects"
        Effect = "Allow"
        Principal = {
          AWS = aws_iam_role.ec2_ssm.arn
        }
        Action   = ["s3:GetObject", "s3:PutObject"]
        Resource = "${aws_s3_bucket.lab.arn}/*"
      },
    ]
  })

  depends_on = [aws_s3_bucket_public_access_block.lab]
}