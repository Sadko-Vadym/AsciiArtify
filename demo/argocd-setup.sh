#!/bin/bash
# argocd-setup.sh - Automated ArgoCD setup for AsciiArtify PoC

set -e

CLUSTER_NAME="argocd-cluster"
ARGOCD_NAMESPACE="argocd"
ARGOCD_VERSION="stable"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
NC='\033[0m' # No Color

echo -e "${CYAN}=== AsciiArtify ArgoCD PoC Setup ===${NC}"
echo ""

# Check prerequisites
echo -e "${CYAN}Checking prerequisites...${NC}"

if ! command -v k3d &> /dev/null; then
    echo -e "${RED}❌ k3d not found. Please install k3d first.${NC}"
    echo "   Linux/macOS: curl -s https://raw.githubusercontent.com/k3d-io/k3d/main/install.sh | bash"
    exit 1
fi

if ! command -v kubectl &> /dev/null; then
    echo -e "${RED}❌ kubectl not found. Please install kubectl first.${NC}"
    exit 1
fi

echo -e "${GREEN}✅ All prerequisites met${NC}"
echo ""

# Delete existing cluster if it exists
if k3d cluster list | grep -q "$CLUSTER_NAME"; then
    echo -e "${YELLOW}🗑️  Deleting existing cluster '$CLUSTER_NAME'...${NC}"
    k3d cluster delete "$CLUSTER_NAME" || true
    sleep 2
fi

# Create k3d cluster
echo -e "${CYAN}=== Step 1: Creating k3d cluster ===${NC}"
k3d cluster create "$CLUSTER_NAME" \
    --port "8080:80@loadbalancer" \
    --port "8443:443@loadbalancer" \
    --port "9080:30080@server:0" \
    --agents 2 \
    --wait

echo -e "${GREEN}✅ Cluster '$CLUSTER_NAME' created successfully${NC}"
echo ""

# Verify cluster
echo -e "${CYAN}=== Step 2: Verifying cluster ===${NC}"
kubectl cluster-info
kubectl get nodes
echo ""

# Create ArgoCD namespace
echo -e "${CYAN}=== Step 3: Creating ArgoCD namespace ===${NC}"
kubectl create namespace "$ARGOCD_NAMESPACE" || true
echo -e "${GREEN}✅ Namespace '$ARGOCD_NAMESPACE' created${NC}"
echo ""

# Install ArgoCD
echo -e "${CYAN}=== Step 4: Installing ArgoCD ===${NC}"
kubectl apply -n "$ARGOCD_NAMESPACE" -f "https://raw.githubusercontent.com/argoproj/argo-cd/$ARGOCD_VERSION/manifests/install.yaml"
echo ""

# Wait for ArgoCD to be ready
echo -e "${CYAN}=== Step 5: Waiting for ArgoCD to be ready ===${NC}"
echo -e "${YELLOW}This may take a few minutes...${NC}"
kubectl wait --for=condition=ready pod \
    --all \
    -n "$ARGOCD_NAMESPACE" \
    --timeout=300s || true

echo ""
kubectl get pods -n "$ARGOCD_NAMESPACE"
echo ""
echo -e "${GREEN}✅ ArgoCD installed successfully${NC}"
echo ""

# Get ArgoCD admin password
echo -e "${CYAN}=== Step 6: Retrieving ArgoCD credentials ===${NC}"
echo ""
echo -e "${GREEN}Username: admin${NC}"
echo -n -e "${GREEN}Password: ${NC}"

# Wait for secret to be created
sleep 5
ARGOCD_PASSWORD=$(kubectl -n "$ARGOCD_NAMESPACE" get secret argocd-initial-admin-secret -o jsonpath="{.data.password}" 2>/dev/null | base64 -d)

if [ -z "$ARGOCD_PASSWORD" ]; then
    echo -e "${YELLOW}⚠️  Password not available yet. Waiting...${NC}"
    sleep 10
    ARGOCD_PASSWORD=$(kubectl -n "$ARGOCD_NAMESPACE" get secret argocd-initial-admin-secret -o jsonpath="{.data.password}" | base64 -d)
fi

echo "$ARGOCD_PASSWORD"
echo ""

# Save credentials to file
cat > argocd-credentials.txt <<EOF
ArgoCD Credentials for AsciiArtify PoC
======================================

URL: https://localhost:8080
Username: admin
Password: $ARGOCD_PASSWORD

Note: Accept the self-signed certificate in your browser.
EOF

echo -e "${GREEN}✅ Credentials saved to: argocd-credentials.txt${NC}"
echo ""

# Setup port forwarding
echo -e "${CYAN}=== Step 7: Setting up access to ArgoCD UI ===${NC}"
echo ""
echo -e "${YELLOW}Starting port forwarding...${NC}"
echo -e "${YELLOW}Press Ctrl+C to stop port forwarding${NC}"
echo ""
echo -e "${GREEN}ArgoCD UI will be available at: https://localhost:8080${NC}"
echo -e "${GREEN}Username: admin${NC}"
echo -e "${GREEN}Password: $ARGOCD_PASSWORD${NC}"
echo ""
echo -e "${CYAN}Opening port forward...${NC}"

# Port forward in foreground
kubectl port-forward svc/argocd-server -n "$ARGOCD_NAMESPACE" 8080:443

