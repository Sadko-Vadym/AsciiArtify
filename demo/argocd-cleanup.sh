#!/bin/bash
# argocd-cleanup.sh - Cleanup ArgoCD cluster

set -e

CLUSTER_NAME="argocd-cluster"

echo "=== Cleaning up ArgoCD PoC environment ==="
echo ""

# Delete k3d cluster
if k3d cluster list | grep -q "$CLUSTER_NAME"; then
    echo "Deleting cluster '$CLUSTER_NAME'..."
    k3d cluster delete "$CLUSTER_NAME"
    echo "✅ Cluster deleted successfully"
else
    echo "⚠️  Cluster '$CLUSTER_NAME' not found"
fi

# Remove credentials file
if [ -f "argocd-credentials.txt" ]; then
    rm argocd-credentials.txt
    echo "✅ Credentials file removed"
fi

echo ""
echo "Cleanup completed!"

