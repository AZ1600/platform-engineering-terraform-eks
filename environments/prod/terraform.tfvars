aws_region  = "eu-west-2"
environment = "prod"

project_name = "platform-engineering"

cluster_name    = "platform-engineering-prod"
cluster_version = "1.36"

vpc_cidr = "10.1.0.0/16"

availability_zones = [
  "eu-west-2a",
  "eu-west-2b",
  "eu-west-2c",
]

private_subnets = [
  "10.1.1.0/24",
  "10.1.2.0/24",
  "10.1.3.0/24",
]

public_subnets = [
  "10.1.101.0/24",
  "10.1.102.0/24",
  "10.1.103.0/24",
]

node_instance_types = [
  "m6i.large",
]

node_desired_size = 3
node_min_size     = 3
node_max_size     = 6

cluster_endpoint_public_access = false

node_disk_size = 50
