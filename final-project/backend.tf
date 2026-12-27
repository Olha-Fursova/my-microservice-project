terraform {
  backend "s3" {
    bucket         = "olha-fursova-final-project-tfstate"
    key            = "final-project/terraform.tfstate"
    region         = "eu-north-1"
    dynamodb_table = "final-project-terraform-locks"
    encrypt        = true
  }
}