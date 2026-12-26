# IAM role for Jenkins Kubernetes Agent
resource "aws_iam_role" "kaniko" {
  name = "${var.cluster_name}-jenkins-agent"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect = "Allow"
      Principal = {
        Federated = var.oidc_provider_arn
      }
      Action = "sts:AssumeRoleWithWebIdentity"
      Condition = {
        StringEquals = {
          "${var.oidc_issuer}:aud" = "sts.amazonaws.com"
          "${var.oidc_issuer}:sub" = "system:serviceaccount:${var.namespace}:jenkins-kaniko"
        }
      }
    }]
  })
}

# Permissions for ECR image upload
resource "aws_iam_role_policy" "kaniko_ecr" {
  name = "jenkins-ecr-push"
  role = aws_iam_role.kaniko.name

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect   = "Allow"
        Action   = ["ecr:GetAuthorizationToken"]
        Resource = "*"
      },
      {
        Effect = "Allow"
        Action = [
          "ecr:BatchCheckLayerAvailability",
          "ecr:InitiateLayerUpload",
          "ecr:UploadLayerPart",
          "ecr:CompleteLayerUpload",
          "ecr:PutImage",
          "ecr:BatchGetImage",
          "ecr:GetDownloadUrlForLayer"
        ]
        Resource = var.ecr_repository_arn
      }
    ]
  })
}

# Kubernetes ServiceAccount for Kaniko
resource "kubernetes_service_account_v1" "kaniko" {
  metadata {
    name      = "jenkins-kaniko"
    namespace = kubernetes_namespace_v1.jenkins.metadata[0].name

    annotations = {
      "eks.amazonaws.com/role-arn"               = aws_iam_role.kaniko.arn
      "eks.amazonaws.com/sts-regional-endpoints" = "true"
    }
  }

  depends_on = [
    aws_iam_role_policy.kaniko_ecr
  ]
}