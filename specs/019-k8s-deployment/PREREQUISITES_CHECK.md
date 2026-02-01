# Prerequisites Verification Checklist

Run these commands to verify your system is ready for Kubernetes deployment:

## T001: Verify Minikube Installation

```bash
minikube version
# Required: v1.28+
```

## T002: Verify kubectl Installation

```bash
kubectl version --client
# Required: Compatible with Kubernetes 1.28+
```

## T003: Verify Docker Installation

```bash
docker --version
# Required: Docker 20.10+

docker ps
# Should show running containers or empty list (no errors)
```

## T004: Verify Helm Installation

```bash
helm version
# Required: v3.x
```

## T005: Install kubectl-ai (Optional)

```bash
# Install kubectl-ai for AI-assisted operations
# Follow: https://github.com/GoogleCloudPlatform/kubectl-ai

# Verify installation
kubectl ai --help
```

## T006: Verify System Resources

```bash
# Check available resources
free -h  # Linux
# or
top     # macOS

# Verify you have:
# - 4+ CPU cores available
# - 8GB+ RAM available
# - 20GB+ disk space available

df -h
```

## Checklist

- [ ] T001: Minikube v1.28+ installed
- [ ] T002: kubectl installed and working
- [ ] T003: Docker installed and running
- [ ] T004: Helm 3.x installed
- [ ] T005: kubectl-ai installed (optional)
- [ ] T006: System has 4 CPUs, 8GB RAM, 20GB disk

**Status**: Once all checks pass, proceed to Phase 2 (Foundational)
