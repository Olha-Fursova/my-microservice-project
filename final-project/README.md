# Final Project — DevOps Infrastructure on AWS

**Автор:** Ольга Фурсова  
**Навчальний заклад:** GoIT Neoversity  
**Дисципліна:** DevOps  
**AWS Region:** eu-north-1 (Stockholm)

## 1. Мета проєкту

Метою фінального проєкту є створення автоматизованої
DevOps-інфраструктури на платформі AWS із використанням
Terraform, Kubernetes, Jenkins, Argo CD, Helm, Amazon RDS,
Prometheus та Grafana.

Проєкт демонструє повний цикл CI/CD: від внесення змін
у вихідний код Django до автоматичного розгортання
нової версії застосунку в Kubernetes.

Щоб наглядно побачити процесс виконання та результати кожного етапу, у проєкті доступна папка screenshots в корені проєкту, де розміщені усі приклади.

## 2. Технології

| Технологія | Призначення |
|---|---|
| Terraform | Infrastructure as Code |
| Amazon S3 | Зберігання Terraform State |
| DynamoDB | Блокування Terraform State |
| Amazon VPC | Мережева інфраструктура |
| Amazon EKS | Kubernetes-кластер |
| Amazon ECR | Реєстр Docker-образів |
| Amazon RDS | PostgreSQL Database |
| AWS Secrets Manager | Зберігання облікових даних RDS |
| IAM / IRSA | Керування доступом |
| EBS CSI Driver | Постійне сховище Jenkins |
| Docker | Контейнеризація застосунку |
| Helm | Пакування Kubernetes-застосунків |
| Jenkins | Continuous Integration |
| Kaniko | Збірка Docker-образів |
| Argo CD | Continuous Delivery / GitOps |
| Prometheus | Збирання метрик |
| Grafana | Візуалізація метрик |
| Metrics Server | Метрики Kubernetes для HPA |
| HPA | Автоматичне масштабування |
| Django | Вебзастосунок |

## 3. Архітектура CI/CD

```mermaid
flowchart TD
    Developer[Developer] --> GitHub[GitHub Source Repository]
    GitHub --> Jenkins[Jenkins Pipeline]
    Jenkins --> Kaniko[Kaniko Build]
    Kaniko --> ECR[Amazon ECR]
    Jenkins --> GitOps[GitHub GitOps Repository]
    GitOps --> ArgoCD[Argo CD]
    ArgoCD --> Django[Django Pods on EKS]
    ECR --> Django
    Django --> RDS[Amazon RDS PostgreSQL]
    Secrets[AWS Secrets Manager] -. Provisioning .-> KSecret[Kubernetes Secret]
    KSecret --> Django
    Django --> HPA[Horizontal Pod Autoscaler]
    Metrics[Metrics Server] --> HPA
    EKS[Amazon EKS] --> Prometheus
    Prometheus --> Grafana
```

Jenkins відстежує зміни у вихідному GitHub-репозиторії,
збирає Docker-образ за допомогою Kaniko, завантажує його
до Amazon ECR та оновлює тег образу в GitOps-репозиторії.

Argo CD автоматично синхронізує Helm chart із Kubernetes.

## 4. Структура проєкту

```text
final-project/
├── main.tf
├── backend.tf
├── outputs.tf
├── Jenkinsfile
├── README.md
├── modules/
│   ├── s3-backend/
│   ├── vpc/
│   ├── ecr/
│   ├── eks/
│   ├── rds/
│   ├── jenkins/
│   ├── argo_cd/
│   └── monitoring/
├── charts/
│   └── django-app/
├── django/
│   ├── Dockerfile
│   ├── requirements.txt
│   ├── manage.py
│   ├── config/
│   └── core/
└── screenshots/
```

## 5. Конфігурація AWS

| Компонент | Конфігурація |
|---|---|
| Region | eu-north-1 |
| VPC CIDR | 10.0.0.0/16 |
| Availability Zones | 3 |
| Public Subnets | 3 |
| Private Subnets | 3 |
| NAT Gateway | 1 |
| EKS | Kubernetes 1.35 |
| Worker Nodes | 2 × m7i-flex.large |
| RDS Engine | PostgreSQL 16.16 |
| RDS Instance | db.t4g.micro |
| RDS Storage | 20 GB |
| Django replicas | 2–6 |
| HPA CPU target | 70% |

## 6. Безпека

У межах проєкту реалізовані такі механізми безпеки:

- Worker Nodes розташовані в приватних підмережах.
- RDS розміщена в приватних підмережах.
- Публічний доступ до RDS вимкнений.
- Шифрування сховища RDS увімкнене.
- Security Group бази даних обмежує доступ до PostgreSQL.
- Підключення Django до PostgreSQL використовує SSL.
- Пароль RDS генерується та зберігається в AWS Secrets Manager.
- Django отримує облікові дані через Kubernetes Secret.
- Jenkins використовує IAM Role через IRSA для доступу до ECR.
- GitHub Token зберігається у Jenkins Credentials.
- ECR використовує перевірку образів під час завантаження.
- Сервіси доступні через локальний Kubernetes port-forward.
- Terraform State зберігається в S3 із версіонуванням.
- DynamoDB використовується для блокування State.

Паролі, токени та Terraform State не додаються до GitHub.

## 7. Передумови для розгортання

Необхідно встановити:

- Git
- AWS CLI
- Terraform
- kubectl
- Helm
- Docker
- Python 3

Також потрібен AWS-акаунт із відповідними дозволами
та GitHub Personal Access Token із правом запису
до GitOps-репозиторію. Я використовувала власний Free Tier account на AWS.

Авторизація AWS:

```bash
aws login
export AWS_PROFILE=default
aws sts get-caller-identity
```

## 8. Розгортання інфраструктури

Клонування основного репозиторію:

```bash
git clone -b final-project \
  https://github.com/Olha-Fursova/my-microservice-project.git

cd my-microservice-project/final-project
```

Під час першого запуску S3 backend ще не існує,
тому його необхідно створити окремо.

### 8.1. Створення backend

```bash
mv backend.tf backend.tf.disabled

terraform init

terraform apply -target=module.s3_backend
```

### 8.2. Міграція State до S3

```bash
mv backend.tf.disabled backend.tf

terraform init -migrate-state
```

Підтвердити перенесення State.

### 8.3. Створення основної інфраструктури

```bash
terraform fmt -recursive
terraform validate

terraform plan -var="deploy_applications=false"

terraform apply -var="deploy_applications=false"
```

Argo CD Application на цьому етапі вимкнений,
оскільки спочатку необхідно підготувати облікові
дані бази даних і Docker-образ застосунку.

### 8.4. Підключення до EKS

```bash
aws eks update-kubeconfig \
  --region eu-north-1 \
  --name final-project-eks

kubectl get nodes -o wide
helm list -A
```

## 9. Підготовка Django та RDS

Отримання адреси бази даних:

```bash
RDS_ENDPOINT=$(terraform output -raw database_endpoint)
```

У GitOps-репозиторії використовується гілка
final-project та Helm chart charts/django-app.

Потрібно оновити POSTGRES_HOST у файлі
charts/django-app/values.yaml відповідно до отриманого
RDS endpoint та опублікувати зміни в GitHub.

Внутрішній PostgreSQL-контейнер вимкнено:

```yaml
postgresql:
  enabled: false
```

Створення Kubernetes namespace:

```bash
kubectl create namespace final-project
```

Створення Kubernetes Secret без виведення паролів:

```bash
RDS_SECRET_ARN=$(terraform output -raw database_secret_arn)

set -o pipefail

aws secretsmanager get-secret-value \
  --region eu-north-1 \
  --secret-id "$RDS_SECRET_ARN" \
  --query SecretString \
  --output text | python3 -c '
import json, sys, secrets

s = json.load(sys.stdin)

print(json.dumps({
    "apiVersion": "v1",
    "kind": "Secret",
    "metadata": {
        "name": "django-app-secrets",
        "namespace": "final-project"
    },
    "type": "Opaque",
    "stringData": {
        "POSTGRES_PASSWORD": s["password"],
        "DJANGO_SECRET_KEY": secrets.token_hex(32)
    }
}))
' | kubectl create -f -
```

## 10. Jenkins CI Pipeline

Відкрити Jenkins:

```bash
kubectl port-forward svc/jenkins 8080:8080 -n jenkins
```

URL: http://localhost:8080

Отримання пароля:

```bash
kubectl get secret jenkins -n jenkins \
  -o jsonpath='{.data.jenkins-admin-password}' | base64 -d
```

Створити Jenkins Credentials:

- Kind: Username with password
- Username: GitHub username
- Password: GitHub Personal Access Token
- ID: gitops-github

Створити Pipeline Job:

| Параметр | Значення |
|---|---|
| Name | final-project-django |
| Definition | Pipeline script from SCM |
| SCM | Git |
| Repository URL | https://github.com/Olha-Fursova/my-microservice-project.git |
| Branch | */final-project |
| Script Path | final-project/Jenkinsfile |

Pipeline складається з трьох основних етапів:

1. Checkout вихідного коду.
2. Build and Push to ECR.
3. Update GitOps repository.

Для перевірки першого запуску використовується
Build Now. Наступні збірки запускаються автоматично
через SCM polling.

Docker-образи отримують унікальні теги,
що містять номер збірки та скорочений Git commit hash.

## 11. Argo CD та Continuous Delivery

Після успішної збірки Jenkins:

```bash
terraform apply -var="deploy_applications=true"
```

Доступ до Argo CD:

```bash
kubectl port-forward svc/argocd-server 8081:443 -n argocd
```

URL: https://localhost:8081

Отримання пароля:

```bash
kubectl -n argocd get secret argocd-initial-admin-secret \
  -o jsonpath='{.data.password}' | base64 -d
```

Argo CD відстежує:

- Repository: my-microservice-gitops
- Branch: final-project
- Path: charts/django-app
- Namespace: final-project

Автоматична синхронізація виконується без ручного
запуску після оновлення GitOps-репозиторію.

Перевірка:

```bash
kubectl get applications -n argocd
kubectl get pods -n final-project
kubectl get all -n final-project
```

Очікувані статуси Argo CD:

- Synced
- Healthy

## 12. Django Application

Доступ до вебзастосунку:

```bash
kubectl port-forward svc/django-app 8002:80 -n final-project
```

URL: http://localhost:8002

Застосунок демонструє підключення до Amazon RDS
PostgreSQL та збереження лічильника відвідувань.

Міграції бази даних виконуються через Kubernetes Job.

## 13. Моніторинг

Prometheus та Grafana встановлюються через Helm chart
kube-prometheus-stack у namespace monitoring.

### Prometheus

```bash
kubectl port-forward \
  svc/monitoring-prometheus 9090:9090 -n monitoring
```

URL: http://localhost:9090

Приклад PromQL-запиту:

```promql
sum(rate(container_cpu_usage_seconds_total{
  namespace="final-project",
  container="django"
}[5m]))
```

### Grafana

```bash
kubectl port-forward svc/grafana 3000:80 -n monitoring
```

URL: http://localhost:3000

Отримання пароля:

```bash
kubectl -n monitoring get secret grafana \
  -o jsonpath='{.data.admin-password}' | base64 -d
```

Для аналізу використовується Kubernetes Dashboard
Compute Resources / Namespace (Pods).

Відстежуються:

- CPU Usage
- Memory Usage
- Стан Kubernetes Pods
- Стан Worker Nodes

## 14. Автоматичне масштабування

HPA налаштований із такими параметрами:

```yaml
autoscaling:
  enabled: true
  minReplicas: 2
  maxReplicas: 6
  targetCPUUtilizationPercentage: 70
```

Перевірка HPA:

```bash
kubectl get hpa -n final-project
kubectl top pods -n final-project
```

Для тестування створюється тимчасовий Load Generator:

```bash
kubectl run load-generator \
  --namespace final-project \
  --image=busybox:1.36 \
  --restart=Never \
  --overrides='{"spec":{"activeDeadlineSeconds":240}}' \
  --command -- sh -c 'for i in 1 2 3 4 5 6 7 8; do (while true; do wget -q -O /dev/null http://django-app/ || sleep 1; done) & done; wait'
```

Спостереження за масштабуванням:

```bash
kubectl get hpa -n final-project -w
```

Результати проведеного тестування:

| Етап | CPU utilization | Репліки |
|---|---|---|
| До навантаження | 5% | 2 |
| Зростання навантаження | 151% | 2 |
| Масштабування | 184% | 4 |
| Максимальне масштабування | 183% | 6 |
| Після видалення навантаження | 5% | 6 |

CPU utilization вимірюється відносно налаштованих
CPU requests, а не відносно загальної потужності вузла.

HPA успішно збільшив кількість реплік із 2 до 6.
Після завершення навантаження передбачене поступове
зменшення кількості реплік після періоду стабілізації.

Завершення тесту:

```bash
kubectl delete pod load-generator \
  -n final-project --ignore-not-found
```

## 15. Результати перевірки

У межах фінального проєкту:

- Створено 3 ресурси Terraform backend.
- Успішно розгорнуто 46 основних ресурсів Terraform.
- Створено EKS із двома Worker Nodes.
- Розгорнуто приватну зашифровану RDS PostgreSQL.
- Встановлено Jenkins, Argo CD, Prometheus та Grafana.
- Протестовано збірку Docker-образів через Kaniko.
- Підтверджено публікацію образів до Amazon ECR.
- Підтверджено автоматичне оновлення GitOps-репозиторію.
- Розгорнуто Django через Argo CD.
- Перевірено підключення Django до RDS.
- Продемонстровано автоматичний CI/CD після зміни коду.
- Перевірено метрики в Prometheus та Grafana.
- Протестовано HPA зі збільшенням реплік із 2 до 6.

Скріншоти результатів розміщені в директорії screenshots.

## 16. Видалення інфраструктури

Після завершення тестування інфраструктуру необхідно
видалити для запобігання додатковим витратам AWS.

Спочатку видаляється Argo CD Application:

```bash
terraform apply -var="deploy_applications=false"
```

Далі видаляються Kubernetes-компоненти, поки EKS
ще доступний:

```bash
kubectl delete namespace final-project

terraform destroy \
  -target=module.jenkins \
  -target=module.argo_cd \
  -target=module.monitoring \
  -var="deploy_applications=false"
```

Перевірка Helm-релізів та persistent volumes:

```bash
helm list -A
kubectl get pv
```

Під час фактичного видалення monitoring виник timeout.
Залишкові Kubernetes-ресурси Prometheus були видалені,
а Terraform State синхронізовано через refresh-only.

Перед видаленням S3 та DynamoDB потрібно перенести
Terraform State у локальний backend.

Створення резервної копії:

```bash
STATE_BACKUP_DIR=$(mktemp -d "$HOME/final-project-state-backup.XXXXXX")

terraform state pull > "$STATE_BACKUP_DIR/remote.tfstate"

for f in terraform.tfstate terraform.tfstate.backup; do
  if [ -f "$f" ]; then
    mv "$f" "$STATE_BACKUP_DIR/"
  fi
done
```

Міграція State:

```bash
mv backend.tf backend.tf.disabled

terraform init -migrate-state
```

Повне видалення:

```bash
terraform plan -destroy -var="deploy_applications=false"

terraform destroy -var="deploy_applications=false"
```

Перевірка:

```bash
terraform state list
terraform state list | wc -l
```

Після видалення результатом має бути 0.

Відновлення конфігурації проєкту:

```bash
mv backend.tf.disabled backend.tf
```

Видалення основних AWS-ресурсів додатково перевірено
за допомогою AWS CLI.

Резервні копії Terraform State не публікуються в Git.

## 17. Обмеження та можливості вдосконалення

Проєкт реалізовано як навчальне середовище з обмеженим
часом роботи та оптимізованим використанням ресурсів.

Для production-середовища варто додатково реалізувати:

- Окремого користувача RDS із мінімальними правами.
- Автоматичну синхронізацію та ротацію секретів.
- Перевірку TLS-сертифіката RDS через verify-full.
- Production WSGI/ASGI server замість Django runserver.
- Multi-AZ RDS та розширені політики резервного копіювання.
- Постійне сховище метрик та довший retention.
- Alertmanager та сповіщення про інциденти.
- Резервування NAT Gateway між Availability Zones.
- Окреме керування життєвим циклом Terraform backend.
- Доступ через Ingress із TLS за потреби.
- Автоматизовані тести застосунку в CI Pipeline.

## 18. Репозиторії

Основний репозиторій:

https://github.com/Olha-Fursova/my-microservice-project/tree/final-project/final-project

GitOps-репозиторій:

https://github.com/Olha-Fursova/my-microservice-gitops/tree/final-project

## 19. Висновок

У межах фінального проєкту створено та протестовано
комплексну DevOps-інфраструктуру на AWS.

Реалізовано Infrastructure as Code, контейнеризацію,
CI/CD, GitOps, підключення до керованої бази даних,
моніторинг та автоматичне масштабування Kubernetes.

Практичне тестування підтвердило працездатність
інтеграції основних компонентів системи.

Після завершення демонстрації створені AWS-ресурси
було видалено для запобігання непередбаченим витратам.
