# AsciiArtify

A startup project for converting images to ASCII art using Machine Learning.

## Project Overview

AsciiArtify is developing a new software product for converting images to ASCII art using Machine Learning. This repository contains the project documentation and configuration for local Kubernetes development environment.

## Repository Structure

```
AsciiArtify/
├── doc/
│   ├── Concept.md          # Project concept and comparison analysis
│   ├── POC.md              # Proof of Concept: ArgoCD setup
│   ├── MVP.md              # MVP deployment and demonstration
│   └── QUICKSTART.md       # Quick start guide
├── demo/
│   ├── demo-k3d.sh         # k3d demo script for Linux/macOS
│   ├── demo-k3d.ps1        # k3d demo script for Windows
│   ├── argocd-setup.sh     # ArgoCD setup for Linux/macOS
│   ├── argocd-setup.ps1    # ArgoCD setup for Windows
│   ├── argocd-cleanup.sh   # Cleanup script for Linux/macOS
│   ├── argocd-cleanup.ps1  # Cleanup script for Windows
│   ├── mvp-deploy.sh       # MVP deployment for Linux/macOS
│   ├── mvp-deploy.ps1      # MVP deployment for Windows
│   ├── mvp-test.sh         # MVP testing for Linux/macOS
│   ├── mvp-test.ps1        # MVP testing for Windows
│   ├── mvp-demo-sync.sh    # Auto-sync demo for Linux/macOS
│   ├── mvp-demo-sync.ps1   # Auto-sync demo for Windows
│   └── README.md           # Demo scripts documentation
├── README.md                # This file
└── .gitignore              # Git ignore rules
```

## Getting Started

### Concept Phase

This project uses Kubernetes for local development. See `doc/Concept.md` for detailed comparison of minikube, kind, and k3d tools.

### Proof of Concept (PoC)

ArgoCD GitOps system has been successfully deployed on k3d. See `doc/POC.md` for:
- Complete installation guide
- Step-by-step instructions
- Access configuration
- Troubleshooting tips

**Quick Start:**
```bash
# Linux/macOS
cd demo
./argocd-setup.sh

# Windows PowerShell
cd demo
.\argocd-setup.ps1
```

After running the setup script:
1. Open browser to https://localhost:8080
2. Login with credentials from `argocd-credentials.txt`
3. Start deploying applications!

### MVP Deployment

The MVP application is deployed using GitOps approach with ArgoCD. See `doc/MVP.md` for:
- Complete deployment guide
- ArgoCD application configuration
- Auto-sync demonstration
- Access instructions

**Deploy MVP:**
```bash
# Linux/macOS
cd demo
./mvp-deploy.sh

# Windows PowerShell
cd demo
.\mvp-deploy.ps1
```

**Access Application:**
```bash
kubectl port-forward -n demo svc/ambassador 8088:80
# Open http://localhost:8088
```

### Demo Videos

See `doc/DEMO-GUIDE.md` for instructions on creating demonstration videos:
- Application deployment demo
- Auto-sync demonstration
- GitOps workflow showcase

## Project Status

✅ **Concept** - Completed: Comparison analysis of k3d, kind, and minikube  
✅ **PoC** - Completed: ArgoCD successfully deployed on k3d  
✅ **MVP** - Ready: Application deployed with GitOps workflow

## Quick Links

- 📖 [Concept Documentation](doc/Concept.md) - Tool comparison and analysis
- 🚀 [PoC Documentation](doc/POC.md) - ArgoCD setup guide
- 🎯 [MVP Documentation](doc/MVP.md) - Application deployment guide
- ⚡ [Quick Start Guide](doc/QUICKSTART.md) - Get started in 5 minutes
- 🎬 [Demo Guide](doc/DEMO-GUIDE.md) - Recording demonstrations

## License

[To be determined]

