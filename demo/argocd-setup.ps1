# argocd-setup.ps1 - Automated ArgoCD setup for AsciiArtify PoC (PowerShell)

$ErrorActionPreference = "Stop"

$CLUSTER_NAME = "argocd-cluster"
$ARGOCD_NAMESPACE = "argocd"
$ARGOCD_VERSION = "stable"

Write-Host "=== AsciiArtify ArgoCD PoC Setup ===" -ForegroundColor Cyan
Write-Host ""

# Check prerequisites
Write-Host "Checking prerequisites..." -ForegroundColor Cyan

if (-not (Get-Command k3d -ErrorAction SilentlyContinue)) {
    Write-Host "❌ k3d not found. Please install k3d first." -ForegroundColor Red
    Write-Host "   Windows: choco install k3d" -ForegroundColor Yellow
    Write-Host "   Or: scoop install k3d" -ForegroundColor Yellow
    exit 1
}

if (-not (Get-Command kubectl -ErrorAction SilentlyContinue)) {
    Write-Host "❌ kubectl not found. Please install kubectl first." -ForegroundColor Red
    exit 1
}

Write-Host "✅ All prerequisites met" -ForegroundColor Green
Write-Host ""

# Delete existing cluster if it exists
$existingClusters = k3d cluster list 2>&1
if ($existingClusters -match $CLUSTER_NAME) {
    Write-Host "🗑️  Deleting existing cluster '$CLUSTER_NAME'..." -ForegroundColor Yellow
    k3d cluster delete $CLUSTER_NAME 2>&1 | Out-Null
    Start-Sleep -Seconds 2
}

# Create k3d cluster
Write-Host "=== Step 1: Creating k3d cluster ===" -ForegroundColor Cyan
k3d cluster create $CLUSTER_NAME `
    --port "8080:80@loadbalancer" `
    --port "8443:443@loadbalancer" `
    --port "9080:30080@server:0" `
    --agents 2 `
    --wait

Write-Host "✅ Cluster '$CLUSTER_NAME' created successfully" -ForegroundColor Green
Write-Host ""

# Verify cluster
Write-Host "=== Step 2: Verifying cluster ===" -ForegroundColor Cyan
kubectl cluster-info
kubectl get nodes
Write-Host ""

# Create ArgoCD namespace
Write-Host "=== Step 3: Creating ArgoCD namespace ===" -ForegroundColor Cyan
kubectl create namespace $ARGOCD_NAMESPACE 2>&1 | Out-Null
Write-Host "✅ Namespace '$ARGOCD_NAMESPACE' created" -ForegroundColor Green
Write-Host ""

# Install ArgoCD
Write-Host "=== Step 4: Installing ArgoCD ===" -ForegroundColor Cyan
kubectl apply -n $ARGOCD_NAMESPACE -f "https://raw.githubusercontent.com/argoproj/argo-cd/$ARGOCD_VERSION/manifests/install.yaml"
Write-Host ""

# Wait for ArgoCD to be ready
Write-Host "=== Step 5: Waiting for ArgoCD to be ready ===" -ForegroundColor Cyan
Write-Host "This may take a few minutes..." -ForegroundColor Yellow

$timeout = 300
$elapsed = 0
$interval = 10

while ($elapsed -lt $timeout) {
    $pods = kubectl get pods -n $ARGOCD_NAMESPACE -o json | ConvertFrom-Json
    $readyPods = ($pods.items | Where-Object { 
        $_.status.phase -eq "Running" -and 
        ($_.status.conditions | Where-Object { $_.type -eq "Ready" -and $_.status -eq "True" })
    }).Count
    $totalPods = $pods.items.Count
    
    Write-Host "  Ready pods: $readyPods/$totalPods" -ForegroundColor Gray
    
    if ($readyPods -eq $totalPods -and $totalPods -gt 0) {
        break
    }
    
    Start-Sleep -Seconds $interval
    $elapsed += $interval
}

Write-Host ""
kubectl get pods -n $ARGOCD_NAMESPACE
Write-Host ""
Write-Host "✅ ArgoCD installed successfully" -ForegroundColor Green
Write-Host ""

# Get ArgoCD admin password
Write-Host "=== Step 6: Retrieving ArgoCD credentials ===" -ForegroundColor Cyan
Write-Host ""
Write-Host "Username: admin" -ForegroundColor Green

# Wait for secret to be created
Start-Sleep -Seconds 5

try {
    $passwordBase64 = kubectl -n $ARGOCD_NAMESPACE get secret argocd-initial-admin-secret -o jsonpath="{.data.password}" 2>&1
    $ARGOCD_PASSWORD = [System.Text.Encoding]::UTF8.GetString([System.Convert]::FromBase64String($passwordBase64))
} catch {
    Write-Host "⚠️  Password not available yet. Waiting..." -ForegroundColor Yellow
    Start-Sleep -Seconds 10
    $passwordBase64 = kubectl -n $ARGOCD_NAMESPACE get secret argocd-initial-admin-secret -o jsonpath="{.data.password}"
    $ARGOCD_PASSWORD = [System.Text.Encoding]::UTF8.GetString([System.Convert]::FromBase64String($passwordBase64))
}

Write-Host "Password: $ARGOCD_PASSWORD" -ForegroundColor Green
Write-Host ""

# Save credentials to file
$credentialsContent = @"
ArgoCD Credentials for AsciiArtify PoC
======================================

URL: https://localhost:8080
Username: admin
Password: $ARGOCD_PASSWORD

Note: Accept the self-signed certificate in your browser.
"@

$credentialsContent | Out-File -FilePath "argocd-credentials.txt" -Encoding UTF8

Write-Host "✅ Credentials saved to: argocd-credentials.txt" -ForegroundColor Green
Write-Host ""

# Setup port forwarding
Write-Host "=== Step 7: Setting up access to ArgoCD UI ===" -ForegroundColor Cyan
Write-Host ""
Write-Host "Starting port forwarding..." -ForegroundColor Yellow
Write-Host "Press Ctrl+C to stop port forwarding" -ForegroundColor Yellow
Write-Host ""
Write-Host "ArgoCD UI will be available at: https://localhost:8080" -ForegroundColor Green
Write-Host "Username: admin" -ForegroundColor Green
Write-Host "Password: $ARGOCD_PASSWORD" -ForegroundColor Green
Write-Host ""
Write-Host "Opening port forward..." -ForegroundColor Cyan
Write-Host ""

# Port forward in foreground
kubectl port-forward svc/argocd-server -n $ARGOCD_NAMESPACE 8080:443

