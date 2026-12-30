# Plans the committed terraform.tfvars against a mocked AWS. No credentials needed.
mock_provider "aws" {
  mock_data "aws_iam_policy_document" {
    defaults = {
      json = "{\"Version\":\"2012-10-17\",\"Statement\":[]}"
    }
  }

  mock_data "aws_partition" {
    defaults = {
      partition  = "aws"
      dns_suffix = "amazonaws.com"
    }
  }

  mock_data "aws_caller_identity" {
    defaults = {
      account_id = "123456789012"
      arn        = "arn:aws:iam::123456789012:role/test"
    }
  }

  mock_data "aws_iam_session_context" {
    defaults = {
      issuer_arn = "arn:aws:iam::123456789012:role/test"
    }
  }
}

variables {
  cluster_admin_principal_arn = "arn:aws:iam::123456789012:role/platform-admin"
}

run "prod_survives_a_zone_failure" {
  command = plan

  assert {
    condition     = output.environment == "prod" && output.cluster_version == var.cluster_version
    error_message = "The prod values must reach the EKS cluster."
  }

  assert {
    condition     = length(var.availability_zones) == 3 && output.nat_gateway_count == 3
    error_message = "Prod needs three zones with a NAT gateway in each."
  }

  assert {
    condition     = var.node_min_size >= length(var.availability_zones)
    error_message = "Prod needs at least one worker for each zone."
  }

  assert {
    condition     = !var.cluster_endpoint_public_access
    error_message = "The prod EKS API must stay private."
  }
}

run "reject_user_as_administrator" {
  command = plan

  variables {
    cluster_admin_principal_arn = "arn:aws:iam::123456789012:user/someone"
  }

  expect_failures = [var.cluster_admin_principal_arn]
}

run "reject_another_environment" {
  command = plan

  variables {
    environment = "dev"
  }

  expect_failures = [var.environment]
}
