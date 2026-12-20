terraform {
  backend "s3" {
    bucket         = "olha-fursova-lesson-5-tfstate"
    key            = "lesson-5/terraform.tfstate"
    region         = "eu-north-1"
    dynamodb_table = "terraform-locks"
    encrypt        = true
  }
}