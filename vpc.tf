module "vpc" {
  source  = "terraform-aws-modules/vpc/aws"
  version = "5.8.1"

  name = "gitops-eks-vpc"
  cidr = "10.0.0.0/16"

  azs             = ["us-east-1a", "us-east-1b"]
  private_subnets = ["10.0.1.0/24", "10.0.2.0/24"]
  public_subnets  = ["10.0.101.0/24", "10.0.102.0/24"]

  # Disable NAT Gateway to save money and bypass private routing issues
  enable_nat_gateway = false
  enable_dns_hostnames = true

  # Ensure instances get public IPs to communicate with EKS control plane
  map_public_ip_on_launch = true

  # Tags required by Kubernetes to discover subnets for Load Balancers
  public_subnet_tags = {
    "kubernetes.io/role/elb" = 1
  }

  private_subnet_tags = {
    "kubernetes.io/role/internal-elb" = 1
  }
}
