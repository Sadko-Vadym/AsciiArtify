#!/bin/bash
# mvp-deploy.sh - Deploy AsciiArtify MVP with ArgoCD

set -e

NAMESPACE="demo"
APP_NAME="asciiartify"
REPO_URL="https://github.com/den-vasyliev/go-demo-app"
ARGOCD_NAMESPACE="argocd"

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
NC='\033[0m'

echo -e "${CYAN}=== AsciiArtify MVP Deployment ===${NC}"
echo ""

# Check prerequisites
echo -e "${CYAN}Checking prerequisites...${NC}"

if ! command -v kubectl &> /dev/null; then
    echo -e "${RED}❌ kubectl not found${NC}"
    exit 1
fi

if ! command -v argocd &> /dev/null; then
    echo -e "${YELLOW}⚠️  ArgoCD CLI not found. Deployment will continue but CLI features won't be available.${NC}"
    echo -e "${YELLOW}   Install from: https://github.com/argoproj/argo-cd/releases${NC}"
    ARGOCD_CLI_AVAILABLE=false
else
    ARGOCD_CLI_AVAILABLE=true
fi

# Check if ArgoCD is running
echo -e "${CYAN}Checking ArgoCD status...${NC}"
if ! kubectl get namespace $ARGOCD_NAMESPACE &> /dev/null; then
    echo -e "${RED}❌ ArgoCD namespace not found${NC}"
    echo -e "${YELLOW}Please run argocd-setup.sh first${NC}"
    exit 1
fi

ARGOCD_PODS=$(kubectl get pods -n $ARGOCD_NAMESPACE --field-selector=status.phase=Running --no-headers 2>/dev/null | wc -l)
if [ "$ARGOCD_PODS" -lt 5 ]; then
    echo -e "${RED}❌ ArgoCD is not fully running${NC}"
    echo -e "${YELLOW}Please ensure ArgoCD is running (./argocd-setup.sh)${NC}"
    exit 1
fi

echo -e "${GREEN}✅ ArgoCD is running${NC}"
echo ""

# Create namespace
echo -e "${CYAN}=== Step 1: Creating namespace '$NAMESPACE' ===${NC}"
kubectl create namespace $NAMESPACE --dry-run=client -o yaml | kubectl apply -f -
echo -e "${GREEN}✅ Namespace created${NC}"
echo ""

# Create ArgoCD application manifest
echo -e "${CYAN}=== Step 2: Creating ArgoCD application ===${NC}"

cat > /tmp/argocd-app-asciiartify.yaml <<EOF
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
EOF

kubectl apply -f /tmp/argocd-app-asciiartify.yaml
echo -e "${GREEN}✅ ArgoCD application created${NC}"
echo ""

# Wait for sync
echo -e "${CYAN}=== Step 3: Waiting for synchronization ===${NC}"
echo -e "${YELLOW}This may take a few minutes...${NC}"

if [ "$ARGOCD_CLI_AVAILABLE" = true ]; then
    # Login to ArgoCD (if not already logged in)
    ARGOCD_PASSWORD=$(kubectl -n $ARGOCD_NAMESPACE get secret argocd-initial-admin-secret -o jsonpath="{.data.password}" 2>/dev/null | base64 -d)
    argocd login localhost:8080 --username admin --password "$ARGOCD_PASSWORD" --insecure 2>/dev/null || true
    
    # Wait for sync
    argocd app wait $APP_NAME --timeout 300 2>/dev/null || true
else
    # Wait manually
    sleep 30
fi

# Check deployment status
echo ""
echo -e "${CYAN}=== Step 4: Checking deployment status ===${NC}"

# Wait for pods to be ready
timeout=120
elapsed=0
interval=5

while [ $elapsed -lt $timeout ]; do
    READY_PODS=$(kubectl get pods -n $NAMESPACE --field-selector=status.phase=Running --no-headers 2>/dev/null | wc -l)
    TOTAL_PODS=$(kubectl get pods -n $NAMESPACE --no-headers 2>/dev/null | wc -l)
    
    echo -e "${YELLOW}  Ready pods: $READY_PODS/$TOTAL_PODS${NC}"
    
    if [ "$READY_PODS" -gt 0 ] && [ "$READY_PODS" -eq "$TOTAL_PODS" ]; then
        break
    fi
    
    sleep $interval
    elapsed=$((elapsed + interval))
done

echo ""
kubectl get pods -n $NAMESPACE
echo ""

# Get service info
echo -e "${CYAN}=== Step 5: Service information ===${NC}"
kubectl get svc -n $NAMESPACE
echo ""

# Display application info
if [ "$ARGOCD_CLI_AVAILABLE" = true ]; then
    echo -e "${CYAN}=== ArgoCD Application Status ===${NC}"
    argocd app get $APP_NAME 2>/dev/null || true
    echo ""
fi

# Setup port forward
echo -e "${CYAN}=== Step 6: Setting up access ===${NC}"
echo ""
echo -e "${GREEN}✅ MVP deployment completed!${NC}"
echo ""
echo -e "${CYAN}Access options:${NC}"
echo ""
echo -e "1. ${YELLOW}ArgoCD UI:${NC}"
echo -e "   URL: https://localhost:8080"
echo -e "   Username: admin"
echo -e "   Password: (see argocd-credentials.txt)"
echo ""
echo -e "2. ${YELLOW}Application:${NC}"
echo -e "   Run: kubectl port-forward -n $NAMESPACE svc/ambassador 8088:80"
echo -e "   Then open: http://localhost:8088"
echo ""
echo -e "${CYAN}Useful commands:${NC}"
echo -e "  kubectl get pods -n $NAMESPACE"
echo -e "  kubectl logs -n $NAMESPACE -l app=go-demo"
echo -e "  argocd app get $APP_NAME"
echo -e "  argocd app sync $APP_NAME"
echo ""

# Ask if user wants to start port-forward
read -p "Start port-forward to application now? (y/n) " -n 1 -r
echo
if [[ $REPLY =~ ^[Yy]$ ]]; then
    echo -e "${CYAN}Starting port-forward...${NC}"
    echo -e "${YELLOW}Press Ctrl+C to stop${NC}"
    echo -e "${GREEN}Application available at: http://localhost:8088${NC}"
    echo ""
    kubectl port-forward -n $NAMESPACE svc/ambassador 8088:80
fi
