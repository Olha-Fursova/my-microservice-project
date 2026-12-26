terraform {
  backend "s3" {
    bucket         = "olha-fursova-lesson-db-module-tfstate"
    key            = "lesson-db-module/terraform.tfstate"
    region         = "eu-north-1"
    dynamodb_table = "lesson-db-module-terraform-locks"
    encrypt        = true
  }
}