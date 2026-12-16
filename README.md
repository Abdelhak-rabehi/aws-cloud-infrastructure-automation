# Déploiement automatisé d'une infrastructure réseau AWS Multi-AZ avec Terraform

![Terraform](https://img.shields.io/badge/Terraform-844FBA?logo=terraform&logoColor=white)
![AWS](https://img.shields.io/badge/AWS-FF9900?logo=amazonwebservices&logoColor=white)
![GitHub Actions](https://img.shields.io/badge/GitHub_Actions-2088FF?logo=githubactions&logoColor=white)
![Infrastructure as Code](https://img.shields.io/badge/IaC-Infrastructure_as_Code-green)

## Présentation du projet

Ce projet consiste à concevoir et à automatiser le déploiement
d'une infrastructure réseau Cloud sur Amazon Web Services (AWS)
à l'aide de Terraform, selon les principes de l'Infrastructure
as Code (IaC).

L'architecture repose sur un réseau virtuel privé (VPC)
réparti sur deux zones de disponibilité afin d'améliorer
la résilience, la disponibilité et la segmentation du réseau.

Une pipeline d'intégration continue (CI) a également été
mise en place avec GitHub Actions pour automatiser la
validation du code Terraform.

## Objectifs du projet

- Automatiser le provisionnement des ressources AWS.
- Concevoir une architecture réseau Multi-AZ.
- Assurer la segmentation des réseaux publics et privés.
- Permettre un accès Internet sortant aux instances privées.
- Administrer les instances EC2 sans exposition SSH publique.
- Garantir la reproductibilité de l'infrastructure.
- Automatiser la validation du code avec GitHub Actions.

## Technologies utilisées

| Technologie | Utilisation |
|-------------|-------------|
| Terraform | Infrastructure as Code |
| AWS | Fournisseur Cloud |
| HCL | Langage de configuration Terraform |
| Amazon VPC | Réseau virtuel privé |
| Amazon EC2 | Machines virtuelles |
| AWS IAM | Gestion des autorisations |
| AWS Systems Manager | Administration des instances |
| Git et GitHub | Gestion de versions |
| GitHub Actions | Intégration continue |
| AWS CLI | Interaction avec AWS |

## Architecture réseau

- **Région AWS** : Europe (Paris) `eu-west-3`
- **VPC** : `10.10.0.0/16`
- **Zones de disponibilité** : `eu-west-3a` et `eu-west-3b`

```mermaid
flowchart BT
    subgraph VPC["AWS VPC - 10.10.0.0/16"]
        subgraph AZ1["eu-west-3a"]
            EC1["EC2 privée 1 - 10.10.2.0/24"]
            NAT1["NAT Gateway 1 - 10.10.1.0/24"]
            EC1 --> NAT1
        end
        subgraph AZ2["eu-west-3b"]
            EC2["EC2 privée 2 - 10.10.4.0/24"]
            NAT2["NAT Gateway 2 - 10.10.3.0/24"]
            EC2 --> NAT2
        end
        NAT1 --> IGW["Internet Gateway"]
        NAT2 --> IGW
    end
    IGW --> Internet["Internet"]

    style EC1 fill:#dbeafe,color:#000
    style EC2 fill:#dbeafe,color:#000
    style NAT1 fill:#dcfce7,color:#000
    style NAT2 fill:#dcfce7,color:#000
    style IGW fill:#ffedd5,color:#000
```

## Plan d'adressage IPv4

| Sous-réseau | Zone | CIDR | Ressource |
|-------------|------|------|-----------|
| Public 1 | eu-west-3a | 10.10.1.0/24 | NAT Gateway 1 |
| Privé 1 | eu-west-3a | 10.10.2.0/24 | EC2 1 |
| Public 2 | eu-west-3b | 10.10.3.0/24 | NAT Gateway 2 |
| Privé 2 | eu-west-3b | 10.10.4.0/24 | EC2 2 |

## Ressources AWS provisionnées

| Ressource | Quantité |
|-----------|----------|
| VPC | 1 |
| Availability Zones utilisées | 2 |
| Sous-réseaux publics | 2 |
| Sous-réseaux privés | 2 |
| Internet Gateway | 1 |
| NAT Gateways | 2 |
| Elastic IP | 2 |
| Tables de routage | 3 |
| Instances EC2 | 2 |

## Sécurité et administration

- Instances EC2 sans adresse IP publique.
- Security Group sans règle entrante.
- Administration via AWS Systems Manager Session Manager.
- Gestion des permissions avec AWS IAM.
- Volumes EBS chiffrés.
- Séparation des sous-réseaux publics et privés.
- Absence de clés AWS dans le code Terraform.

Les instances utilisent Amazon Linux 2023, le type
`t3.micro` et un volume EBS chiffré de 8 Gio.

## Structure du projet

| Fichier | Description |
|---------|-------------|
| `main.tf` | Création du VPC, des sous-réseaux et de la NACL |
| `Network.tf` | Passerelles et tables de routage |
| `Ec2.tf` | Instances EC2, Security Group et IAM |
| `variables.tf` | Variables de configuration |
| `providers.tf` | Configuration du fournisseur AWS |
| `versions.tf` | Gestion des versions |
| `outputs.tf` | Informations de sortie |
| `.gitignore` | Exclusion des fichiers sensibles et temporaires |
| `.github/workflows/terraform-ci.yml` | Pipeline CI |

## Intégration continue avec GitHub Actions

Une pipeline CI automatise les vérifications du code Terraform
à chaque push sur la branche `main` et pour les pull requests
qui ciblent cette branche.

```mermaid
flowchart TD
    A["Git Push / Pull Request"] --> B["GitHub Actions"]
    B --> C["Checkout du dépôt"]
    C --> D["Installation de Terraform"]
    D --> E["Terraform Format"]
    E --> F["Terraform Init"]
    F --> G["Terraform Validate"]
    G --> H["Validation réussie"]

    style H fill:#dcfce7,color:#000
```

### Commandes exécutées

| Commande | Fonction |
|----------|----------|
| `terraform fmt -check -recursive` | Vérification du formatage |
| `terraform init -backend=false` | Initialisation sans backend |
| `terraform validate` | Validation de la configuration |

Le déploiement et la suppression des ressources sont réalisés
manuellement depuis l'environnement local.

## Déploiement de l'infrastructure

### Prérequis

- Terraform >= 1.5.0
- AWS CLI configuré
- Compte AWS avec les autorisations nécessaires
- Git

### 1. Cloner le dépôt

```bash
git clone https://github.com/Abdelhak-rabehi/aws-cloud-infrastructure-automation.git
cd aws-cloud-infrastructure-automation
```

### 2. Initialiser Terraform

```bash
terraform init
```

### 3. Valider la configuration

```bash
terraform validate
```

### 4. Prévisualiser les changements

```bash
terraform plan
```

### 5. Déployer l'infrastructure

```bash
terraform apply
```

### 6. Afficher les résultats

```bash
terraform output
```

## Suppression de l'infrastructure

Afin d'éviter les coûts AWS inutiles, les ressources sont
supprimées après les tests et les vérifications.

```bash
terraform destroy
```

> Attention : les NAT Gateways, les instances EC2 et les
> adresses IPv4 publiques peuvent entraîner des frais AWS.

## Améliorations futures

- Mise en place d'un backend distant Amazon S3.
- Intégration de Terraform Plan dans la pipeline CI.
- Authentification AWS avec OIDC.
- Modularisation du code Terraform.
- Renforcement des règles Network ACL.

## Auteur

**Abdelhak RABEHI**

Université Sorbonne Paris Nord — Institut Galilée

Projet universitaire — Infrastructure as Code et automatisation des réseaux Cloud avec Terraform et AWS

[Profil GitHub](https://github.com/Abdelhak-rabehi)
