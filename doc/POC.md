# Proof of Concept: ArgoCD on k3d

## Вступ

Цей документ описує процес розгортання GitOps-системи ArgoCD на локальному Kubernetes кластері, створеному за допомогою k3d. ArgoCD — це декларативний інструмент для безперервної доставки (Continuous Delivery) для Kubernetes, який дозволяє автоматизувати розгортання застосунків з Git репозиторіїв.

### Що таке ArgoCD?

**ArgoCD** — це GitOps-інструмент для Kubernetes, який:
- Автоматично синхронізує стан застосунків в Kubernetes з конфігурацією в Git
- Надає веб-інтерфейс для моніторингу та керування застосунками
- Підтримує різні формати конфігурацій (Helm, Kustomize, plain YAML)
- Забезпечує автоматичне відновлення застосунків до бажаного стану

### Чому ArgoCD для AsciiArtify?

- ✅ Простота використання для команди без досвіду DevOps
- ✅ Візуальний інтерфейс для моніторингу розгортань
- ✅ Автоматична синхронізація з Git репозиторієм
- ✅ Швидке відкочування до попередніх версій
- ✅ Відмінна документація та активна спільнота

---

## Передумови

Перед початком переконайтеся, що у вас встановлено:

1. **k3d** — для створення локального Kubernetes кластеру
2. **kubectl** — для взаємодії з Kubernetes
3. **Docker** або **Podman** — для роботи k3d

### Встановлення необхідних інструментів

#### Windows

```powershell
# Встановлення k3d через Chocolatey
choco install k3d

# Або через Scoop
scoop install k3d

# Встановлення kubectl
choco install kubernetes-cli
```

#### Linux

```bash
# Встановлення k3d
curl -s https://raw.githubusercontent.com/k3d-io/k3d/main/install.sh | bash

# Встановлення kubectl
curl -LO "https://dl.k8s.io/release/$(curl -L -s https://dl.k8s.io/release/stable.txt)/bin/linux/amd64/kubectl"
chmod +x kubectl
sudo mv kubectl /usr/local/bin/
```

#### macOS

```bash
# Встановлення k3d через Homebrew
brew install k3d

# Встановлення kubectl
brew install kubectl
```

---

## Крок 1: Створення k3d кластеру

Створюємо локальний Kubernetes кластер з налаштуванням портів для доступу до ArgoCD:

```bash
# Створення кластеру з назвою "argocd-cluster"
k3d cluster create argocd-cluster \
  --port "8080:80@loadbalancer" \
  --port "8443:443@loadbalancer" \
  --port "9080:30080@server:0" \
  --agents 2 \
  --wait
```

**Пояснення параметрів:**
- `--port "8080:80@loadbalancer"` — проброс порту 80 на localhost:8080
- `--port "8443:443@loadbalancer"` — проброс порту 443 на localhost:8443
- `--port "9080:30080@server:0"` — проброс порту для ArgoCD UI
- `--agents 2` — створення 2 worker nodes
- `--wait` — очікування готовності кластеру

### Перевірка кластеру

```bash
# Перевірка статусу кластеру
kubectl cluster-info

# Перевірка вузлів
kubectl get nodes

# Очікуваний вивід:
# NAME                          STATUS   ROLES                  AGE   VERSION
# k3d-argocd-cluster-server-0   Ready    control-plane,master   1m    v1.27.x
# k3d-argocd-cluster-agent-0    Ready    <none>                 1m    v1.27.x
# k3d-argocd-cluster-agent-1    Ready    <none>                 1m    v1.27.x
```

---

## Крок 2: Встановлення ArgoCD

### Створення namespace для ArgoCD

```bash
kubectl create namespace argocd
```

### Встановлення ArgoCD

```bash
# Встановлення ArgoCD з офіційного репозиторію
kubectl apply -n argocd -f https://raw.githubusercontent.com/argoproj/argo-cd/stable/manifests/install.yaml
```

### Очікування готовності ArgoCD

```bash
# Перевірка статусу подів
kubectl get pods -n argocd

# Очікування готовності всіх подів
kubectl wait --for=condition=ready pod --all -n argocd --timeout=300s
```

**Очікуваний вивід після готовності:**
```
NAME                                                READY   STATUS    RESTARTS   AGE
argocd-application-controller-0                     1/1     Running   0          2m
argocd-applicationset-controller-xxxxxxxxxx-xxxxx   1/1     Running   0          2m
argocd-dex-server-xxxxxxxxxx-xxxxx                  1/1     Running   0          2m
argocd-notifications-controller-xxxxxxxxxx-xxxxx    1/1     Running   0          2m
argocd-redis-xxxxxxxxxx-xxxxx                       1/1     Running   0          2m
argocd-repo-server-xxxxxxxxxx-xxxxx                 1/1     Running   0          2m
argocd-server-xxxxxxxxxx-xxxxx                      1/1     Running   0          2m
```

---

## Крок 3: Налаштування доступу до ArgoCD GUI

### Варіант 1: Port Forwarding (Рекомендовано для локальної розробки)

```bash
# Проброс порту ArgoCD сервера на localhost
kubectl port-forward svc/argocd-server -n argocd 8080:443
```

Після цього ArgoCD UI буде доступний за адресою: **https://localhost:8080**

⚠️ **Увага:** Браузер може показати попередження про самопідписаний сертифікат. Це нормально для локального середовища — натисніть "Продовжити" або "Advanced" → "Proceed".

### Варіант 2: NodePort Service

Для постійного доступу без port-forward:

```bash
# Зміна типу сервісу на NodePort
kubectl patch svc argocd-server -n argocd -p '{"spec": {"type": "NodePort"}}'

# Отримання порту
kubectl get svc argocd-server -n argocd
```

### Варіант 3: Ingress (Для production-like середовища)

Створіть файл `argocd-ingress.yaml`:

```yaml
apiVersion: networking.k8s.io/v1
kind: Ingress
metadata:
  name: argocd-server-ingress
  namespace: argocd
  annotations:
    nginx.ingress.kubernetes.io/force-ssl-redirect: "true"
    nginx.ingress.kubernetes.io/backend-protocol: "HTTPS"
spec:
  rules:
  - host: argocd.local
    http:
      paths:
      - path: /
        pathType: Prefix
        backend:
          service:
            name: argocd-server
            port:
              name: https
```

Застосуйте конфігурацію:

```bash
kubectl apply -f argocd-ingress.yaml
```

Додайте до файлу `hosts`:
- Windows: `C:\Windows\System32\drivers\etc\hosts`
- Linux/macOS: `/etc/hosts`

```
127.0.0.1 argocd.local
```

---

## Крок 4: Отримання пароля для входу

### Отримання початкового пароля адміністратора

```bash
# Отримання пароля (збережено в Secret)
kubectl -n argocd get secret argocd-initial-admin-secret -o jsonpath="{.data.password}" | base64 -d; echo
```

**Для Windows PowerShell:**

```powershell
# Отримання пароля в PowerShell
$password = kubectl -n argocd get secret argocd-initial-admin-secret -o jsonpath="{.data.password}"
[System.Text.Encoding]::UTF8.GetString([System.Convert]::FromBase64String($password))
```

### Дані для входу

- **Username:** `admin`
- **Password:** (отриманий з команди вище)

---

## Крок 5: Вхід до ArgoCD UI

1. Відкрийте браузер та перейдіть за адресою: **https://localhost:8080**
2. Прийміть самопідписаний сертифікат (якщо потрібно)
3. Введіть дані для входу:
   - Username: `admin`
   - Password: (отриманий на попередньому кроці)

### Перший вхід

Після успішного входу ви побачите:
- Dashboard з переліком застосунків (поки що порожній)
- Меню навігації зліва
- Кнопку "+ NEW APP" для створення нового застосунку

![ArgoCD Dashboard](https://argo-cd.readthedocs.io/en/stable/assets/argocd-ui.gif)

---

## Крок 6: Встановлення ArgoCD CLI (Опціонально)

ArgoCD CLI дозволяє керувати ArgoCD з командного рядка.

### Windows

```powershell
# Завантаження ArgoCD CLI
$version = (Invoke-RestMethod https://api.github.com/repos/argoproj/argo-cd/releases/latest).tag_name
$url = "https://github.com/argoproj/argo-cd/releases/download/$version/argocd-windows-amd64.exe"
Invoke-WebRequest -Uri $url -OutFile "$env:USERPROFILE\argocd.exe"

# Додайте шлях до PATH або перемістіть в директорію, що вже в PATH
```

### Linux

```bash
# Завантаження та встановлення ArgoCD CLI
curl -sSL -o argocd-linux-amd64 https://github.com/argoproj/argo-cd/releases/latest/download/argocd-linux-amd64
sudo install -m 555 argocd-linux-amd64 /usr/local/bin/argocd
rm argocd-linux-amd64
```

### macOS

```bash
# Встановлення через Homebrew
brew install argocd
```

### Вхід через CLI

```bash
# Вхід до ArgoCD
argocd login localhost:8080 --username admin --password <your-password> --insecure

# Зміна пароля
argocd account update-password
```

---

## Крок 7: Тестове розгортання застосунку

Для перевірки роботи ArgoCD розгорнемо тестовий застосунок.

### Створення застосунку через UI

1. Натисніть "+ NEW APP" в ArgoCD UI
2. Заповніть форму:
   - **Application Name:** `guestbook`
   - **Project:** `default`
   - **Sync Policy:** `Manual` або `Automatic`
   - **Repository URL:** `https://github.com/argoproj/argocd-example-apps.git`
   - **Path:** `guestbook`
   - **Cluster URL:** `https://kubernetes.default.svc`
   - **Namespace:** `default`
3. Натисніть "CREATE"

### Створення застосунку через CLI

```bash
argocd app create guestbook \
  --repo https://github.com/argoproj/argocd-example-apps.git \
  --path guestbook \
  --dest-server https://kubernetes.default.svc \
  --dest-namespace default
```

### Синхронізація застосунку

```bash
# Через CLI
argocd app sync guestbook

# Або натисніть "SYNC" в UI
```

### Перевірка статусу

```bash
# Статус застосунку в ArgoCD
argocd app get guestbook

# Статус в Kubernetes
kubectl get all -n default
```

---

## Демонстрація

### Відео демонстрація встановлення та доступу

Нижче наведено покрокову демонстрацію процесу встановлення ArgoCD та отримання доступу до GUI:

```bash
# 1. Створення кластеру
k3d cluster create argocd-cluster --agents 2 --wait

# 2. Встановлення ArgoCD
kubectl create namespace argocd
kubectl apply -n argocd -f https://raw.githubusercontent.com/argoproj/argo-cd/stable/manifests/install.yaml

# 3. Очікування готовності
kubectl wait --for=condition=ready pod --all -n argocd --timeout=300s

# 4. Проброс порту
kubectl port-forward svc/argocd-server -n argocd 8080:443 &

# 5. Отримання пароля
kubectl -n argocd get secret argocd-initial-admin-secret -o jsonpath="{.data.password}" | base64 -d

# 6. Відкрити браузер: https://localhost:8080
# Username: admin
# Password: (з попередньої команди)
```

### Скріншоти

**1. ArgoCD Login Page**
![Login](https://argo-cd.readthedocs.io/en/stable/assets/login.png)

**2. ArgoCD Dashboard**
![Dashboard](https://argo-cd.readthedocs.io/en/stable/assets/dashboard.png)

**3. Application Details**
![App Details](https://argo-cd.readthedocs.io/en/stable/assets/application-details.png)

---

## Корисні команди

### Керування кластером

```bash
# Список кластерів k3d
k3d cluster list

# Зупинка кластеру
k3d cluster stop argocd-cluster

# Запуск кластеру
k3d cluster start argocd-cluster

# Видалення кластеру
k3d cluster delete argocd-cluster
```

### Керування ArgoCD

```bash
# Список застосунків
argocd app list

# Деталі застосунку
argocd app get <app-name>

# Синхронізація застосунку
argocd app sync <app-name>

# Видалення застосунку
argocd app delete <app-name>

# Логи застосунку
kubectl logs -n argocd -l app.kubernetes.io/name=argocd-server
```

### Моніторинг

```bash
# Статус всіх подів ArgoCD
kubectl get pods -n argocd -w

# Логи ArgoCD сервера
kubectl logs -n argocd -l app.kubernetes.io/name=argocd-server -f

# Логи Application Controller
kubectl logs -n argocd -l app.kubernetes.io/name=argocd-application-controller -f
```

---

## Troubleshooting

### Проблема: Поди ArgoCD не запускаються

**Рішення:**
```bash
# Перевірка статусу подів
kubectl get pods -n argocd

# Перевірка логів проблемного пода
kubectl logs -n argocd <pod-name>

# Перевірка подій
kubectl get events -n argocd --sort-by='.lastTimestamp'
```

### Проблема: Не можу отримати пароль

**Рішення:**
```bash
# Перевірка наявності Secret
kubectl get secret -n argocd argocd-initial-admin-secret

# Якщо Secret відсутній, скиньте пароль
kubectl -n argocd delete secret argocd-initial-admin-secret
kubectl -n argocd rollout restart deployment argocd-server
```

### Проблема: Port forwarding не працює

**Рішення:**
```bash
# Перевірка, чи працює сервіс
kubectl get svc -n argocd argocd-server

# Спробуйте інший порт
kubectl port-forward svc/argocd-server -n argocd 9090:443

# Або використайте NodePort
kubectl patch svc argocd-server -n argocd -p '{"spec": {"type": "NodePort"}}'
```

### Проблема: Браузер не відкриває ArgoCD UI

**Рішення:**
1. Переконайтеся, що port-forward працює
2. Спробуйте інший браузер
3. Очистіть кеш браузера
4. Використайте режим інкогніто
5. Прийміть самопідписаний сертифікат

---

## Безпека

### Зміна пароля адміністратора

Після першого входу рекомендується змінити пароль:

```bash
# Через CLI
argocd account update-password

# Або через UI: User Info → Update Password
```

### Видалення початкового Secret

Після зміни пароля видаліть початковий Secret:

```bash
kubectl -n argocd delete secret argocd-initial-admin-secret
```

### Налаштування RBAC

Для команди створіть окремі облікові записи з обмеженими правами:

```bash
# Створення нового користувача (додайте до ConfigMap argocd-cm)
kubectl edit configmap argocd-cm -n argocd
```

Додайте:
```yaml
data:
  accounts.developer: apiKey, login
  accounts.developer.enabled: "true"
```

Встановіть пароль:
```bash
argocd account update-password --account developer
```

---

## Наступні кроки

Після успішного розгортання ArgoCD:

1. **Інтеграція з Git репозиторієм AsciiArtify**
   - Додайте репозиторій проєкту до ArgoCD
   - Налаштуйте автоматичну синхронізацію

2. **Створення Kubernetes маніфестів для AsciiArtify**
   - Deployment для ML моделі
   - Service для доступу до застосунку
   - ConfigMap для конфігурації

3. **Налаштування CI/CD pipeline**
   - GitHub Actions для автоматичного оновлення образів
   - ArgoCD для автоматичного розгортання

4. **Моніторинг та логування**
   - Інтеграція з Prometheus/Grafana
   - Налаштування алертів

---

## Висновки

### Результати PoC

✅ **Успішно виконано:**
- Розгорнуто локальний Kubernetes кластер за допомогою k3d
- Встановлено ArgoCD в кластері
- Налаштовано доступ до графічного інтерфейсу ArgoCD
- Перевірено базову функціональність

### Переваги ArgoCD для AsciiArtify

1. **Простота використання** — інтуїтивний веб-інтерфейс
2. **GitOps підхід** — всі зміни через Git
3. **Автоматизація** — автоматична синхронізація застосунків
4. **Візуалізація** — наочне відображення стану застосунків
5. **Відкочування** — легке повернення до попередніх версій

### Готовність до MVP

ArgoCD повністю готовий для використання в MVP стартапу AsciiArtify:
- ✅ Система встановлена та налаштована
- ✅ Команда має доступ до GUI
- ✅ Базова функціональність перевірена
- ✅ Готовність до інтеграції з проєктом

### Рекомендації

1. **Для локальної розробки:** Використовуйте k3d + ArgoCD
2. **Для команди:** Створіть окремі облікові записи для кожного розробника
3. **Для production:** Розгляньте managed Kubernetes (GKE, EKS, AKS) з ArgoCD

---

## Додаткові ресурси

- [ArgoCD Official Documentation](https://argo-cd.readthedocs.io/)
- [ArgoCD GitHub Repository](https://github.com/argoproj/argo-cd)
- [k3d Documentation](https://k3d.io/)
- [GitOps Principles](https://www.gitops.tech/)
- [Kubernetes Documentation](https://kubernetes.io/docs/)

---

*Документ підготовлено для стартапу AsciiArtify*  
*PoC успішно завершено*

