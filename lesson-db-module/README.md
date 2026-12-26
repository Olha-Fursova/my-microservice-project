# Universal Terraform RDS and Aurora Module

## Project Overview

This project implements a reusable Terraform module for deploying
Amazon RDS and Amazon Aurora databases on AWS.

The database architecture is selected using the `use_aurora` variable.

## Features

- Standard Amazon RDS instances.
- Amazon Aurora clusters with a writer instance.
- PostgreSQL and MySQL support.
- Optional Multi-AZ configuration.
- Automatic engine version and parameter group family selection.
- Shared DB Subnet Group and Security Group.
- Engine-specific database parameters.
- Encrypted database storage.
- AWS Secrets Manager integration.
- Remote Terraform State using S3 and DynamoDB.
- Optional NAT Gateway configuration.

## Project Structure

```text
lesson-db-module/
├── main.tf
├── backend.tf
├── outputs.tf
├── README.md
├── .gitignore
├── .terraform.lock.hcl
├── modules/
│   ├── s3-backend/
│   ├── vpc/
│   ├── ecr/
│   ├── eks/
│   ├── jenkins/
│   ├── argo_cd/
│   └── rds/
│       ├── rds.tf
│       ├── aurora.tf
│       ├── shared.tf
│       ├── variables.tf
│       └── outputs.tf
├── charts/
├── django/
├── Jenkinsfile
└── screenshots/
```

The ECR, EKS, Jenkins, Argo CD and application files are retained
from previous lessons but are not deployed by the current root
Terraform configuration.

Only the S3 backend, VPC and RDS modules are active.

## Architecture

```mermaid
flowchart TD
    TF[Terraform] --> Backend[S3 and DynamoDB]
    TF --> VPC[VPC]
    TF --> RDSModule[Universal RDS Module]

    VPC --> Public[Public Subnets]
    VPC --> Private[Private Subnets]

    RDSModule --> Shared[Shared Resources]
    Private --> Shared

    Shared --> Subnet[DB Subnet Group]
    Shared --> SG[Security Group]
    Shared --> PG[Parameter Group]

    RDSModule --> Mode{use_aurora}

    Mode -->|false| RDS[RDS Instance]
    Mode -->|true| Aurora[Aurora Cluster]

    Aurora --> Writer[Writer Instance]
    Aurora -. multi_az = true .-> Reader[Reader Instance]

    RDS --> Secrets[AWS Secrets Manager]
    Aurora --> Secrets
```

## Module Files

| File | Description |
|---|---|
| `rds.tf` | Creates a standard RDS instance |
| `aurora.tf` | Creates an Aurora cluster, writer and optional reader |
| `shared.tf` | Creates shared networking and database configuration resources |
| `variables.tf` | Defines typed input variables and default values |
| `outputs.tf` | Exposes database connection and infrastructure information |

## Conditional Logic

The module uses Terraform conditional expressions and `count`
to select the database architecture.

Standard RDS:

```hcl
count = var.use_aurora ? 0 : 1
```

Aurora:

```hcl
count = var.use_aurora ? 1 : 0
```

An additional Aurora reader is created when Multi-AZ mode is enabled.

```hcl
count = var.use_aurora && var.multi_az ? 1 : 0
```

| use_aurora | multi_az | Architecture |
|---|---|---|
| false | false | RDS Single-AZ |
| false | true | RDS Multi-AZ |
| true | false | Aurora Cluster with Writer |
| true | true | Aurora Cluster with Writer and Reader |

For Aurora Multi-AZ mode, the writer and reader are placed in
different availability zones.

## Module Usage Example

```hcl
module "rds" {
  source = "./modules/rds"

  name           = "lesson-db-module"
  use_aurora     = false
  engine         = "postgres"
  engine_version = "16.16"
  instance_class = "db.t4g.micro"
  multi_az       = false

  database_name     = "devopsdb"
  username          = "dbadmin"
  allocated_storage = 20

  vpc_id     = module.vpc.vpc_id
  subnet_ids = module.vpc.private_subnet_ids

  allowed_cidr_blocks        = []
  allowed_security_group_ids = []

  backup_retention_period = 1
  deletion_protection     = false
  skip_final_snapshot     = true

  tags = {
    Project     = "lesson-db-module"
    Environment = "learning"
    ManagedBy   = "Terraform"
  }
}
```

The example uses temporary learning settings.
Production environments should retain deletion protection and
final snapshots and use an appropriate backup retention period.

## Input Variables

| Variable | Type | Default | Description |
|---|---|---|---|
| `name` | string | `lesson-db` | Database resource name prefix |
| `use_aurora` | bool | `false` | Selects Aurora instead of standard RDS |
| `engine` | string | `postgres` | PostgreSQL or MySQL engine |
| `engine_version` | string | `null` | Database engine version; selected automatically if omitted |
| `instance_class` | string | `null` | Instance class; selected according to database architecture if omitted |
| `multi_az` | bool | `false` | Enables Multi-AZ or an additional Aurora reader |
| `allocated_storage` | number | `20` | Allocated RDS storage in GiB; not used for Aurora |
| `database_name` | string | `devopsdb` | Initial database name |
| `username` | string | `dbadmin` | Master database username |
| `vpc_id` | string | Required | VPC identifier |
| `subnet_ids` | list(string) | Required | Database subnet identifiers |
| `allowed_cidr_blocks` | list(string) | `[]` | Allowed source CIDR blocks |
| `allowed_security_group_ids` | list(string) | `[]` | Security groups allowed to access the database |
| `parameters` | map(string) | `{}` | Overrides default database parameters |
| `backup_retention_period` | number | `7` | Backup retention period in days |
| `deletion_protection` | bool | `true` | Protects the database against accidental deletion |
| `skip_final_snapshot` | bool | `false` | Controls final snapshot creation |
| `tags` | map(string) | `{}` | AWS resource tags |

When `instance_class` is omitted, the module selects:

- Standard RDS: `db.t4g.micro`
- Aurora: `db.t4g.medium`

Instance class and engine version availability should be checked
in the selected AWS Region before deployment.

## Database Engine Selection

| use_aurora | engine | AWS Engine | Port |
|---|---|---|---|
| false | postgres | postgres | 5432 |
| false | mysql | mysql | 3306 |
| true | postgres | aurora-postgresql | 5432 |
| true | mysql | aurora-mysql | 3306 |

The parameter group family is selected automatically using
the `aws_rds_engine_version` data source.

## Database Parameters

### PostgreSQL

| Parameter | Value |
|---|---|
| max_connections | 50 |
| log_statement | ddl |
| work_mem | 4096 KB |

### MySQL

| Parameter | Value |
|---|---|
| max_connections | 50 |
| slow_query_log | 1 |
| long_query_time | 2 seconds |

The PostgreSQL-specific parameters `log_statement` and `work_mem`
are replaced with MySQL-compatible parameters when MySQL is selected.

Default parameters can be overridden:

```hcl
parameters = {
  max_connections = "100"
}
```

Parameter changes are configured with `pending-reboot`.

## Security

The database module uses the following security settings:

- Databases are deployed into private subnets.
- Public database access is disabled.
- Database storage encryption is enabled.
- Network access is restricted using Security Groups.
- No inbound access is allowed by default.
- Master database passwords are managed by AWS Secrets Manager.
- Passwords are not stored in Terraform source code.
- Deletion protection is enabled by default in the reusable module.
- RDS Extended Support is disabled to avoid unexpected support charges.

The temporary root configuration disables deletion protection
and final snapshots to simplify cleanup after testing.

## Prerequisites

- Terraform
- AWS CLI
- An authenticated AWS account
- Permissions to create the required AWS resources

AWS Region used in this project:

```text
eu-north-1
```

Authenticate and verify AWS access:

```bash
aws login --profile default
export AWS_PROFILE=default
aws sts get-caller-identity
```

## Infrastructure Deployment

Run all commands from the `lesson-db-module` directory.

### Step 1: Bootstrap Terraform Backend

On a fresh deployment, the remote backend resources must be created
before Terraform can use them.

If deploying in another AWS account, choose a globally unique S3
bucket name and update it consistently in `main.tf` and `backend.tf`.

Temporarily disable the remote backend:

```bash
mv backend.tf backend.tf.disabled
terraform init
terraform validate
```

Create the S3 bucket and DynamoDB table:

```bash
terraform plan -target=module.s3_backend
terraform apply -target=module.s3_backend
```

### Step 2: Migrate Terraform State

```bash
mv backend.tf.disabled backend.tf
terraform init -migrate-state
terraform state list
```

Confirm the migration when prompted.

The DynamoDB backend locking option is deprecated in current
Terraform versions but is retained to match the course
infrastructure requirements.

### Step 3: Deploy Standard RDS

```bash
terraform plan \
  -var="use_aurora=false" \
  -var="engine=postgres" \
  -var="engine_version=16.16"
```

```bash
terraform apply \
  -var="use_aurora=false" \
  -var="engine=postgres" \
  -var="engine_version=16.16"
```

### Step 4: Deploy Aurora

For an AWS account that supports provisioned Aurora clusters:

```bash
terraform plan \
  -var="use_aurora=true" \
  -var="engine=postgres" \
  -var="engine_version=16.16"
```

```bash
terraform apply \
  -var="use_aurora=true" \
  -var="engine=postgres" \
  -var="engine_version=16.16"
```

Changing `use_aurora` replaces the database architecture.
It does not migrate existing database data.

Review the destruction and creation actions carefully.
Do not switch modes on a production database without a
backup and a dedicated migration strategy.

## Additional Configuration Examples

### Standard RDS MySQL

```bash
terraform plan \
  -var="use_aurora=false" \
  -var="engine=mysql"
```

### Aurora MySQL

```bash
terraform plan \
  -var="use_aurora=true" \
  -var="engine=mysql"
```

### Custom Instance Class

```bash
terraform plan \
  -var="instance_class=db.t4g.small"
```

### Enable Multi-AZ

```bash
terraform plan \
  -var="multi_az=true"
```

Multi-AZ deployments create additional infrastructure
and may increase AWS costs.

## Outputs

| Output | Description |
|---|---|
| `database_type` | Selected database architecture |
| `database_engine` | Database engine |
| `database_engine_version` | Selected engine version |
| `database_endpoint` | Database connection hostname |
| `database_reader_endpoint` | Aurora reader endpoint |
| `database_port` | Database connection port |
| `database_name` | Initial database name |
| `database_username` | Master username |
| `database_security_group_id` | Database Security Group ID |
| `database_subnet_group_name` | DB Subnet Group name |
| `database_parameter_group_name` | Parameter Group name |
| `database_secret_arn` | AWS Secrets Manager secret ARN |
| `vpc_id` | VPC identifier |
| `private_subnet_ids` | Private subnet identifiers |
| `public_subnet_ids` | Public subnet identifiers |
| `s3_bucket_url` | Terraform State bucket URL |
| `dynamodb_table_name` | Terraform locking table name |

Display outputs:

```bash
terraform output
```

## Testing Results

| Test | Result |
|---|---|
| Terraform format and validation | Passed |
| S3 and DynamoDB backend | Successfully created |
| Remote state migration | Successful |
| RDS PostgreSQL 16.16 | Successfully deployed |
| Aurora PostgreSQL 16.16 | Plan passed; deployment restricted by AWS Free Plan |
| RDS MySQL 8.4.13 | Plan passed |
| Aurora MySQL 8.0.mysql_aurora.3.10.3 | Plan passed |
| Terraform destroy | Successful |
| Final Terraform State | Empty |

### AWS Free Plan Limitation

The standard PostgreSQL RDS instance was successfully created
and verified in AWS.

The Aurora PostgreSQL execution plan successfully generated
the required Aurora cluster, writer instance and shared resources.

However, AWS rejected the CreateDBCluster request with:

```text
FreeTierRestrictionError:
To use Aurora clusters with free plan accounts
you need to set WithExpressConfiguration.
```

The AWS Free Plan supports Aurora PostgreSQL through Express
Configuration, which differs from the provisioned Aurora
architecture implemented in this assignment.

The standard Terraform module was retained without upgrading
the AWS account to a paid plan.

Successful live deployment of Aurora has therefore not been
verified. MySQL configurations were tested using Terraform
Plan only.

Further information:

https://docs.aws.amazon.com/AmazonRDS/latest/AuroraUserGuide/aurora-free-tier.html

## Screenshots

All screenshots of the building process are saved in ./screenshots.

## Infrastructure Cleanup

To avoid unexpected AWS costs, destroy all resources after testing.

Because the S3 bucket and DynamoDB table belong to the same
Terraform configuration, migrate the state back to local storage
before destroying the infrastructure.

```bash
STATE_BACKUP=$(mktemp "$HOME/lesson-db-module-state.XXXXXX")
terraform state pull > "$STATE_BACKUP"
```

```bash
mv backend.tf backend.tf.disabled
terraform init -migrate-state
terraform state list
```

Confirm that the state was migrated successfully.

Review the destruction plan using the variables for the last
deployment or attempted deployment.

For the Aurora PostgreSQL test:

```bash
terraform plan -destroy \
  -var="use_aurora=true" \
  -var="engine=postgres" \
  -var="engine_version=16.16"
```

```bash
terraform destroy \
  -var="use_aurora=true" \
  -var="engine=postgres" \
  -var="engine_version=16.16"
```

Verify that the state is empty:

```bash
terraform state list | wc -l
```

Expected result:

```text
0
```

Restore the backend configuration:

```bash
mv backend.tf.disabled backend.tf
```

All remaining project infrastructure was successfully destroyed.
The absence of the VPC, custom database parameter groups,
S3 bucket and DynamoDB table was verified using AWS CLI.

Do not commit Terraform state files, backup files,
saved execution plans, credentials or the `.terraform/` directory.

## Author

Olha Fursova

GoIT Neoversity — DevOps
