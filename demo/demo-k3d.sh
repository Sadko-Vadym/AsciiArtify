#!/bin/bash
# demo-k3d.sh - Демонстрація роботи з k3d для AsciiArtify

set -e

CLUSTER_NAME="asciiartify-demo"
PORT_MAPPING="8080:80@loadbalancer"

echo "=== AsciiArtify k3d Demo ==="
echo ""

# Перевірка наявності k3d
if ! command -v k3d &> /dev/null; then
    echo "❌ k3d не встановлено. Будь ласка, встановіть k3d спочатку."
    echo "   Windows: choco install k3d"
    echo "   Linux/macOS: curl -s https://raw.githubusercontent.com/k3d-io/k3d/main/install.sh | bash"
    exit 1
fi

# Перевірка наявності kubectl
if ! command -v kubectl &> /dev/null; then
    echo "❌ kubectl не встановлено. Будь ласка, встановіть kubectl спочатку."
    exit 1
fi

echo "✅ k3d та kubectl встановлені"
echo ""

# Видалення існуючого кластеру, якщо він є
if k3d cluster list | grep -q "$CLUSTER_NAME"; then
    echo "🗑️  Видалення існуючого кластеру..."
    k3d cluster delete "$CLUSTER_NAME" || true
fi

echo "=== Крок 1: Створення кластеру k3d ==="
k3d cluster create "$CLUSTER_NAME" \
    --port "$PORT_MAPPING" \
    --wait \
    --timeout 60s

echo ""
echo "✅ Кластер '$CLUSTER_NAME' створено успішно"
echo ""

echo "=== Крок 2: Перевірка статусу кластеру ==="
kubectl cluster-info
kubectl get nodes
echo ""

echo "=== Крок 3: Розгортання Hello World застосунку ==="
kubectl create deployment hello-world \
    --image=nginx:latest \
    --replicas=2 \
    --dry-run=client -o yaml | kubectl apply -f -

kubectl expose deployment hello-world \
    --type=LoadBalancer \
    --port=80 \
    --target-port=80 \
    --dry-run=client -o yaml | kubectl apply -f -

echo ""
echo "⏳ Очікування готовності подів..."
kubectl wait --for=condition=ready pod \
    -l app=hello-world \
    --timeout=120s || true

echo ""
echo "=== Крок 4: Статус розгортання ==="
kubectl get pods
kubectl get services
echo ""

echo "=== Крок 5: Тестування доступу ==="
echo "Очікування готовності сервісу..."
sleep 5

if command -v curl &> /dev/null; then
    echo "Тестування HTTP запиту..."
    curl -s http://localhost:8080 | head -n 5
    echo ""
    echo "✅ Застосунок доступний на http://localhost:8080"
else
    echo "⚠️  curl не встановлено. Відкрийте http://localhost:8080 в браузері"
fi

echo ""
echo "=== Демонстрація завершена ==="
echo ""
echo "Для видалення кластеру виконайте:"
echo "  k3d cluster delete $CLUSTER_NAME"
echo ""
echo "Для перегляду логів:"
echo "  kubectl logs -l app=hello-world"
echo ""

