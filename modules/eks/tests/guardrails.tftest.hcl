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

  tags = {
    Environment = "test"
    ManagedBy   = "Terraform"
  }
}

run "reject_empty_subnets" {
  command = plan

  variables {
    subnet_ids = []
  }

  expect_failures = [var.subnet_ids]
}

run "reject_single_subnet" {
  command = plan

  variables {
    subnet_ids = ["subnet-0123456789abcdef0"]
  }

  expect_failures = [var.subnet_ids]
}

run "reject_duplicate_subnets" {
  command = plan

  variables {
    subnet_ids = ["subnet-0123456789abcdef0", "subnet-0123456789abcdef1", "subnet-0123456789abcdef0"]
  }

  expect_failures = [var.subnet_ids]
}

run "reject_blank_subnet" {
  command = plan

  variables {
    subnet_ids = ["subnet-0123456789abcdef0", "  "]
  }

  expect_failures = [var.subnet_ids]
}

run "reject_null_subnet" {
  command = plan

  variables {
    subnet_ids = ["subnet-0123456789abcdef0", null]
  }

  expect_failures = [var.subnet_ids]
}

run "reject_padded_subnet" {
  command = plan

  variables {
    subnet_ids = ["subnet-0123456789abcdef0", " subnet-0123456789abcdef1"]
  }

  expect_failures = [var.subnet_ids]
}

run "accept_three_distinct_subnets" {
  command = plan

  variables {
    subnet_ids = ["subnet-0123456789abcdef0", "subnet-0123456789abcdef1", "subnet-0123456789abcdef2"]
  }
}

run "reject_all_eks_api_endpoints_disabled" {
  command = plan

  variables {
    cluster_endpoint_private_access = false
    cluster_endpoint_public_access  = false
  }

  expect_failures = [
    var.cluster_endpoint_private_access,
  ]
}

run "reject_malformed_public_api_cidr" {
  command = plan

  variables {
    cluster_endpoint_public_access       = true
    cluster_endpoint_public_access_cidrs = ["not-a-cidr"]
  }

  expect_failures = [
    var.cluster_endpoint_public_access_cidrs,
  ]
}

run "reject_noncanonical_unrestricted_public_api_cidr" {
  command = plan

  variables {
    cluster_endpoint_public_access       = true
    cluster_endpoint_public_access_cidrs = ["0.0.0.1/0"]
  }

  expect_failures = [
    var.cluster_endpoint_public_access_cidrs,
  ]
}

run "accept_restricted_public_api_cidr" {
  command = plan

  variables {
    cluster_endpoint_private_access      = false
    cluster_endpoint_public_access       = true
    cluster_endpoint_public_access_cidrs = ["198.51.100.0/24"]
  }
}

run "reject_public_api_without_cidrs" {
  command = plan

  variables {
    cluster_endpoint_public_access       = true
    cluster_endpoint_public_access_cidrs = []
  }

  expect_failures = [
    var.cluster_endpoint_public_access_cidrs,
  ]
}

run "reject_unrestricted_ipv4_public_api" {
  command = plan

  variables {
    cluster_endpoint_public_access = true

    cluster_endpoint_public_access_cidrs = [
      "0.0.0.0/0",
    ]
  }

  expect_failures = [
    var.cluster_endpoint_public_access_cidrs,
  ]
}

run "reject_unrestricted_ipv6_public_api" {
  command = plan

  variables {
    cluster_endpoint_public_access = true

    cluster_endpoint_public_access_cidrs = [
      "::/0",
    ]
  }

  expect_failures = [
    var.cluster_endpoint_public_access_cidrs,
  ]
}

run "reject_desired_nodes_below_minimum" {
  command = plan

  variables {
    node_min_size     = 2
    node_desired_size = 1
    node_max_size     = 3
  }

  expect_failures = [
    var.node_desired_size,
  ]
}

run "reject_desired_nodes_above_maximum" {
  command = plan

  variables {
    node_min_size     = 1
    node_desired_size = 4
    node_max_size     = 3
  }

  expect_failures = [
    var.node_desired_size,
  ]
}

run "reject_negative_minimum_nodes" {
  command = plan

  variables {
    node_min_size     = -1
    node_desired_size = 1
    node_max_size     = 3
  }

  expect_failures = [
    var.node_min_size,
  ]
}

run "reject_fractional_node_min_size" {
  command = plan

  variables {
    node_min_size = 1.5
  }

  expect_failures = [var.node_min_size]
}

run "reject_fractional_node_desired_size" {
  command = plan

  variables {
    node_desired_size = 2.5
  }

  expect_failures = [var.node_desired_size]
}

run "reject_fractional_node_max_size" {
  command = plan

  variables {
    node_max_size = 3.5
  }

  expect_failures = [var.node_max_size]
}

run "accept_scale_to_zero" {
  command = plan

  variables {
    node_min_size     = 0
    node_desired_size = 0
    node_max_size     = 1
  }
}

run "accept_fixed_node_count" {
  command = plan

  variables {
    node_min_size     = 2
    node_desired_size = 2
    node_max_size     = 2
  }
}

run "reject_empty_instance_types" {
  command = plan

  variables {
    node_instance_types = []
  }

  expect_failures = [
    var.node_instance_types,
  ]
}

run "reject_invalid_control_plane_log_type" {
  command = plan

  variables {
    cluster_enabled_log_types = [
      "api",
      "audit",
      "invalid-log-type",
    ]
  }

  expect_failures = [
    var.cluster_enabled_log_types,
  ]
}

run "reject_unsupported_version" {
  command = plan

  variables {
    cluster_version = "1.34"
  }

  expect_failures = [var.cluster_version]
}

run "reject_malformed_version" {
  command = plan

  variables {
    cluster_version = "1.36.1"
  }

  expect_failures = [var.cluster_version]
}

run "accept_oldest_supported_version" {
  command = plan

  variables {
    cluster_version = "1.35"
  }
}

run "reject_unsupported_log_retention" {
  command = plan

  variables {
    cluster_log_retention_days = 45
  }

  expect_failures = [var.cluster_log_retention_days]
}
