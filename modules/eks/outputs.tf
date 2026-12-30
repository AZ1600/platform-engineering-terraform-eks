output "cluster_name" {
  description = "Amazon EKS cluster name"
  value       = module.eks.cluster_name
}

output "cluster_version" {
  description = "Kubernetes version of the Amazon EKS cluster"
  value       = module.eks.cluster_version
}

output "cluster_endpoint" {
  description = "Amazon EKS API server endpoint"
  value       = module.eks.cluster_endpoint
}
