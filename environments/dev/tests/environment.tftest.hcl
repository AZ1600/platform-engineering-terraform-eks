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

run "dev_is_small_and_private" {
  command = plan

  assert {
    condition     = output.environment == "dev" && output.cluster_version == var.cluster_version
    error_message = "The dev values must reach the EKS cluster."
  }

  assert {
    condition     = output.nat_gateway_count == 1
    error_message = "Dev shares one NAT gateway to control cost."
  }

  assert {
    condition     = !var.cluster_endpoint_public_access
    error_message = "The dev EKS API must stay private."
  }
}
