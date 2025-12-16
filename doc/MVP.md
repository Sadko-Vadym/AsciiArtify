# MVP: AsciiArtify Application Deployment

## Вступ

Цей документ описує розгортання MVP (Minimum Viable Product) для стартапу AsciiArtify - застосунку для перетворення зображень у ASCII-art за допомогою Machine Learning. Розгортання виконується за допомогою GitOps підходу з використанням ArgoCD на локальному Kubernetes кластері k3d.

### Архітектура рішення

```
┌─────────────────────────────────────────────────────────────┐
│                         Developer                            │
│                    (Push to Git Repo)                        │
└────────────────────────┬────────────────────────────────────┘
                         │
                         ▼
┌─────────────────────────────────────────────────────────────┐
│                   GitHub Repository                          │
│         https://github.com/den-vasyliev/go-demo-app         │
└────────────────────────┬────────────────────────────────────┘
                         │
                         │ (Auto-sync)
                         ▼
┌─────────────────────────────────────────────────────────────┐
│                        ArgoCD                                │
│              (Monitors & Synchronizes)                       │
└────────────────────────┬────────────────────────────────────┘
                         │
                         ▼
┌─────────────────────────────────────────────────────────────┐
│                   Kubernetes Cluster (k3d)                   │
│                                                              │
│  ┌──────────────┐  ┌──────────────┐  ┌──────────────┐     │
│  │   Pod 1      │  │   Pod 2      │  │   Pod 3      │     │
│  │ go-demo-app  │  │ go-demo-app  │  │ go-demo-app  │     │
│  └──────────────┘  └──────────────┘  └──────────────┘     │
│                                                              │
│  ┌────────────────────────────────────────────────────┐    │
│  │              Service (LoadBalancer)                 │    │
│  └────────────────────────────────────────────────────┘    │
└────────────────────────┬────────────────────────────────────┘
                         │
                         ▼
                    User Browser
              http://localhost:8080
```

---

## Передумови

Перед початком переконайтеся, що у вас:

1. ✅ Встановлено k3d та kubectl
2. ✅ Розгорнуто ArgoCD (див. `doc/POC.md`)
3. ✅ ArgoCD доступний через https://localhost:8080
4. ✅ Є доступ до ArgoCD UI з credentials

Якщо ArgoCD ще не встановлено:

```bash
# Linux/macOS
cd demo
./argocd-setup.sh

# Windows PowerShell
cd demo
.\argocd-setup.ps1
```

---

## Крок 1: Підготовка ArgoCD

### Перевірка статусу ArgoCD

```bash
# Перевірка, чи працює ArgoCD
kubectl get pods -n argocd

# Перевірка сервісів
kubectl get svc -n argocd

# Якщо потрібно, запустіть port-forward
kubectl port-forward svc/argocd-server -n argocd 8080:443
```

### Вхід до ArgoCD UI

1. Відкрийте браузер: **https://localhost:8080**
2. Введіть credentials:
   - Username: `admin`
   - Password: (з файлу `argocd-credentials.txt` або отримайте командою нижче)

```bash
# Отримання пароля
kubectl -n argocd get secret argocd-initial-admin-secret -o jsonpath="{.data.password}" | base64 -d; echo
```

---

## Крок 2: Створення застосунку в ArgoCD

### Варіант 1: Через ArgoCD UI (Рекомендовано для першого разу)

1. **Відкрийте ArgoCD UI** та натисніть **"+ NEW APP"**

2. **Заповніть форму GENERAL:**
   - **Application Name:** `asciiartify`
   - **Project Name:** `default`
   - **Sync Policy:** `Automatic` (для автоматичної синхронізації)
   - ✅ **PRUNE RESOURCES** (видалення застарілих ресурсів)
   - ✅ **SELF HEAL** (автоматичне відновлення)

3. **Заповніть форму SOURCE:**
   - **Repository URL:** `https://github.com/den-vasyliev/go-demo-app`
   - **Revision:** `HEAD` (або `main`)
   - **Path:** `helm` (шлях до Helm chart)

4. **Заповніть форму DESTINATION:**
   - **Cluster URL:** `https://kubernetes.default.svc`
   - **Namespace:** `demo` (або `default`)

5. **HELM параметри (опціонально):**
   - Можна залишити за замовчуванням або налаштувати:
     - `image.tag` - версія образу
     - `replicaCount` - кількість реплік
     - `service.type` - тип сервісу

6. Натисніть **"CREATE"**

### Варіант 2: Через ArgoCD CLI

```bash
# Встановіть ArgoCD CLI (якщо ще не встановлено)
# Windows: завантажте з https://github.com/argoproj/argo-cd/releases
# Linux/macOS: див. doc/POC.md

# Вхід до ArgoCD
argocd login localhost:8080 --username admin --password <your-password> --insecure

# Створення namespace
kubectl create namespace demo

# Створення застосунку
argocd app create asciiartify \
  --repo https://github.com/den-vasyliev/go-demo-app \
  --path helm \
  --dest-server https://kubernetes.default.svc \
  --dest-namespace demo \
  --sync-policy automated \
  --auto-prune \
  --self-heal
```

### Варіант 3: Через Kubernetes маніфест (GitOps підхід)

Створіть файл `argocd-application.yaml`:

```yaml
apiVersion: argoproj.io/v1alpha1
kind: Application
metadata:
  name: asciiartify
  namespace: argocd
spec:
  project: default
  
  source:
    repoURL: https://github.com/den-vasyliev/go-demo-app
    targetRevision: HEAD
    path: helm
    helm:
      valueFiles:
        - values.yaml
  
  destination:
    server: https://kubernetes.default.svc
    namespace: demo
  
  syncPolicy:
    automated:
      prune: true
      selfHeal: true
      allowEmpty: false
    syncOptions:
      - CreateNamespace=true
    retry:
      limit: 5
      backoff:
        duration: 5s
        factor: 2
        maxDuration: 3m
```

Застосуйте маніфест:

```bash
kubectl apply -f argocd-application.yaml
```

---

## Крок 3: Синхронізація застосунку

### Автоматична синхронізація

Якщо ви обрали `Automatic` sync policy, ArgoCD автоматично:
- Відслідковує зміни в Git репозиторії
- Синхронізує стан кластеру з Git
- Розгортає нові версії застосунку

### Ручна синхронізація

Якщо потрібно синхронізувати вручну:

**Через UI:**
1. Відкрийте застосунок `asciiartify` в ArgoCD UI
2. Натисніть **"SYNC"**
3. Виберіть ресурси для синхронізації
4. Натисніть **"SYNCHRONIZE"**

**Через CLI:**
```bash
argocd app sync asciiartify
```

---

## Крок 4: Перевірка розгортання

### Моніторинг в ArgoCD UI

1. Відкрийте застосунок `asciiartify` в ArgoCD UI
2. Ви побачите візуалізацію всіх ресурсів:
   - 🟢 **Зелений** - ресурс синхронізований та здоровий
   - 🟡 **Жовтий** - ресурс в процесі синхронізації
   - 🔴 **Червоний** - помилка

### Перевірка через kubectl

```bash
# Створення namespace (якщо не створено автоматично)
kubectl create namespace demo

# Перевірка подів
kubectl get pods -n demo

# Очікуваний вивід:
# NAME                           READY   STATUS    RESTARTS   AGE
# asciiartify-xxxxxxxxxx-xxxxx   1/1     Running   0          2m

# Перевірка сервісів
kubectl get svc -n demo

# Перевірка deployment
kubectl get deployment -n demo

# Детальна інформація
kubectl describe deployment -n demo
```

### Перевірка логів

```bash
# Логи застосунку
kubectl logs -n demo -l app=asciiartify --tail=50

# Логи в реальному часі
kubectl logs -n demo -l app=asciiartify -f
```

---

## Крок 5: Доступ до застосунку

### Налаштування доступу

Застосунок `go-demo-app` працює на порту 8080. Для доступу використайте один з варіантів:

#### Варіант 1: Port Forward

```bash
# Проброс порту
kubectl port-forward -n demo svc/ambassador 8088:80

# Відкрийте в браузері
# http://localhost:8088
```

#### Варіант 2: NodePort (якщо налаштовано)

```bash
# Отримання NodePort
kubectl get svc -n demo

# Доступ через NodePort
# http://localhost:<nodeport>
```

#### Варіант 3: Через k3d LoadBalancer

Якщо кластер створено з прокинутими портами:

```bash
# Перевірка сервісу
kubectl get svc -n demo

# Доступ через localhost на налаштованому порті
# http://localhost:8080 (якщо порт прокинуто при створенні кластеру)
```

---

## Крок 6: Тестування функціоналу

### Основні функції go-demo-app

Застосунок надає REST API для роботи з даними:

```bash
# Перевірка здоров'я застосунку
curl http://localhost:8088/

# API ендпоінти (залежно від застосунку)
curl http://localhost:8088/api/
```

### Веб-інтерфейс

Відкрийте в браузері: **http://localhost:8088**

Ви побачите інтерфейс застосунку go-demo-app.

---

## Крок 7: Демонстрація автоматичної синхронізації

### Сценарій 1: Зміна кількості реплік

1. **Змініть кількість реплік вручну в Kubernetes:**

```bash
# Збільшення кількості реплік
kubectl scale deployment -n demo asciiartify --replicas=3

# Перевірка
kubectl get pods -n demo
```

2. **Спостерігайте за ArgoCD UI:**
   - Застосунок стане **"OutOfSync"** (жовтий)
   - Через кілька секунд (self-heal) ArgoCD автоматично відновить стан з Git
   - Кількість реплік повернеться до значення з Git

### Сценарій 2: Оновлення через Git (симуляція)

Оскільки ми використовуємо зовнішній репозиторій, симулюємо зміну:

1. **Створіть fork репозиторію** `https://github.com/den-vasyliev/go-demo-app`

2. **Змініть ArgoCD application на ваш fork:**

```bash
argocd app set asciiartify --repo https://github.com/<your-username>/go-demo-app
```

3. **Внесіть зміни в `helm/values.yaml`:**
   - Змініть `replicaCount: 2` на `replicaCount: 3`
   - Або змініть `image.tag` на іншу версію

4. **Закомітьте та запуште зміни:**

```bash
git add helm/values.yaml
git commit -m "Update replica count to 3"
git push origin main
```

5. **Спостерігайте за ArgoCD:**
   - ArgoCD автоматично виявить зміни (протягом 3 хвилин за замовчуванням)
   - Почне синхронізацію
   - Розгорне нову конфігурацію

### Сценарій 3: Ручна синхронізація з оновленням

```bash
# Примусова синхронізація
argocd app sync asciiartify --force

# Або через UI: SYNC → SYNCHRONIZE
```

---

## Демонстрація роботи

### Відео 1: Розгортання застосунку

**Покрокова демонстрація:**

1. Вхід до ArgoCD UI
2. Створення нового застосунку
3. Налаштування параметрів
4. Синхронізація
5. Перевірка статусу в UI
6. Доступ до застосунку

### Відео 2: Автоматична синхронізація

**Демонстрація GitOps workflow:**

1. Поточний стан застосунку в ArgoCD
2. Ручна зміна в Kubernetes (kubectl scale)
3. ArgoCD виявляє розбіжність (OutOfSync)
4. Self-heal автоматично відновлює стан
5. Застосунок повертається до стану з Git

**Альтернативна демонстрація:**

1. Зміна в Git репозиторії (values.yaml)
2. ArgoCD автоматично виявляє зміни
3. Автоматична синхронізація
4. Оновлення застосунку в кластері
5. Перевірка нового стану

---

## Автоматизований скрипт розгортання

Для швидкого розгортання MVP створено автоматизований скрипт:

### Linux/macOS: `demo/mvp-deploy.sh`

```bash
#!/bin/bash
# mvp-deploy.sh - Deploy AsciiArtify MVP

set -e

NAMESPACE="demo"
APP_NAME="asciiartify"
REPO_URL="https://github.com/den-vasyliev/go-demo-app"

echo "=== Deploying AsciiArtify MVP ==="
echo ""

# Check ArgoCD is running
echo "Checking ArgoCD status..."
kubectl get pods -n argocd

# Create namespace
echo "Creating namespace..."
kubectl create namespace $NAMESPACE --dry-run=client -o yaml | kubectl apply -f -

# Create ArgoCD application
echo "Creating ArgoCD application..."
argocd app create $APP_NAME \
  --repo $REPO_URL \
  --path helm \
  --dest-server https://kubernetes.default.svc \
  --dest-namespace $NAMESPACE \
  --sync-policy automated \
  --auto-prune \
  --self-heal \
  --upsert

# Wait for sync
echo "Waiting for synchronization..."
argocd app wait $APP_NAME --timeout 300

# Get application status
echo "Application status:"
argocd app get $APP_NAME

# Get pods
echo "Pods in namespace $NAMESPACE:"
kubectl get pods -n $NAMESPACE

# Setup port forward
echo ""
echo "Setting up port forward..."
echo "Application will be available at: http://localhost:8088"
kubectl port-forward -n $NAMESPACE svc/ambassador 8088:80
```

### Windows PowerShell: `demo/mvp-deploy.ps1`

```powershell
# mvp-deploy.ps1 - Deploy AsciiArtify MVP

$NAMESPACE = "demo"
$APP_NAME = "asciiartify"
$REPO_URL = "https://github.com/den-vasyliev/go-demo-app"

Write-Host "=== Deploying AsciiArtify MVP ===" -ForegroundColor Cyan
Write-Host ""

# Check ArgoCD is running
Write-Host "Checking ArgoCD status..." -ForegroundColor Cyan
kubectl get pods -n argocd

# Create namespace
Write-Host "Creating namespace..." -ForegroundColor Cyan
kubectl create namespace $NAMESPACE --dry-run=client -o yaml | kubectl apply -f -

# Create ArgoCD application
Write-Host "Creating ArgoCD application..." -ForegroundColor Cyan
argocd app create $APP_NAME `
  --repo $REPO_URL `
  --path helm `
  --dest-server https://kubernetes.default.svc `
  --dest-namespace $NAMESPACE `
  --sync-policy automated `
  --auto-prune `
  --self-heal `
  --upsert

# Wait for sync
Write-Host "Waiting for synchronization..." -ForegroundColor Yellow
argocd app wait $APP_NAME --timeout 300

# Get application status
Write-Host "Application status:" -ForegroundColor Cyan
argocd app get $APP_NAME

# Get pods
Write-Host "Pods in namespace $NAMESPACE:" -ForegroundColor Cyan
kubectl get pods -n $NAMESPACE

# Setup port forward
Write-Host ""
Write-Host "Setting up port forward..." -ForegroundColor Cyan
Write-Host "Application will be available at: http://localhost:8088" -ForegroundColor Green
kubectl port-forward -n $NAMESPACE svc/ambassador 8088:80
```

---

## Корисні команди

### Керування застосунком в ArgoCD

```bash
# Список застосунків
argocd app list

# Статус застосунку
argocd app get asciiartify

# Синхронізація
argocd app sync asciiartify

# Видалення застосунку
argocd app delete asciiartify

# Історія синхронізацій
argocd app history asciiartify

# Відкочування до попередньої версії
argocd app rollback asciiartify <revision-id>
```

### Моніторинг

```bash
# Статус всіх ресурсів
kubectl get all -n demo

# Логи застосунку
kubectl logs -n demo -l app=asciiartify --tail=100 -f

# Події в namespace
kubectl get events -n demo --sort-by='.lastTimestamp'

# Опис deployment
kubectl describe deployment -n demo

# Топ споживання ресурсів
kubectl top pods -n demo
```

### Налагодження

```bash
# Перевірка конфігурації
kubectl get configmap -n demo

# Перевірка secrets
kubectl get secrets -n demo

# Exec в под
kubectl exec -it -n demo <pod-name> -- /bin/sh

# Перевірка сервісів
kubectl get svc -n demo -o wide

# Перевірка endpoints
kubectl get endpoints -n demo
```

---

## Troubleshooting

### Проблема: Застосунок не синхронізується

**Рішення:**

```bash
# Перевірка статусу
argocd app get asciiartify

# Примусова синхронізація
argocd app sync asciiartify --force

# Перевірка логів ArgoCD
kubectl logs -n argocd -l app.kubernetes.io/name=argocd-application-controller
```

### Проблема: Поди не запускаються

**Рішення:**

```bash
# Перевірка статусу подів
kubectl get pods -n demo

# Перевірка подій
kubectl describe pod -n demo <pod-name>

# Перевірка логів
kubectl logs -n demo <pod-name>

# Перевірка ресурсів
kubectl top nodes
```

### Проблема: Не можу отримати доступ до застосунку

**Рішення:**

```bash
# Перевірка сервісу
kubectl get svc -n demo

# Перевірка endpoints
kubectl get endpoints -n demo

# Спробуйте інший порт
kubectl port-forward -n demo svc/ambassador 9090:80
```

### Проблема: ArgoCD показує OutOfSync

**Рішення:**

1. Це нормально, якщо є зміни в Git
2. Перевірте, чи увімкнено auto-sync
3. Синхронізуйте вручну, якщо потрібно
4. Перевірте self-heal налаштування

---

## Очищення ресурсів

### Видалення застосунку з ArgoCD

```bash
# Через CLI
argocd app delete asciiartify

# Або через UI: Application → DELETE
```

### Видалення namespace

```bash
kubectl delete namespace demo
```

### Повне очищення кластеру

```bash
# Linux/macOS
./demo/argocd-cleanup.sh

# Windows
.\demo\argocd-cleanup.ps1
```

---

## Висновки

### Результати MVP

✅ **Успішно реалізовано:**

1. **GitOps workflow** з ArgoCD
   - Автоматичне відслідковування Git репозиторію
   - Автоматична синхронізація змін
   - Self-healing при ручних змінах

2. **Розгортання go-demo-app**
   - Застосунок успішно розгорнуто в Kubernetes
   - Налаштовано доступ до веб-інтерфейсу
   - Працює моніторинг та логування

3. **Автоматизація**
   - Створено скрипти для швидкого розгортання
   - Документовано всі кроки
   - Готові інструкції для команди

### Переваги GitOps підходу

1. **Декларативність** - весь стан інфраструктури в Git
2. **Версіонування** - історія всіх змін
3. **Відкочування** - легке повернення до попередніх версій
4. **Автоматизація** - мінімум ручних операцій
5. **Прозорість** - всі зміни видимі в Git

### Готовність до production

Для переходу на production рекомендується:

1. **Використати managed Kubernetes** (GKE, EKS, AKS)
2. **Налаштувати CI/CD pipeline** для автоматичної збірки образів
3. **Додати моніторинг** (Prometheus, Grafana)
4. **Налаштувати логування** (ELK, Loki)
5. **Додати secrets management** (Sealed Secrets, External Secrets)
6. **Налаштувати backup** та disaster recovery
7. **Додати security scanning** (Trivy, Falco)

### Наступні кроки

1. **Інтеграція з CI/CD**
   - GitHub Actions для автоматичної збірки
   - Автоматичне оновлення image tags в Git

2. **Розширення функціоналу**
   - Додавання ML моделі для ASCII-art
   - Інтеграція з базою даних
   - API для роботи з зображеннями

3. **Масштабування**
   - Horizontal Pod Autoscaler
   - Cluster Autoscaler
   - Load balancing

4. **Безпека**
   - RBAC для команди
   - Network Policies
   - Pod Security Policies

---

## Додаткові ресурси

- [ArgoCD Best Practices](https://argo-cd.readthedocs.io/en/stable/user-guide/best_practices/)
- [GitOps Principles](https://www.gitops.tech/)
- [Kubernetes Documentation](https://kubernetes.io/docs/)
- [Helm Documentation](https://helm.sh/docs/)
- [go-demo-app Repository](https://github.com/den-vasyliev/go-demo-app)

---

## Контрольний список для команди

- [ ] ArgoCD встановлено та працює
- [ ] Створено застосунок `asciiartify` в ArgoCD
- [ ] Налаштовано автоматичну синхронізацію
- [ ] Застосунок успішно розгорнуто
- [ ] Доступ до веб-інтерфейсу працює
- [ ] Протестовано self-healing
- [ ] Протестовано автоматичну синхронізацію з Git
- [ ] Задокументовано всі кроки
- [ ] Створено демо-відео

---

*Документ підготовлено для стартапу AsciiArtify*  
*MVP успішно розгорнуто та готовий до тестування*  
*GitOps workflow налаштовано та працює*
