module "vpc" {
  source  = "terraform-aws-modules/vpc/aws"
  version = "~> 6.9"

  name = "gitops-eks-vpc"
  cidr = "10.0.0.0/16"

  azs             = ["${var.region}a", "${var.region}b"]
  private_subnets = ["10.0.1.0/24", "10.0.2.0/24"]
  public_subnets  = ["10.0.101.0/24", "10.0.102.0/24"]

  # No NAT gateway (saves ~$33/month). The servers sit in the public subnets instead,
  # each with its own public IP so they can reach AWS and download images.
  enable_nat_gateway   = false
  enable_dns_hostnames = true

  map_public_ip_on_launch = true

  # Tags Kubernetes uses to find where to put load balancers.
  public_subnet_tags = {
    "kubernetes.io/role/elb" = 1
  }

  private_subnet_tags = {
    "kubernetes.io/role/internal-elb" = 1
  }
}
