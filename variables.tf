variable "project_name" {
  description = "Nom du projet AWS"
  type        = string
  default     = "projet-iac-aws"
}

variable "vpc_cidr" {
  description = "plage d adresses IPv4 du VPC"
  type        = string
  default     = "10.10.0.0/16"
}

variable "public_subnet_cidrs" {
  description = "Plages d adresses IPv4 des sous reseaux publics"
  type        = list(string)
  default     = ["10.10.1.0/24", "10.10.3.0/24"]
}

variable "private_subnet_cidrs" {
  description = "Plages d adresses IPv4 des sous reseaux prives"
  type        = list(string)
  default     = ["10.10.2.0/24", "10.10.4.0/24"]
}

