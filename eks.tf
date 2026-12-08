module "eks" {
  source  = "terraform-aws-modules/eks/aws"
  version = "~> 21.30"

  name               = var.cluster_name
  kubernetes_version = var.kubernetes_version

  # Lets kubectl on this PC reach the cluster.
  endpoint_public_access = true

  # The AWS user that runs Terraform (dev-final) becomes cluster admin.
  enable_cluster_creator_admin_permissions = true

  # Control-plane logs to CloudWatch are billed per GB and the audit log is very chatty.
  # Off for this demo cluster; Prometheus/Grafana cover monitoring.
  enabled_log_types           = []
  create_cloudwatch_log_group = false

  # Kubernetes Secrets are encrypted with a KMS key (~$1/month, charged per hour while it exists).
  # Shortest allowed wait before the key is deleted after `terraform destroy`.
  kms_key_deletion_window_in_days = 7

  vpc_id                   = module.vpc.vpc_id
  subnet_ids               = module.vpc.public_subnets
  control_plane_subnet_ids = module.vpc.public_subnets

  # Core add-ons, managed and updated by AWS.
  addons = {
    vpc-cni = {
      before_compute = true # networking must exist before the servers join
    }
    eks-pod-identity-agent = {
      before_compute = true
    }
    kube-proxy = {}
    coredns    = {}
    # Lets Kubernetes create EBS disks (needed by MongoDB and Kafka).
    aws-ebs-csi-driver = {
      pod_identity_association = [{
        role_arn        = aws_iam_role.ebs_csi.arn
        service_account = "ebs-csi-controller-sa"
      }]
      # Creates a default gp3 StorageClass; EKS no longer marks one as default for new clusters.
      configuration_values = jsonencode({
        defaultStorageClass = { enabled = true }
      })
    }
  }

  eks_managed_node_groups = {
    general = {
      ami_type       = "AL2023_x86_64_STANDARD"
      instance_types = [var.node_instance_type]
      capacity_type  = "ON_DEMAND"

      min_size     = 1
      max_size     = 3
      desired_size = var.node_count

      # 30 GB gp3 system disk per server (room for app, Kafka and monitoring images).
      block_device_mappings = {
        root = {
          device_name = "/dev/xvda"
          ebs = {
            volume_size           = 30
            volume_type           = "gp3"
            encrypted             = true
            delete_on_termination = true
          }
        }
      }
    }
  }
}
