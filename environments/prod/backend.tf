terraform {
  backend "s3" {
    key          = "eks/prod/terraform.tfstate"
    region       = "eu-west-2"
    encrypt      = true
    use_lockfile = true
  }
}
