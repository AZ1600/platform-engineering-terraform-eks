variable "cluster_name" {
  description = "Amazon EKS cluster name"
  type        = string
}

variable "cluster_version" {
  description = "Kubernetes version for Amazon EKS"
  type        = string

  # 1.35 is the oldest version in EKS standard support as of December 2026.
  validation {
    condition = (
      can(regex("^1\\.[0-9]+$", var.cluster_version)) &&
      try(tonumber(split(".", var.cluster_version)[1]) >= 35, false)
    )
    error_message = "Use an EKS version in standard support, written as 1.35 or later."
  }
}

variable "vpc_id" {
  description = "VPC ID used by the EKS cluster"
  type        = string
}

variable "subnet_ids" {
  description = "Subnet IDs used by the EKS cluster"
  type        = list(string)
  nullable    = false

  validation {
    condition = (
      length(var.subnet_ids) >= 2 &&
      length(distinct(var.subnet_ids)) == length(var.subnet_ids) &&
      alltrue([
        for id in var.subnet_ids : try(trimspace(id) != "" && id == trimspace(id), false)
      ])
    )
    error_message = "Provide at least two distinct subnet IDs. Entries cannot be null, blank, repeated or padded with whitespace."
  }
}

variable "environment" {
  description = "Deployment environment"
  type        = string
}

variable "node_instance_types" {
  description = "EC2 instance types used by the managed node group"
  type        = list(string)

  validation {
    condition     = length(var.node_instance_types) > 0
    error_message = "At least one EKS node instance type must be supplied."
  }

  validation {
    condition = var.node_cost_policy == null ? true : try(alltrue([
      for id in var.node_instance_types : contains(var.node_cost_policy.allowed_instance_types, id)
    ]), false)
    error_message = "Every worker instance type must be allowed by the environment cost policy."
  }
}

variable "node_desired_size" {
  description = "Desired number of worker nodes"
  type        = number

  validation {
    condition     = var.node_desired_size % 1 == 0
    error_message = "node_desired_size must be a whole number of worker nodes."
  }

  validation {
    condition = (
      var.node_min_size <= var.node_desired_size &&
      var.node_desired_size <= var.node_max_size
    )

    error_message = "EKS node desired size must be between node_min_size and node_max_size."
  }
}

variable "node_min_size" {
  description = "Minimum number of worker nodes"
  type        = number

  validation {
    condition     = var.node_min_size % 1 == 0
    error_message = "node_min_size must be a whole number of worker nodes."
  }

  validation {
    condition     = var.node_min_size >= 0
    error_message = "EKS node minimum size cannot be negative."
  }
}

variable "node_max_size" {
  description = "Maximum number of worker nodes"
  type        = number

  validation {
    condition     = var.node_max_size % 1 == 0
    error_message = "node_max_size must be a whole number of worker nodes."
  }

  validation {
    condition     = var.node_max_size >= 1
    error_message = "EKS node maximum size must be at least 1."
  }

  validation {
    condition     = var.node_cost_policy == null ? true : try(var.node_max_size <= var.node_cost_policy.max_nodes, false)
    error_message = "Maximum worker count exceeds the environment cost policy."
  }
}

variable "tags" {
  description = "Tags applied to EKS resources"
  type        = map(string)

  validation {
    condition = var.node_cost_policy == null ? true : try((
      trimspace(var.tags["Project"]) != "" &&
      trimspace(var.tags["Environment"]) != "" &&
      var.tags["Environment"] == var.environment
    ), false)
    error_message = "Supply a non-empty Project tag and an Environment tag matching the deployment environment."
  }
}

variable "cluster_endpoint_private_access" {
  description = "Enable private access to the Amazon EKS API endpoint"
  type        = bool
  default     = true

  validation {
    condition     = var.cluster_endpoint_private_access || var.cluster_endpoint_public_access
    error_message = "At least one EKS API endpoint access mode (private or public) must be enabled."
  }
}

variable "cluster_endpoint_public_access" {
  description = "Enable public access to the Amazon EKS API endpoint"
  type        = bool
  default     = false
}

variable "cluster_endpoint_public_access_cidrs" {
  description = "CIDR blocks allowed to access the public Amazon EKS API endpoint"
  type        = list(string)
  default     = []

  validation {
    condition = (
      !var.cluster_endpoint_public_access ||
      (
        length(var.cluster_endpoint_public_access_cidrs) > 0 &&
        alltrue([
          for cidr in var.cluster_endpoint_public_access_cidrs :
          can(cidrhost(cidr, 0)) &&
          try(tonumber(split("/", cidr)[1]) > 0, false)
        ])
      )
    )

    error_message = "When public EKS API access is enabled, supply valid restricted IPv4 or IPv6 CIDRs; unrestricted /0 ranges are not allowed."
  }
}

variable "enable_cluster_creator_admin_permissions" {
  description = "Grant the Terraform cluster creator administrator access"
  type        = bool
  default     = false
}

variable "cluster_admin_principal_arn" {
  description = "Optional IAM principal granted explicit Amazon EKS cluster administrator access"
  type        = string
  default     = null
}

variable "node_disk_size" {
  description = "Encrypted root disk size in GiB for EKS managed nodes"
  type        = number
  default     = 30

  validation {
    condition     = var.node_disk_size >= 20
    error_message = "EKS node disk size must be at least 20 GiB."
  }

  validation {
    condition     = var.node_cost_policy == null ? true : try(var.node_disk_size <= var.node_cost_policy.max_disk_gib, false)
    error_message = "Worker root disk exceeds the environment cost policy."
  }
}

variable "cluster_enabled_log_types" {
  description = "Amazon EKS control plane log types sent to CloudWatch"
  type        = list(string)

  default = [
    "api",
    "audit",
    "authenticator",
    "controllerManager",
    "scheduler",
  ]

  validation {
    condition = alltrue([
      for log_type in var.cluster_enabled_log_types :
      contains(
        [
          "api",
          "audit",
          "authenticator",
          "controllerManager",
          "scheduler",
        ],
        log_type
      )
    ])

    error_message = "EKS control plane log types must be valid Amazon EKS log types."
  }
}

variable "cluster_log_retention_days" {
  description = "Days to keep EKS control plane logs in CloudWatch"
  type        = number
  default     = 90

  validation {
    condition     = contains([30, 60, 90, 180, 365, 400, 731], var.cluster_log_retention_days)
    error_message = "Log retention must be 30, 60, 90, 180, 365, 400 or 731 days."
  }
}

variable "node_cost_policy" {
  description = "Optional worker limits and allocation tag checks for the calling environment."
  type = object({
    max_nodes              = number
    max_disk_gib           = number
    allowed_instance_types = set(string)
  })
  default = null

  validation {
    condition = var.node_cost_policy == null ? true : try(
      var.node_cost_policy.max_nodes >= 1 &&
      var.node_cost_policy.max_nodes % 1 == 0 &&
      var.node_cost_policy.max_disk_gib >= 20 &&
      var.node_cost_policy.max_disk_gib % 1 == 0 &&
      length(var.node_cost_policy.allowed_instance_types) > 0 &&
      alltrue([for id in var.node_cost_policy.allowed_instance_types : trimspace(id) != ""]),
      false
    )
    error_message = "Supply whole-number limits of at least one node and 20 GiB, and a non-empty list of instance types."
  }
}
