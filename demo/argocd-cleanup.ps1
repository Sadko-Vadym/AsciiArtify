# argocd-cleanup.ps1 - Cleanup ArgoCD cluster (PowerShell)

$CLUSTER_NAME = "argocd-cluster"

Write-Host "=== Cleaning up ArgoCD PoC environment ===" -ForegroundColor Cyan
Write-Host ""

# Delete k3d cluster
$existingClusters = k3d cluster list 2>&1
if ($existingClusters -match $CLUSTER_NAME) {
    Write-Host "Deleting cluster '$CLUSTER_NAME'..." -ForegroundColor Yellow
    k3d cluster delete $CLUSTER_NAME
    Write-Host "✅ Cluster deleted successfully" -ForegroundColor Green
} else {
    Write-Host "⚠️  Cluster '$CLUSTER_NAME' not found" -ForegroundColor Yellow
}

# Remove credentials file
if (Test-Path "argocd-credentials.txt") {
    Remove-Item "argocd-credentials.txt"
    Write-Host "✅ Credentials file removed" -ForegroundColor Green
}

Write-Host ""
Write-Host "Cleanup completed!" -ForegroundColor Green

