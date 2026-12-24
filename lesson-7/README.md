
# Lesson 7 — Kubernetes on AWS with Terraform and Helm

## Опис проєкту

Розгортання Django-застосунку в Amazon EKS із використанням Terraform,
Amazon ECR та Helm. Інфраструктура базується на мережевій архітектурі
з Lesson 5, а Django-застосунок — на проєкті з Lesson 4.

## Використані Технології

- AWS EKS — Kubernetes 1.35
- AWS ECR — зберігання Docker-образів
- Terraform — Infrastructure as Code
- AWS S3 та DynamoDB — віддалений Terraform State та блокування
- Helm — розгортання Kubernetes-ресурсів
- Django, Python 3.12 та PostgreSQL 16
- Metrics Server — метрики для HPA

## Структура проєкту

```text
lesson-7/
├── modules/
│   ├── s3-backend/
│   ├── vpc/
│   ├── ecr/
│   └── eks/
├── charts/
│   └── django-app/
│       ├── Chart.yaml
│       ├── values.yaml
│       └── templates/
│           ├── deployment.yaml
│           ├── service.yaml
│           ├── configmap.yaml
│           ├── hpa.yaml
│           ├── postgresql.yaml
│           └── migration-job.yaml
├── django/
├── screenshots/
├── main.tf
├── backend.tf
├── outputs.tf
└── README.md
```

## 1. Створення інфраструктури

Регіон AWS: `eu-north-1`.

Перед початком необхідно налаштувати AWS CLI та мати встановлені
Terraform, Docker, kubectl і Helm. Тож моїм першим кроком була перевірка
наявності встановлених версі або завантаження тих, які були відсутніми.

Під час першого розгортання створюю ресурси для Terraform backend:

```bash
mv backend.tf backend.tf.disabled
terraform init
terraform apply -target=module.s3_backend

mv backend.tf.disabled backend.tf
terraform init -migrate-state
```

Створюю основну інфраструктуру:

```bash
terraform fmt -recursive
terraform validate
terraform plan
terraform apply
```

Terraform створює VPC із трьома публічними та трьома приватними
підмережами, Internet Gateway, NAT Gateway, ECR та EKS-кластер
із двома робочими вузлами типу `c7i-flex.large`. Спочатку я встановила
робочі вузли на тип t3.middle, але даний розмір не підтримувався
моєю безкоштовною підпискою, тож я змінила його на доступний на моєму
рівні підписки, який мав такі ж або близькі можливості до c7i-flex.large.

Для іншого AWS-акаунта необхідно вказати власне унікальне ім'я
S3-бакета в main.tf та backend.tf.

## 2. Підключення до EKS

```bash
aws eks update-kubeconfig \
  --region eu-north-1 \
  --name lesson-7-eks

kubectl get nodes
```

## 3. Збірка та завантаження Docker-образу в ECR

```bash
docker build -t lesson-7-django:1.0 ./django

ECR_URL=$(terraform output -raw ecr_repository_url)
ECR_REGISTRY="${ECR_URL%%/*}"

aws ecr get-login-password --region eu-north-1 | \
  docker login --username AWS --password-stdin "$ECR_REGISTRY"

docker tag lesson-7-django:1.0 "$ECR_URL:1.0"
docker push "$ECR_URL:1.0"
```

ECR налаштовано на автоматичне сканування образів.

## 4. Встановлення Metrics Server

```bash
helm repo add metrics-server https://kubernetes-sigs.github.io/metrics-server/
helm repo update

helm upgrade --install metrics-server \
  metrics-server/metrics-server \
  --version 3.14.0 \
  --namespace kube-system \
  --wait

kubectl top nodes
```

## 5. Розгортання Django через Helm

```bash
kubectl create namespace lesson-7

kubectl create secret generic django-app-secrets \
  --namespace lesson-7 \
  --from-literal=POSTGRES_PASSWORD="$(openssl rand -hex 24)" \
  --from-literal=DJANGO_SECRET_KEY="$(openssl rand -hex 32)"

helm lint charts/django-app

helm upgrade --install django-app charts/django-app \
  --namespace lesson-7 \
  --set-string image.repository="$ECR_URL" \
  --wait --wait-for-jobs --timeout 10m
```

Helm-чарт містить:

- Deployment — Django-застосунок.
- Service типу LoadBalancer — зовнішній доступ.
- ConfigMap — змінні середовища через envFrom.
- Secret — конфіденційні значення.
- HPA — масштабування від 2 до 6 реплік при цільовому CPU 70%.
- PostgreSQL — база даних.
- Migration Job — виконання міграцій Django.

PostgreSQL використовує тимчасове сховище emptyDir.
Конфігурація призначена для навчального середовища, а не production.

## 6. Зовнішній доступ

```bash
LB_HOST=$(kubectl get service django-app \
  -n lesson-7 \
  -o jsonpath='{.status.loadBalancer.ingress[0].hostname}')

helm upgrade django-app charts/django-app \
  --namespace lesson-7 \
  --reuse-values \
  --set-string "config.DJANGO_ALLOWED_HOSTS=localhost\,127.0.0.1\,django-app\,$LB_HOST" \
  --wait --wait-for-jobs --timeout 10m

curl -I "http://$LB_HOST"
```

## 7. Тестування

```bash
kubectl get all -n lesson-7
kubectl get configmap -n lesson-7
kubectl top pods -n lesson-7
kubectl get hpa -n lesson-7
```

Результати тестування:

- EKS-кластер успішно створений.
- Обидва робочі вузли мають статус Ready.
- Docker-образ із тегом 1.0 завантажений до ECR.
- Django доступний через LoadBalancer (HTTP 200 OK).
- Підключення до PostgreSQL працює.
- ConfigMap успішно використовується застосунком.
- HPA збільшив кількість реплік із 2 до 4 та 6
  під час тестування HTTP-навантаження.

Скриншоти результатів збережені в директорії `screenshots/`.

## 8. Видалення інфраструктури

Спочатку я видалила Kubernetes-ресурси та LoadBalancer:

```bash
helm uninstall django-app -n lesson-7 --wait --timeout 10m
kubectl delete namespace lesson-7
helm uninstall metrics-server -n kube-system
```

Після підтвердження видалення LoadBalancer перенесла Terraform State
до локального backend, оскільки S3 та DynamoDB також будуть видалені:

```bash
mv backend.tf backend.tf.disabled
terraform init -migrate-state
terraform plan -destroy
terraform destroy

mv backend.tf.disabled backend.tf
```

Після завершення тестування всі 31 керований Terraform ресурс
успішно видалено для уникнення додаткових витрат AWS поза кредитами.

## 9. Безпека

Terraform State, файли з обліковими даними, паролі та токени
не зберігаю в GitHub.
