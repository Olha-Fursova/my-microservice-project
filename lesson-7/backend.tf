terraform {
  backend "s3" {
    bucket         = "olha-fursova-lesson-7-tfstate"
    key            = "lesson-7/terraform.tfstate"
    region         = "eu-north-1"
    dynamodb_table = "lesson-7-terraform-locks"
    encrypt        = true
  }
}