mock_provider "aws" {}

override_module {
  target = module.eks

  outputs = {
    cluster_name     = "platform-test"
    cluster_version  = "1.36"
    cluster_endpoint = "https://example.invalid"
  }
}

variables {
  cluster_name    = "platform-test"
  cluster_version = "1.36"

  vpc_id = "vpc-0123456789abcdef0"

  subnet_ids = [
    "subnet-0123456789abcdef0",
    "subnet-0123456789abcdef1",
  ]

  environment = "test"

  node_instance_types = [
    "t3.medium",
  ]

  node_desired_size = 2
  node_min_size     = 2
  node_max_size     = 3

  node_cost_policy = {
    max_nodes              = 3
    max_disk_gib           = 30
    allowed_instance_types = ["t3.medium"]
  }

  tags = {
    Project     = "platform-engineering"
    Environment = "test"
    ManagedBy   = "Terraform"
  }
}

run "accept_worker_policy_limits" {
  command = plan
}

run "reject_excess_nodes" {
  command = plan

  variables {
    node_max_size = 4
  }

  expect_failures = [var.node_max_size]
}

run "reject_oversized_disk" {
  command = plan

  variables {
    node_disk_size = 31
  }

  expect_failures = [var.node_disk_size]
}

run "reject_mixed_instance_types" {
  command = plan

  variables {
    node_instance_types = ["t3.medium", "m5.large"]
  }

  expect_failures = [var.node_instance_types]
}

run "reject_missing_project" {
  command = plan

  variables {
    tags = { Environment = "test" }
  }

  expect_failures = [var.tags]
}

run "reject_blank_project" {
  command = plan

  variables {
    tags = { Project = " ", Environment = "test" }
  }

  expect_failures = [var.tags]
}

run "reject_wrong_environment" {
  command = plan

  variables {
    tags = { Project = "platform-engineering", Environment = "dev" }
  }

  expect_failures = [var.tags]
}

run "reject_fractional_policy_limit" {
  command = plan

  variables {
    node_cost_policy = { max_nodes = 3.5, max_disk_gib = 30, allowed_instance_types = ["t3.medium"] }
  }

  expect_failures = [var.node_cost_policy]
}
