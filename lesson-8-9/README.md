
# Lesson 8–9 — CI/CD with Jenkins, Terraform, Helm and Argo CD

## Overview

This project implements an automated CI/CD pipeline for a Django application
running on Amazon EKS.

Jenkins builds a Docker image using Kaniko, publishes it to Amazon ECR,
and updates the Helm chart in a separate GitOps repository.
Argo CD automatically synchronizes the application with the desired
state defined in Git.

## Technologies

- Terraform — infrastructure as code
- AWS — VPC, S3, DynamoDB, ECR, EKS, IAM and EBS
- Kubernetes — container orchestration
- Helm — application and infrastructure deployment
- Jenkins — continuous integration
- Kaniko — Docker image building
- Argo CD — continuous delivery
- Django and PostgreSQL — application and database

## CI/CD Architecture

```mermaid
flowchart TD
    A[GitHub: lesson-8-9] --> B[Jenkins Pipeline]
    B --> C[Kaniko Build]
    C --> D[Amazon ECR]
    B --> E[Update Helm values.yaml]
    E --> F[GitOps Repository: main]
    F --> G[Argo CD Auto Sync]
    G --> H[Amazon EKS]
    D --> H
    H --> I[Django + PostgreSQL]
    J[Terraform] --> D
    J --> H
    J --> B
    J --> G
```

## Repositories

- Application and infrastructure:
  https://github.com/Olha-Fursova/my-microservice-project/tree/lesson-8-9
- GitOps repository:
  https://github.com/Olha-Fursova/my-microservice-gitops

## Project Structure

```text
lesson-8-9/
├── main.tf
├── backend.tf
├── outputs.tf
├── Jenkinsfile
├── modules/
│   ├── s3-backend/
│   ├── vpc/
│   ├── ecr/
│   ├── eks/
│   ├── jenkins/
│   └── argo_cd/
│       └── charts/
├── charts/
│   └── django-app/
├── django/
├── screenshots/
└── README.md
```

## Prerequisites

- AWS account with the required permissions
- AWS CLI
- Terraform
- kubectl
- Helm
- Git
- OpenSSL

The infrastructure was tested in the AWS region `eu-north-1` from my personal AWS Console account.

Before deploying in another AWS account, I update the globally unique
S3 bucket name and the corresponding backend configuration.
For an independent deployment, update the Git repository URLs as needed.

## 1. Deploy AWS Infrastructure

Authenticate with AWS:

```bash
aws login
export AWS_PROFILE=default
aws sts get-caller-identity
```

Run the following commands from the `lesson-8-9` directory.

Create the remote state backend using local state first:

```bash
mv backend.tf backend.tf.disabled
terraform init
terraform validate
terraform apply -target=module.s3_backend
```

Restore the backend configuration and migrate state to S3:

```bash
mv backend.tf.disabled backend.tf
terraform init -migrate-state
```

Create VPC, ECR, EKS and the EBS CSI driver:

```bash
terraform apply \
  -target=module.vpc \
  -target=module.ecr \
  -target=module.eks
```

Configure Kubernetes access:

```bash
aws eks update-kubeconfig \
  --region eu-north-1 \
  --name lesson-8-9-eks

kubectl get nodes
kubectl get pods -n kube-system
```

## 2. Install Jenkins and Argo CD

Both components are installed through Terraform using Helm releases like in previous homeworks.

```bash
terraform apply -var="deploy_applications=false"
helm list -A
kubectl get pods -n jenkins
kubectl get pods -n argocd
kubectl get pvc -n jenkins
```

Jenkins uses persistent EBS storage and a dedicated Kubernetes
ServiceAccount with an IAM role for accessing ECR.

## 3. Configure Jenkins Pipeline

Retrieve Jenkins credentials:

```bash
kubectl get secret jenkins -n jenkins \
  -o jsonpath='{.data.jenkins-admin-user}' | base64 -d
echo

kubectl get secret jenkins -n jenkins \
  -o jsonpath='{.data.jenkins-admin-password}' | base64 -d
echo
```

Access Jenkins:

```bash
kubectl port-forward -n jenkins svc/jenkins 8080:8080
```

Open http://localhost:8080.

Create a fine-grained GitHub personal access token with Contents
read/write permission restricted to the GitOps repository.

Add the token to Jenkins Credentials:

- Kind: Username with password
- Username: GitHub username
- Password: GitHub token
- ID: `gitops-github`

Create a Pipeline job with the following configuration:

| Parameter | Value |
|---|---|
| Job name | django-ci-cd |
| Definition | Pipeline script from SCM |
| SCM | Git |
| Repository | Application repository |
| Branch | */lesson-8-9 |
| Script Path | lesson-8-9/Jenkinsfile |

Run the first build manually.

The pipeline:

1. Checks out the application source code.
2. Builds the Docker image using Kaniko.
3. Publishes the image to Amazon ECR.
4. Updates the image repository and tag in Helm values.yaml.
5. Commits and pushes the changes to the GitOps main branch.

Subsequent builds are triggered automatically through SCM polling.

## 4. Deploy Django with Argo CD

Create the application namespace and secrets:

```bash
kubectl create namespace lesson-8-9

kubectl create secret generic django-app-secrets \
  --namespace lesson-8-9 \
  --from-literal=POSTGRES_PASSWORD="$(openssl rand -hex 24)" \
  --from-literal=DJANGO_SECRET_KEY="$(openssl rand -hex 32)"
```

Install Metrics Server for the Horizontal Pod Autoscaler:

```bash
helm repo add metrics-server \
  https://kubernetes-sigs.github.io/metrics-server/

helm repo update

helm upgrade --install metrics-server \
  metrics-server/metrics-server \
  --namespace kube-system \
  --wait \
  --timeout 5m
```

Activate the Argo CD Application after Jenkins has published
the first image:

```bash
terraform apply -var="deploy_applications=true"
```

Verify the application:

```bash
kubectl get applications -n argocd
kubectl get all -n lesson-8-9
```

Retrieve the Argo CD initial admin password:

```bash
kubectl -n argocd get secret argocd-initial-admin-secret \
  -o jsonpath='{.data.password}' | base64 -d
echo
```

Access Argo CD:

```bash
kubectl port-forward -n argocd svc/argocd-server 8081:443
```

Open https://localhost:8081.

Expected application status:

- Sync Status: Synced
- Health Status: Healthy

Access Django from another terminal:

```bash
kubectl port-forward -n lesson-8-9 svc/django-app 8082:80
```

Open http://localhost:8082.

## 5. Verify Automated CI/CD

Modify the Django HTML template, commit the change and push it
to the `lesson-8-9` branch.

Verify that:

- Jenkins automatically starts a new build.
- A new Docker image is published to ECR.
- Jenkins updates the image tag in the GitOps repository.
- Argo CD automatically synchronizes the application.
- The updated Django page is available.

Check the current image:

```bash
kubectl get deployment django-app -n lesson-8-9 \
  -o jsonpath='{.spec.template.spec.containers[*].image}'
echo
```

## 6. Infrastructure Cleanup

Remove the Argo CD Application while the Argo CD controller
and EKS cluster are still running:

```bash
terraform apply -var="deploy_applications=false"
```

Verify that the application resources have been removed:

```bash
kubectl get applications -n argocd
kubectl get all -n lesson-8-9
```

Remove manually created Kubernetes resources:

```bash
kubectl delete namespace lesson-8-9
helm uninstall metrics-server -n kube-system
```

Destroy Jenkins and Argo CD:

```bash
terraform destroy \
  -target=module.jenkins \
  -target=module.argo_cd
```

Verify that Jenkins persistent storage and its AWS EBS volume
have been deleted before destroying EKS:

```bash
kubectl get pv
```

Migrate Terraform state back to local storage:

```bash
mv backend.tf backend.tf.disabled
terraform init -migrate-state
```

Destroy the remaining infrastructure:

```bash
terraform plan -destroy
terraform destroy
terraform state list
```

Restore the backend configuration:

```bash
mv backend.tf.disabled backend.tf
```

Revoke the GitHub token after testing and verify that no
unnecessary AWS resources remain.

## Security and Scope

- AWS credentials are not stored in Git.
- Jenkins accesses ECR through an IAM role.
- GitHub credentials are stored in Jenkins Credentials.
- Django passwords are stored in Kubernetes Secrets.
- Terraform state files are excluded from version control.
- Services use ClusterIP and local port forwarding.

This is an educational environment. Django's development server
and temporary PostgreSQL storage are not intended for production use.

## Results

The CI/CD workflow was successfully tested, including automatic
Docker image building, ECR publishing, GitOps updates and
Argo CD synchronization.

Screenshots demonstrating the deployment process, pipeline execution,
application updates and infrastructure cleanup are available in
the [screenshots directory](./screenshots/).
