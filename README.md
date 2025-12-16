# AsciiArtify

A startup project for converting images to ASCII art using Machine Learning.

## Project Overview

AsciiArtify is developing a new software product for converting images to ASCII art using Machine Learning. This repository contains the project documentation and configuration for local Kubernetes development environment.

## Repository Structure

```
AsciiArtify/
├── doc/
│   ├── Concept.md          # Project concept and comparison analysis
│   └── POC.md              # Proof of Concept: ArgoCD setup
├── demo/
│   ├── demo-k3d.sh         # k3d demo script for Linux/macOS
│   ├── demo-k3d.ps1        # k3d demo script for Windows
│   ├── argocd-setup.sh     # ArgoCD setup for Linux/macOS
│   ├── argocd-setup.ps1    # ArgoCD setup for Windows
│   ├── argocd-cleanup.sh   # Cleanup script for Linux/macOS
│   ├── argocd-cleanup.ps1  # Cleanup script for Windows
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

## License

[To be determined]

