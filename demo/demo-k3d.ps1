# demo-k3d.ps1 - Демонстрація роботи з k3d для AsciiArtify (PowerShell)

$ErrorActionPreference = "Stop"

$CLUSTER_NAME = "asciiartify-demo"
$PORT_MAPPING = "8080:80@loadbalancer"

Write-Host "=== AsciiArtify k3d Demo ===" -ForegroundColor Cyan
Write-Host ""

# Перевірка наявності k3d
if (-not (Get-Command k3d -ErrorAction SilentlyContinue)) {
    Write-Host "❌ k3d не встановлено. Будь ласка, встановіть k3d спочатку." -ForegroundColor Red
    Write-Host "   Windows: choco install k3d" -ForegroundColor Yellow
    Write-Host "   Або: scoop install k3d" -ForegroundColor Yellow
    exit 1
}

# Перевірка наявності kubectl
if (-not (Get-Command kubectl -ErrorAction SilentlyContinue)) {
    Write-Host "❌ kubectl не встановлено. Будь ласка, встановіть kubectl спочатку." -ForegroundColor Red
    exit 1
}

Write-Host "✅ k3d та kubectl встановлені" -ForegroundColor Green
Write-Host ""

# Видалення існуючого кластеру, якщо він є
$existingClusters = k3d cluster list 2>&1
if ($existingClusters -match $CLUSTER_NAME) {
    Write-Host "🗑️  Видалення існуючого кластеру..." -ForegroundColor Yellow
    k3d cluster delete $CLUSTER_NAME 2>&1 | Out-Null
}

Write-Host "=== Крок 1: Створення кластеру k3d ===" -ForegroundColor Cyan
k3d cluster create $CLUSTER_NAME `
    --port $PORT_MAPPING `
    --wait `
    --timeout 60s

Write-Host ""
Write-Host "✅ Кластер '$CLUSTER_NAME' створено успішно" -ForegroundColor Green
Write-Host ""

Write-Host "=== Крок 2: Перевірка статусу кластеру ===" -ForegroundColor Cyan
kubectl cluster-info
kubectl get nodes
Write-Host ""

Write-Host "=== Крок 3: Розгортання Hello World застосунку ===" -ForegroundColor Cyan
kubectl create deployment hello-world `
    --image=nginx:latest `
    --replicas=2 `
    --dry-run=client -o yaml | kubectl apply -f -

kubectl expose deployment hello-world `
    --type=LoadBalancer `
    --port=80 `
    --target-port=80 `
    --dry-run=client -o yaml | kubectl apply -f -

Write-Host ""
Write-Host "⏳ Очікування готовності подів..." -ForegroundColor Yellow
$timeout = 120
$elapsed = 0
$interval = 5

while ($elapsed -lt $timeout) {
    $pods = kubectl get pods -l app=hello-world -o json | ConvertFrom-Json
    $readyPods = ($pods.items | Where-Object { $_.status.phase -eq "Running" }).Count
    $totalPods = $pods.items.Count
    
    if ($readyPods -eq $totalPods -and $totalPods -gt 0) {
        break
    }
    
    Start-Sleep -Seconds $interval
    $elapsed += $interval
    Write-Host "  Очікування... ($elapsed/$timeout секунд)" -ForegroundColor Gray
}

Write-Host ""
Write-Host "=== Крок 4: Статус розгортання ===" -ForegroundColor Cyan
kubectl get pods
kubectl get services
Write-Host ""

Write-Host "=== Крок 5: Тестування доступу ===" -ForegroundColor Cyan
Write-Host "Очікування готовності сервісу..." -ForegroundColor Yellow
Start-Sleep -Seconds 5

try {
    $response = Invoke-WebRequest -Uri "http://localhost:8080" -UseBasicParsing -TimeoutSec 10
    Write-Host ""
    Write-Host "✅ Застосунок доступний на http://localhost:8080" -ForegroundColor Green
    Write-Host "Відповідь сервера:" -ForegroundColor Gray
    $response.Content.Substring(0, [Math]::Min(200, $response.Content.Length))
} catch {
    Write-Host "⚠️  Не вдалося підключитися до сервісу. Перевірте, чи працює кластер." -ForegroundColor Yellow
    Write-Host "Відкрийте http://localhost:8080 в браузері" -ForegroundColor Yellow
}

Write-Host ""
Write-Host "=== Демонстрація завершена ===" -ForegroundColor Cyan
Write-Host ""
Write-Host "Для видалення кластеру виконайте:" -ForegroundColor Yellow
Write-Host "  k3d cluster delete $CLUSTER_NAME" -ForegroundColor White
Write-Host ""
Write-Host "Для перегляду логів:" -ForegroundColor Yellow
Write-Host "  kubectl logs -l app=hello-world" -ForegroundColor White
Write-Host ""

