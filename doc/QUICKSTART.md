# Quick Start Guide - ArgoCD PoC

## Швидкий старт для команди AsciiArtify

Цей посібник допоможе швидко розгорнути ArgoCD на вашому локальному комп'ютері.

---

## 🚀 Швидке встановлення (5 хвилин)

### Крок 1: Встановіть необхідні інструменти

**Windows:**
```powershell
choco install k3d kubernetes-cli
```

**Linux:**
```bash
curl -s https://raw.githubusercontent.com/k3d-io/k3d/main/install.sh | bash
curl -LO "https://dl.k8s.io/release/$(curl -L -s https://dl.k8s.io/release/stable.txt)/bin/linux/amd64/kubectl"
chmod +x kubectl && sudo mv kubectl /usr/local/bin/
```

**macOS:**
```bash
brew install k3d kubectl
```

### Крок 2: Запустіть автоматичне встановлення

**Windows:**
```powershell
cd demo
.\argocd-setup.ps1
```

**Linux/macOS:**
```bash
cd demo
chmod +x argocd-setup.sh
./argocd-setup.sh
```

### Крок 3: Відкрийте ArgoCD UI

1. Відкрийте браузер: **https://localhost:8080**
2. Прийміть самопідписаний сертифікат
3. Введіть дані для входу з файлу `argocd-credentials.txt`

---

## 📋 Що далі?

### Створення першого застосунку

1. Натисніть "+ NEW APP" в ArgoCD UI
2. Заповніть форму:
   - **Application Name:** `hello-world`
   - **Project:** `default`
   - **Repository URL:** `https://github.com/argoproj/argocd-example-apps.git`
   - **Path:** `guestbook`
   - **Cluster URL:** `https://kubernetes.default.svc`
   - **Namespace:** `default`
3. Натисніть "CREATE"
4. Натисніть "SYNC" для розгортання

### Корисні команди

```bash
# Перевірка статусу кластеру
kubectl get nodes

# Перевірка подів ArgoCD
kubectl get pods -n argocd

# Перевірка всіх застосунків
kubectl get all -n default

# Перегляд логів
kubectl logs -n argocd -l app.kubernetes.io/name=argocd-server
```

---

## 🧹 Очищення

Коли закінчите роботу:

**Windows:**
```powershell
.\argocd-cleanup.ps1
```

**Linux/macOS:**
```bash
./argocd-cleanup.sh
```

---

## ❓ Проблеми?

### ArgoCD UI не відкривається

1. Перевірте, чи працює port-forward:
   ```bash
   kubectl port-forward svc/argocd-server -n argocd 8080:443
   ```

2. Спробуйте інший браузер або режим інкогніто

### Забули пароль?

```bash
kubectl -n argocd get secret argocd-initial-admin-secret -o jsonpath="{.data.password}" | base64 -d
```

### Кластер не запускається

```bash
# Видаліть старий кластер
k3d cluster delete argocd-cluster

# Створіть новий
./argocd-setup.sh
```

---

## 📚 Додаткова інформація

- Повна документація: `doc/POC.md`
- Порівняння інструментів: `doc/Concept.md`
- Демо скрипти: `demo/README.md`

---

**Успіхів з ArgoCD! 🎉**

