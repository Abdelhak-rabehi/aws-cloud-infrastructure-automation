# le reseau virtuel (VPC)
resource "aws_vpc" "main" {
  cidr_block           = var.vpc_cidr
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = {
    Name    = var.project_name
    Project = var.project_name
  }
}

# zones de disponibilite
locals {
  availability_zone = [
    "eu-west-3a",
    "eu-west-3b"
  ]
}

# sous-reseaux publics

resource "aws_subnet" "public" {
  count = length(var.public_subnet_cidrs)

  vpc_id            = aws_vpc.main.id
  cidr_block        = var.public_subnet_cidrs[count.index]
  availability_zone = local.availability_zone[count.index]

  map_public_ip_on_launch = true


  tags = {
    Name    = "${var.project_name}-subnet-${count.index + 1}"
    Project = var.project_name
    Type    = "Public"
  }
}

#sous-reseaux-prives

resource "aws_subnet" "private" {
  count = length(var.private_subnet_cidrs)

  vpc_id                  = aws_vpc.main.id
  cidr_block              = var.private_subnet_cidrs[count.index]
  availability_zone       = local.availability_zone[count.index]
  map_public_ip_on_launch = false

  tags = {
    Name    = "${var.project_name}-subnet-${count.index + 1}"
    Project = var.project_name
    Type    = "private"
  }
}


# table de routage

resource "aws_route_table" "main" {
  vpc_id = aws_vpc.main.id

  tags = {
    Name    = "${var.project_name}-route-table"
    Project = var.project_name
  }
}


resource "aws_network_acl" "main" {
  vpc_id = aws_vpc.main.id

  subnet_ids = concat(
    aws_subnet.public[*].id,
    aws_subnet.private[*].id
  )

  ingress {
    rule_no    = 100
    protocol   = "-1"
    action     = "allow"
    cidr_block = "0.0.0.0/0"
    from_port  = 0
    to_port    = 0
  }

  egress {
    rule_no    = 100
    protocol   = "-1"
    action     = "allow"
    cidr_block = "0.0.0.0/0"
    from_port  = 0
    to_port    = 0
  }

  tags = {
    Name    = "${var.project_name}-nacl"
    Project = var.project_name
  }
}
