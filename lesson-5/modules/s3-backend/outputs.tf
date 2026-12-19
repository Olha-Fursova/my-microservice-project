output "bucket_url" {
  description = "URL of the S3 bucket"
  value       = "s3://${aws_s3_bucket.terraform_state.id}"
}

output "dynamodb_table_name" {
  description = "Name of the DynamoDB table"
  value       = aws_dynamodb_table.terraform_locks.name
}