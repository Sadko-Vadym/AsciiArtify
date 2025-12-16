# mvp-deploy.ps1 - Deploy AsciiArtify MVP with ArgoCD (PowerShell)

$ErrorActionPreference = "Stop"

$NAMESPACE = "demo"
$APP_NAME = "asciiartify"
$REPO_URL = "https://github.com/den-vasyliev/go-demo-app"
$ARGOCD_NAMESPACE = "argocd"

Write-Host "=== AsciiArtify MVP Deployment ===" -ForegroundColor Cyan
Write-Host ""

# Check prerequisites
Write-Host "Checking prerequisites..." -ForegroundColor Cyan

if (-not (Get-Command kubectl -ErrorAction SilentlyContinue)) {
    Write-Host "❌ kubectl not found" -ForegroundColor Red
    exit 1
}

$ARGOCD_CLI_AVAILABLE = $false
if (-not (Get-Command argocd -ErrorAction SilentlyContinue)) {
    Write-Host "⚠️  ArgoCD CLI not found. Deployment will continue but CLI features won't be available." -ForegroundColor Yellow
    Write-Host "   Install from: https://github.com/argoproj/argo-cd/releases" -ForegroundColor Yellow
} else {
    $ARGOCD_CLI_AVAILABLE = $true
}

# Check if ArgoCD is running
Write-Host "Checking ArgoCD status..." -ForegroundColor Cyan
try {
    kubectl get namespace $ARGOCD_NAMESPACE 2>&1 | Out-Null
} catch {
    Write-Host "❌ ArgoCD namespace not found" -ForegroundColor Red
    Write-Host "Please run argocd-setup.ps1 first" -ForegroundColor Yellow
    exit 1
}

$argoCdPods = kubectl get pods -n $ARGOCD_NAMESPACE --field-selector=status.phase=Running --no-headers 2>&1
$podCount = ($argoCdPods | Measure-Object).Count

if ($podCount -lt 5) {
    Write-Host "❌ ArgoCD is not fully running" -ForegroundColor Red
    Write-Host "Please ensure ArgoCD is running (.\argocd-setup.ps1)" -ForegroundColor Yellow
    exit 1
}

Write-Host "✅ ArgoCD is running" -ForegroundColor Green
Write-Host ""

# Create namespace
Write-Host "=== Step 1: Creating namespace '$NAMESPACE' ===" -ForegroundColor Cyan
kubectl create namespace $NAMESPACE --dry-run=client -o yaml | kubectl apply -f -
Write-Host "✅ Namespace created" -ForegroundColor Green
Write-Host ""

# Create ArgoCD application manifest
Write-Host "=== Step 2: Creating ArgoCD application ===" -ForegroundColor Cyan

$appManifest = @"
apiVersion: argoproj.io/v1alpha1
kind: Application
metadata:
  name: $APP_NAME
  namespace: $ARGOCD_NAMESPACE
spec:
  project: default
  
  source:
    repoURL: $REPO_URL
    targetRevision: HEAD
    path: helm
    helm:
      valueFiles:
        - values.yaml
  
  destination:
    server: https://kubernetes.default.svc
    namespace: $NAMESPACE
  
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
"@

$appManifest | kubectl apply -f -
Write-Host "✅ ArgoCD application created" -ForegroundColor Green
Write-Host ""

# Wait for sync
Write-Host "=== Step 3: Waiting for synchronization ===" -ForegroundColor Cyan
Write-Host "This may take a few minutes..." -ForegroundColor Yellow

if ($ARGOCD_CLI_AVAILABLE) {
    # Login to ArgoCD
    try {
        $passwordBase64 = kubectl -n $ARGOCD_NAMESPACE get secret argocd-initial-admin-secret -o jsonpath="{.data.password}" 2>&1
        $ARGOCD_PASSWORD = [System.Text.Encoding]::UTF8.GetString([System.Convert]::FromBase64String($passwordBase64))
        argocd login localhost:8080 --username admin --password $ARGOCD_PASSWORD --insecure 2>&1 | Out-Null
        
        # Wait for sync
        argocd app wait $APP_NAME --timeout 300 2>&1 | Out-Null
    } catch {
        Write-Host "⚠️  Could not use ArgoCD CLI, waiting manually..." -ForegroundColor Yellow
        Start-Sleep -Seconds 30
    }
} else {
    Start-Sleep -Seconds 30
}

# Check deployment status
Write-Host ""
Write-Host "=== Step 4: Checking deployment status ===" -ForegroundColor Cyan

$timeout = 120
$elapsed = 0
$interval = 5

while ($elapsed -lt $timeout) {
    $runningPods = kubectl get pods -n $NAMESPACE --field-selector=status.phase=Running --no-headers 2>&1
    $allPods = kubectl get pods -n $NAMESPACE --no-headers 2>&1
    
    $readyCount = ($runningPods | Measure-Object).Count
    $totalCount = ($allPods | Measure-Object).Count
    
    Write-Host "  Ready pods: $readyCount/$totalCount" -ForegroundColor Yellow
    
    if ($readyCount -gt 0 -and $readyCount -eq $totalCount) {
        break
    }
    
    Start-Sleep -Seconds $interval
    $elapsed += $interval
}

Write-Host ""
kubectl get pods -n $NAMESPACE
Write-Host ""

# Get service info
Write-Host "=== Step 5: Service information ===" -ForegroundColor Cyan
kubectl get svc -n $NAMESPACE
Write-Host ""

# Display application info
if ($ARGOCD_CLI_AVAILABLE) {
    Write-Host "=== ArgoCD Application Status ===" -ForegroundColor Cyan
    try {
        argocd app get $APP_NAME 2>&1
    } catch {
        Write-Host "Could not retrieve app status" -ForegroundColor Yellow
    }
    Write-Host ""
}

# Setup port forward
Write-Host "=== Step 6: Setting up access ===" -ForegroundColor Cyan
Write-Host ""
Write-Host "✅ MVP deployment completed!" -ForegroundColor Green
Write-Host ""
Write-Host "Access options:" -ForegroundColor Cyan
Write-Host ""
Write-Host "1. ArgoCD UI:" -ForegroundColor Yellow
Write-Host "   URL: https://localhost:8080"
Write-Host "   Username: admin"
Write-Host "   Password: (see argocd-credentials.txt)"
Write-Host ""
Write-Host "2. Application:" -ForegroundColor Yellow
Write-Host "   Run: kubectl port-forward -n $NAMESPACE svc/ambassador 8088:80"
Write-Host "   Then open: http://localhost:8088"
Write-Host ""
Write-Host "Useful commands:" -ForegroundColor Cyan
Write-Host "  kubectl get pods -n $NAMESPACE"
Write-Host "  kubectl logs -n $NAMESPACE -l app=go-demo"
Write-Host "  argocd app get $APP_NAME"
Write-Host "  argocd app sync $APP_NAME"
Write-Host ""

# Ask if user wants to start port-forward
$response = Read-Host "Start port-forward to application now? (y/n)"
if ($response -eq 'y' -or $response -eq 'Y') {
    Write-Host "Starting port-forward..." -ForegroundColor Cyan
    Write-Host "Press Ctrl+C to stop" -ForegroundColor Yellow
    Write-Host "Application available at: http://localhost:8088" -ForegroundColor Green
    Write-Host ""
    kubectl port-forward -n $NAMESPACE svc/ambassador 8088:80
}
