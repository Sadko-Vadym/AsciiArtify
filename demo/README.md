# Demo Scripts for AsciiArtify

This directory contains demo scripts for setting up and testing Kubernetes environments for the AsciiArtify project.

## Available Scripts

### MVP Deployment Scripts

Complete MVP deployment with ArgoCD:

- **`mvp-deploy.sh`** - Deploy MVP application (Linux/macOS)
- **`mvp-deploy.ps1`** - Deploy MVP application (Windows)
- **`mvp-test.sh`** - Test and access MVP application (Linux/macOS)
- **`mvp-test.ps1`** - Test and access MVP application (Windows)
- **`mvp-demo-sync.sh`** - Demonstrate auto-sync and self-heal (Linux/macOS)
- **`mvp-demo-sync.ps1`** - Demonstrate auto-sync and self-heal (Windows)

**Usage:**
```bash
# Linux/macOS
./mvp-deploy.sh      # Deploy the application
./mvp-test.sh        # Test and access
./mvp-demo-sync.sh   # Demo auto-sync

# Windows PowerShell
.\mvp-deploy.ps1      # Deploy the application
.\mvp-test.ps1        # Test and access
.\mvp-demo-sync.ps1   # Demo auto-sync
```

### k3d Demo Scripts

Basic k3d cluster demonstration with Hello World application:

- **`demo-k3d.sh`** - Linux/macOS version
- **`demo-k3d.ps1`** - Windows PowerShell version

**Usage:**
```bash
# Linux/macOS
./demo-k3d.sh

# Windows PowerShell
.\demo-k3d.ps1
```

### ArgoCD Setup Scripts

Complete ArgoCD installation and configuration:

- **`argocd-setup.sh`** - Linux/macOS version
- **`argocd-setup.ps1`** - Windows PowerShell version

**Usage:**
```bash
# Linux/macOS
chmod +x argocd-setup.sh
./argocd-setup.sh

# Windows PowerShell
.\argocd-setup.ps1
```

**What it does:**
1. Creates k3d cluster with proper port mappings
2. Installs ArgoCD in the cluster
3. Waits for all components to be ready
4. Retrieves admin credentials
5. Sets up port forwarding to access UI
6. Saves credentials to `argocd-credentials.txt`

### ArgoCD Cleanup Scripts

Remove ArgoCD cluster and clean up:

- **`argocd-cleanup.sh`** - Linux/macOS version
- **`argocd-cleanup.ps1`** - Windows PowerShell version

**Usage:**
```bash
# Linux/macOS
./argocd-cleanup.sh

# Windows PowerShell
.\argocd-cleanup.ps1
```

## Prerequisites

Before running any scripts, ensure you have:

1. **k3d** installed
2. **kubectl** installed
3. **Docker** or **Podman** running

### Installation Instructions

#### Windows
```powershell
# Using Chocolatey
choco install k3d kubernetes-cli

# Using Scoop
scoop install k3d kubectl
```

#### Linux
```bash
# k3d
curl -s https://raw.githubusercontent.com/k3d-io/k3d/main/install.sh | bash

# kubectl
curl -LO "https://dl.k8s.io/release/$(curl -L -s https://dl.k8s.io/release/stable.txt)/bin/linux/amd64/kubectl"
chmod +x kubectl
sudo mv kubectl /usr/local/bin/
```

#### macOS
```bash
# Using Homebrew
brew install k3d kubectl
```

## Quick Start

### For k3d Demo

```bash
# Run the demo
./demo-k3d.sh

# The script will:
# - Create a cluster
# - Deploy Hello World app
# - Show you how to access it
# - Clean up when done
```

### For ArgoCD PoC

```bash
# 1. Run setup script
./argocd-setup.sh

# 2. Open browser to https://localhost:8080
# 3. Login with credentials from argocd-credentials.txt
# 4. Explore ArgoCD UI

# 5. When done, cleanup
./argocd-cleanup.sh
```

## Troubleshooting

### Port Already in Use

If you get "port already in use" error:

```bash
# Find and kill the process using the port
# Linux/macOS
lsof -ti:8080 | xargs kill -9

# Windows
netstat -ano | findstr :8080
taskkill /PID <PID> /F
```

### Cluster Already Exists

```bash
# Delete existing cluster
k3d cluster delete argocd-cluster

# Or use cleanup script
./argocd-cleanup.sh
```

### kubectl Not Working

```bash
# Verify cluster is running
k3d cluster list

# Update kubeconfig
k3d kubeconfig merge argocd-cluster --kubeconfig-switch-context
```

## Notes

- All scripts use `set -e` (bash) or `$ErrorActionPreference = "Stop"` (PowerShell) to exit on errors
- Port forwarding runs in foreground - press Ctrl+C to stop
- Credentials are saved to `argocd-credentials.txt` for convenience
- Self-signed certificates are used - accept them in your browser

## Support

For more information, see:
- [k3d Documentation](https://k3d.io/)
- [ArgoCD Documentation](https://argo-cd.readthedocs.io/)
- Main project documentation in `../doc/`

