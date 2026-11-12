
output "vpc_id" {
  description = "Identifiant du VPC"
  value       = aws_vpc.main.id
}

output "vpc_cidr" {
  description = "Plage IPv4 du VPC"
  value       = aws_vpc.main.cidr_block
}

output "public_subnet_ids" {
  description = "Identifiants des sous-reseaux publics"
  value       = aws_subnet.public[*].id
}

output "private_subnet_ids" {
  description = "Identifiants des sous-reseaux prives"
  value       = aws_subnet.private[*].id
}

output "public_subnet_cidrs" {
  description = "Plages IPv4 des sous-reseaux publics"
  value       = aws_subnet.public[*].cidr_block
}

output "private_subnet_cidrs" {
  description = "Plages IPv4 des sous-reseaux prives"
  value       = aws_subnet.private[*].cidr_block
}

output "internet_gateway_id" {
  description = "Identifiant de l'Internet Gateway"
  value       = aws_internet_gateway.main.id
}

output "nat_gateway_id" {
  description = "Identifiant de la NAT Gateway"
  value       = aws_nat_gateway.main.id
}

output "public_route_table_id" {
  description = "Identifiant de la table de routage publique"
  value       = aws_route_table.public.id
}

output "private_route_table_id" {
  description = "Identifiant de la table de routage privee"
  value       = aws_route_table.private.id
}



output "ec2_instance_ids" {
  description = "Identifiants des instances EC2"
  value       = aws_instance.private[*].id
}

output "ec2_private_ips" {
  description = "Adresses IPv4 privees des instances"
  value       = aws_instance.private[*].private_ip
}

output "network_acl_id" {
  description = "Identifiant de la Network ACL"
  value       = aws_network_acl.main.id
}