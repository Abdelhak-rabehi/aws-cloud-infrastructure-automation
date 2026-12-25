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

[Architecture](#architecture) · [Déploiement](#déploiement) · [Tests réseau](#tests-réseau) · [Intégration continue](#intégration-continue) · [Suppression](#suppression)

## Architecture

Le VPC `10.10.0.0/16` contient un sous-réseau privé et un sous-réseau public par zone. Les flèches représentent le trajet des connexions IPv4 initiées par les instances vers Internet.

```mermaid
flowchart LR
    subgraph ZA["eu-west-3a"]
        A["EC2 privée 1"] --> NA["NAT Gateway 1 · EIP 1"]
    end
    subgraph ZB["eu-west-3b"]
        B["EC2 privée 2"] --> NB["NAT Gateway 2 · EIP 2"]
    end
    NA --> IGW["Internet Gateway"]
    NB --> IGW
    IGW --> NET(["Internet"])
    classDef compute fill:#e0f2fe,stroke:#0369a1,color:#0c4a6e
    classDef gateway fill:#fff1dc,stroke:#b45309,color:#78350f
    class A,B compute
    class NA,NB gateway
```

| Zone | Sous-réseau privé | Sous-réseau public | Passerelle NAT | Elastic IP |
| --- | --- | --- | --- | --- |
| `eu-west-3a` | `10.10.2.0/24` | `10.10.1.0/24` | `aws_nat_gateway.main` | `aws_eip.nat` |
| `eu-west-3b` | `10.10.4.0/24` | `10.10.3.0/24` | `aws_nat_gateway.az2` | `aws_eip.nat_az2` |

### Routage IPv4

[Network.tf](./Network.tf) associe **trois tables de routage** aux quatre sous-réseaux. Chaque table contient une route par défaut `0.0.0.0/0`.

| Table Terraform | Sous-réseaux associés | Cible de la route par défaut |
| --- | --- | --- |
| `aws_route_table.public` | Les deux sous-réseaux publics | `aws_internet_gateway.main` |
| `aws_route_table.private` | Privé de `eu-west-3a` | `aws_nat_gateway.main` |
| `aws_route_table.private_az2` | Privé de `eu-west-3b` | `aws_nat_gateway.az2` |

Chaque instance utilise la passerelle NAT de sa zone. Si une zone devient indisponible, la sortie Internet de l’autre zone reste indépendante. Le dépôt ne configure pas de basculement automatique entre les deux passerelles.

Une quatrième table, `aws_route_table.main`, est déclarée dans [main.tf](./main.tf). Aucun sous-réseau du projet ne lui est associé.

### Sécurité et administration

- **Instances** — Chaque instance `t3.micro` utilise Amazon Linux 2023 x86_64. Terraform récupère l’AMI via un paramètre public de SSM. Le volume racine `gp3` de 8 Gio est chiffré et l’accès aux métadonnées exige IMDSv2.
- **Filtrage** — Le groupe de sécurité des EC2 ne comporte aucune règle entrante et autorise toutes les sorties IPv4. L’ACL réseau commune aux quatre sous-réseaux autorise tout le trafic IPv4 dans les deux sens.
- **Accès distant** — Le profil d’instance utilise un rôle IAM doté de la politique `AmazonSSMManagedInstanceCore`. L’agent SSM établit des connexions HTTPS vers AWS via la passerelle NAT de sa zone. Cette configuration permet d’utiliser [Session Manager](https://docs.aws.amazon.com/systems-manager/latest/userguide/session-manager-working-with-sessions-start.html) sans clé SSH.

## Déploiement

> [!WARNING]
> Le déploiement peut entraîner des frais AWS, notamment pour les [deux passerelles NAT](https://docs.aws.amazon.com/vpc/latest/userguide/nat-gateway-pricing.html), les données traitées, les deux IPv4 publiques, les instances et les volumes EBS. Supprimer les ressources après les essais.

### Prérequis

- Git, Terraform **1.5.0 ou supérieur** et l’interface AWS CLI configurée. Les commandes ci-dessous utilisent Bash, sous Linux ou WSL par exemple.
- Un compte AWS avec les droits de gestion des ressources VPC, EC2 et IAM du projet, dont `iam:PassRole`, et le droit de lire le paramètre SSM de l’AMI.
- Pour les tests en ligne de commande, prévoir le droit d’ouvrir une session SSM et installer `jq` et le [plugin Session Manager](https://docs.aws.amazon.com/systems-manager/latest/userguide/session-manager-working-with-install-plugin.html).

### 1. Récupérer le projet et vérifier le compte AWS

```bash
git clone https://github.com/Abdelhak-rabehi/aws-cloud-infrastructure-automation.git
cd aws-cloud-infrastructure-automation
aws sts get-caller-identity --region eu-west-3
```

Exécuter les commandes Terraform à la racine du dépôt. Les quatre variables disposent de valeurs par défaut. Aucun fichier `.tfvars` n’est requis.

<details>
<summary>Personnaliser le nom du projet et le plan d’adressage</summary>

Pour modifier les valeurs de [variables.tf](./variables.tf), créer un fichier local `terraform.tfvars`. Voici les valeurs par défaut.

```hcl
project_name         = "projet-iac-aws"
vpc_cidr             = "10.10.0.0/16"
public_subnet_cidrs  = ["10.10.1.0/24", "10.10.3.0/24"]
private_subnet_cidrs = ["10.10.2.0/24", "10.10.4.0/24"]
```

Conserver deux blocs par liste, sans chevauchement et inclus dans le VPC. Le premier élément de chaque liste correspond à `eu-west-3a`, le second à `eu-west-3b`. Pour changer de région, adapter aussi les zones dans [main.tf](./main.tf), la région dans [providers.tf](./providers.tf) et les commandes AWS CLI ci-dessous.

</details>

### 2. Vérifier la configuration et examiner le plan

```bash
terraform init
terraform fmt -check -recursive
terraform validate
terraform plan -out=infra.tfplan
```

Pour un premier déploiement avec un état vide et les valeurs par défaut, le code déclare **25 ressources gérées**. Vérifier notamment la création de deux instances EC2, deux passerelles NAT, deux Elastic IP et quatre tables de routage.

### 3. Appliquer le plan vérifié

Terraform applique le plan enregistré sans nouvelle demande de confirmation.

```bash
terraform apply infra.tfplan
terraform output
```

Le projet conserve l’état dans `terraform.tfstate` en local. Garder ce fichier pour gérer et supprimer les ressources. Le [fichier d’exclusion Git](./.gitignore) couvre l’état, les plans `*.tfplan` et les fichiers de variables locaux.

## Tests réseau

### Vérifier les adresses des instances

Depuis le poste local, interroger les instances du VPC créé par Terraform.

```bash
aws ec2 describe-instances --region eu-west-3 \
  --filters "Name=vpc-id,Values=$(terraform output -raw vpc_id)" \
  --query 'Reservations[].Instances[].{ID:InstanceId,Zone:Placement.AvailabilityZone,Privee:PrivateIpAddress,Publique:PublicIpAddress}' \
  --output table
```

**Résultat attendu** — Une instance dans chaque zone, avec une IPv4 privée et une colonne `Publique` vide ou à `None`.

### Vérifier la sortie Internet de chaque zone

**Sur le poste local**, relever les deux adresses de sortie attendues. Pour la première zone, AWS CLI interroge la passerelle à partir de son identifiant. Pour la seconde, [outputs.tf](./outputs.tf) expose directement son Elastic IP.

```bash
printf 'eu-west-3a  '
aws ec2 describe-nat-gateways --region eu-west-3 \
  --nat-gateway-ids "$(terraform output -raw nat_gateway_id)" \
  --query 'NatGateways[0].NatGatewayAddresses[0].PublicIp' \
  --output text
printf 'eu-west-3b  %s\n' "$(terraform output -raw nat_gateway_az2_public_ip)"
```

Ouvrir une session sur la première instance depuis le poste local.

```bash
aws ssm start-session --region eu-west-3 \
  --target "$(terraform output -json ec2_instance_ids | jq -r '.[0]')"
```

**Dans la session EC2**, afficher le nom de la machine et son adresse IPv4 de sortie.

```bash
hostname
curl -4fsS --max-time 10 https://checkip.amazonaws.com
```

Quitter la session avec `exit`. **Depuis le poste local**, ouvrir une session sur la seconde instance.

```bash
aws ssm start-session --region eu-west-3 \
  --target "$(terraform output -json ec2_instance_ids | jq -r '.[1]')"
```

Relancer `hostname` et `curl` dans cette session, puis la fermer avec `exit`.

**Résultat attendu** — Les deux adresses renvoyées par `curl` sont différentes. La première correspond à l’Elastic IP de `eu-west-3a` et la seconde à celle de `eu-west-3b`.

<details>
<summary>Contrôler les routes si une adresse ne correspond pas</summary>

Sur le poste local, comparer les identifiants des tables et des passerelles avec les routes présentes dans AWS.

```bash
printf 'eu-west-3a  %s  %s\n' "$(terraform output -raw private_route_table_id)" "$(terraform output -raw nat_gateway_id)"
printf 'eu-west-3b  %s  %s\n' "$(terraform output -raw private_route_table_az2_id)" "$(terraform output -raw nat_gateway_az2_id)"

aws ec2 describe-route-tables --region eu-west-3 \
  --route-table-ids "$(terraform output -raw private_route_table_id)" \
                    "$(terraform output -raw private_route_table_az2_id)" \
  --query 'RouteTables[].{Table:RouteTableId,Subnet:Associations[].SubnetId,NAT:Routes[].NatGatewayId}' \
  --output json
```

La table `private_route_table_id` doit pointer vers `nat_gateway_id` et la table `private_route_table_az2_id` vers `nat_gateway_az2_id`. Comparer les identifiants avec `terraform output`, car AWS peut renvoyer les tables dans un ordre différent.

</details>

En cas d’erreur `TargetNotConnected`, attendre que l’agent SSM s’enregistre, puis vérifier la région, le profil IAM de l’instance et le chemin de sortie HTTPS vers Systems Manager.

## Intégration continue

Le workflow [Terraform CI](./.github/workflows/terraform-ci.yml) s’exécute sur `ubuntu-latest` à chaque push sur `main` et pour les pull requests qui ciblent cette branche.

| Commande | Contrôle |
| --- | --- |
| `terraform fmt -check -recursive` | Vérifie le format des fichiers Terraform. |
| `terraform init -backend=false` | Installe les dépendances sans initialiser le backend. |
| `terraform validate` | Vérifie la syntaxe et la cohérence interne de la configuration. |

Ces contrôles ne vérifient ni les droits AWS ni la connectivité des instances. Les opérations `plan`, `apply` et `destroy` restent manuelles.

## Suppression

Depuis la racine du projet, avec le même compte AWS et le même état Terraform, lancer la commande suivante. Examiner la liste des ressources à détruire avant de confirmer.

```bash
terraform destroy
```

Après la suppression, `terraform state list` ne doit plus afficher de ressources du projet.

## Organisation du dépôt

| Fichier | Responsabilité |
| --- | --- |
| [main.tf](./main.tf) | VPC, zones, sous-réseaux, table de routage supplémentaire et ACL réseau |
| [Network.tf](./Network.tf) | Internet Gateway, deux passerelles NAT, deux Elastic IP, tables et associations de routage |
| [Ec2.tf](./Ec2.tf) | AMI, instances, groupe de sécurité, rôle IAM et profil d’instance |
| [variables.tf](./variables.tf) | Nom du projet et blocs CIDR |
| [providers.tf](./providers.tf) · [versions.tf](./versions.tf) | Région AWS, version de Terraform et contrainte `hashicorp/aws ~> 6.0` |
| [.terraform.lock.hcl](./.terraform.lock.hcl) | Version sélectionnée du fournisseur AWS et sommes de contrôle |
| [outputs.tf](./outputs.tf) | Identifiants réseau, CIDR, Elastic IP de la seconde zone, identifiants et IPv4 privées des EC2 |

---

**[Abdelhak RABEHI](https://github.com/Abdelhak-rabehi)** · Université Sorbonne Paris Nord — Institut Galilée
