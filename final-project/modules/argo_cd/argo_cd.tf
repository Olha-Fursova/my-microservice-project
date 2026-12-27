resource "kubernetes_namespace_v1" "argocd" {
  metadata {
    name = var.namespace
  }
}

resource "helm_release" "argocd" {
  name       = "argocd"
  repository = "https://argoproj.github.io/argo-helm"
  chart      = "argo-cd"
  version    = var.chart_version

  namespace = kubernetes_namespace_v1.argocd.metadata[0].name

  values = [
    file("${path.module}/values.yaml")
  ]

  wait    = true
  timeout = 600
}

resource "helm_release" "applications" {
  count = var.deploy_applications ? 1 : 0

  name      = "argocd-applications"
  chart     = "${path.module}/charts"
  namespace = kubernetes_namespace_v1.argocd.metadata[0].name

  wait    = true
  timeout = 600

  depends_on = [helm_release.argocd]
}