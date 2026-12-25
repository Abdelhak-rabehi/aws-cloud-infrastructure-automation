
# Internet Gateway
resource "aws_internet_gateway" "main" {
  vpc_id = aws_vpc.main.id

  tags = {
    Name    = "${var.project_name}-igw"
    Project = var.project_name
  }
}

# Table de routage publique
resource "aws_route_table" "public" {
  vpc_id = aws_vpc.main.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.main.id
  }

  tags = {
    Name    = "${var.project_name}-public-rt"
    Project = var.project_name
  }
}

# Association des deux sous-reseaux publics
resource "aws_route_table_association" "public" {
  count = length(aws_subnet.public)

  subnet_id      = aws_subnet.public[count.index].id
  route_table_id = aws_route_table.public.id
}

# Adresse IP elastique pour la NAT Gateway
resource "aws_eip" "nat" {
  domain = "vpc"

  tags = {
    Name    = "${var.project_name}-nat-eip"
    Project = var.project_name
  }
}


# Elastic IP du NAT Gateway en AZ2
resource "aws_eip" "nat_az2" {
  domain = "vpc"

  tags = {
    Name    = "${var.project_name}-nat-eip-az2"
    Project = var.project_name
  }
}


# NAT Gateway dans le premier sous-reseau public
resource "aws_nat_gateway" "main" {
  allocation_id = aws_eip.nat.id
  subnet_id     = aws_subnet.public[0].id

  tags = {
    Name    = "${var.project_name}-nat"
    Project = var.project_name
  }

  depends_on = [
    aws_internet_gateway.main
  ]
}


# NAT Gateway de la deuxieme zone de disponibilite
resource "aws_nat_gateway" "az2" {
  allocation_id = aws_eip.nat_az2.id

  # Sous-reseau public de eu-west-3b
  subnet_id = aws_subnet.public[1].id

  depends_on = [
    aws_route_table_association.public
  ]

  tags = {
    Name    = "${var.project_name}-nat-az2"
    Project = var.project_name
  }
}


# Table de routage privee pour AZ1
resource "aws_route_table" "private" {
  vpc_id = aws_vpc.main.id

  route {
    cidr_block     = "0.0.0.0/0"
    nat_gateway_id = aws_nat_gateway.main.id
  }

  tags = {
    Name    = "${var.project_name}-private-rt"
    Project = var.project_name
  }
}


# Table de routage privee pour AZ2
resource "aws_route_table" "private_az2" {
  vpc_id = aws_vpc.main.id

  route {
    cidr_block     = "0.0.0.0/0"
    nat_gateway_id = aws_nat_gateway.az2.id
  }

  tags = {
    Name    = "${var.project_name}-private-rt-az2"
    Project = var.project_name
  }
}



# Association des sous-reseaux prives
# a leur table de routage respective
resource "aws_route_table_association" "private" {
  count = length(aws_subnet.private)

  subnet_id = aws_subnet.private[count.index].id

  route_table_id = (
    count.index == 0
    ? aws_route_table.private.id
    : aws_route_table.private_az2.id
  )
}

