variable "region" {
  description = "AWS region"
  type        = string
  default     = "us-east-1"
}

variable "cluster_name" {
  description = "EKS cluster name"
  type        = string
  default     = "gitops-cluster"
}

variable "kubernetes_version" {
  description = "Kubernetes version. Keep it in AWS standard support: older versions cost 6x more."
  type        = string
  default     = "1.36"
}

variable "node_instance_type" {
  description = "Server type for the worker nodes (2 vCPU, 8 GB)"
  type        = string
  default     = "m7i-flex.large"
}

variable "node_count" {
  description = "Number of worker nodes"
  type        = number
  default     = 2
}
