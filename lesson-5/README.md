
# Lesson 5 — AWS Infrastructure with Terraform

## Project Overview

This project demonstrates the deployment of AWS infrastructure
using Terraform and a modular architecture for GoIT Neoversity DevOps course

The infrastructure includes:

- Amazon S3 for remote Terraform state storage.
- DynamoDB for state locking.
- VPC with three public and three private subnets.
- Internet Gateway and NAT Gateway.
- Route tables and subnet associations.
- Amazon ECR with automatic image scanning and access policy.

## Project Structure

```text
lesson-5/
├── main.tf
├── backend.tf
├── outputs.tf
├── README.md
├── .gitignore
├── .terraform.lock.hcl
├── modules/
│   ├── s3-backend/
│   │   ├── s3.tf
│   │   ├── dynamodb.tf
│   │   ├── variables.tf
│   │   └── outputs.tf
│   ├── vpc/
│   │   ├── vpc.tf
│   │   ├── routes.tf
│   │   ├── variables.tf
│   │   └── outputs.tf
│   └── ecr/
│       ├── ecr.tf
│       ├── variables.tf
│       └── outputs.tf
└── screenshots/
```

## Technologies

- Terraform v1.17.3
- AWS Provider v6.75.0
- AWS CLI
- Amazon Web Services

## AWS Region

The infrastructure is deployed in `eu-north-1`
(Europe, Stockholm).

The region was changed from `us-west-2` because the AWS
project environment restricts resource creation outside
its assigned region through a Service Control Policy (SCP). 
I had troubles to connect an studying account from GoIT so
I chose to use my own AWS account.

## Terraform Modules

### S3 Backend

Creates:

- S3 bucket for Terraform state storage.
- S3 bucket versioning.
- DynamoDB table with the `LockID` partition key.

DynamoDB locking is used according to the assignment
requirements, although Terraform marks this mechanism
as deprecated.

### VPC

Creates a VPC with the CIDR block `10.0.0.0/16`.

| Availability Zone | Public Subnet | Private Subnet |
|---|---|---|
| eu-north-1a | 10.0.1.0/24 | 10.0.4.0/24 |
| eu-north-1b | 10.0.2.0/24 | 10.0.5.0/24 |
| eu-north-1c | 10.0.3.0/24 | 10.0.6.0/24 |

The module also creates:

- Internet Gateway.
- Elastic IP.
- NAT Gateway.
- Public and private route tables.
- Six route table associations.

Public subnets use the Internet Gateway, while private
subnets access the Internet through the NAT Gateway.

### ECR

Creates a private Amazon ECR repository with:

- Automatic image scanning on push.
- Repository access policy.
- Repository URL output.

## Deployment Instructions

### 1. Verify AWS authentication

```bash
aws sts get-caller-identity
aws configure set region eu-north-1
```

### 2. Bootstrap the backend

For the first deployment, temporarily I disabled the remote
backend because the S3 bucket and DynamoDB table must
exist before it can be initialized.

```bash
mv backend.tf backend.tf.disabled
terraform init
terraform validate
terraform plan -target=module.s3_backend
terraform apply -target=module.s3_backend
```

### 3. Configure the remote backend

```bash
mv backend.tf.disabled backend.tf
terraform init -migrate-state
```

Confirm the state migration when prompted.

### 4. Deploy the remaining infrastructure

```bash
terraform plan
terraform apply
```

### 5. Verify the deployment

```bash
terraform plan
terraform output
terraform state list
```

The expected plan result after successful deployment were:

```text
No changes. Your infrastructure matches the configuration.
```

And indeed it was (screenshot is presented below).

## Infrastructure Cleanup

Before destroying the infrastructure, I migrate the remote
state back to the local backend.

```bash
mv backend.tf backend.tf.disabled
terraform init -migrate-state
terraform state list
```

Confirm the state migration and verify that all managed
resources are present in the local state.

Destroy the infrastructure:

```bash
terraform destroy
terraform state list
```

After successful destruction, restore the backend
configuration:

```bash
mv backend.tf.disabled backend.tf
```


## Deployment Results

- Backend bootstrap: 3 resources added.
- Infrastructure deployment: 20 resources added.
- Total managed resources: 23.
- Final Terraform plan: no changes.
- Infrastructure cleanup: 23 resources destroyed.
- Remaining state entries: 0.

## Screenshots

### Terraform Apply

![Terraform Apply](screenshots/apply%20complete.png)

### Terraform Plan Verification

![Terraform Plan](screenshots/terraform%20plan%20-%20no%20changes.png)

### S3 Remote State

![S3](screenshots/aws%20s3.png)

### DynamoDB State Locking

![DynamoDB](screenshots/dynamodb.png)

### VPC Resource Map

![VPC](screenshots/VPC%20Resource%20map.png)

### NAT Gateway

![NAT Gateway](screenshots/NAT%20Gateway.png)

### Amazon ECR

![ECR](screenshots/Amazon%20ECR.png)

### Infrastructure Cleanup

![Terraform Destroy](screenshots/terraform%20destroy.png)

## Security and Cost Management

Terraform state files, local provider files and sensitive
variables are excluded from Git using `.gitignore`.

The Terraform provider dependency lock file is included
in version control.

All resources created during this assignment were
successfully destroyed to avoid unnecessary AWS costs.
