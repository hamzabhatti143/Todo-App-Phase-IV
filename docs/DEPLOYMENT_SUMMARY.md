# Kubernetes Deployment Summary - Todo Chatbot

**Status**: Production Ready
**Deployment Target**: Local Minikube Cluster
**Memory Configuration**: Low Memory (2GB RAM)
**Created**: 2026-02-03

## Table of Contents

1. [Overview](#overview)
2. [Architecture](#architecture)
3. [Prerequisites](#prerequisites)
4. [Automated Deployment](#automated-deployment)
5. [Manual Deployment](#manual-deployment)
6. [Secret Management](#secret-management)
7. [Verification](#verification)
8. [Access & Usage](#access--usage)
9. [Troubleshooting](#troubleshooting)

---

## Overview

This deployment configures the Todo Chatbot application on a local Kubernetes cluster using Minikube with:

- **Automated secret extraction** from `backend/.env`
- **Docker images built in Minikube's daemon** (no registry required)
- **External Neon PostgreSQL database** (no in-cluster database)
- **Low-memory optimization** (2GB RAM total, 1 replica per service)
- **One-command deployment** via automated script

### Key Features

✅ **Fully Automated**: Single script deploys everything
✅ **Secure**: All secrets extracted programmatically (NO manual entry)
✅ **Resource Efficient**: Optimized for low-memory systems
✅ **Production Ready**: Health probes, proper resource limits, external database
✅ **AI-Powered**: Integrates Google Gemini/OpenAI for chat functionality

---

## Architecture

```
┌─────────────────────────────────────────────────────────────┐
│                    Minikube Cluster                         │
│   (--cpus=2 --memory=2048 --driver=docker --force)         │
│                                                             │
│  ┌──────────────────────────────────────────────────────┐  │
│  │  Namespace: todo-chatbot                             │  │
│  │                                                        │  │
│  │  ┌──────────────────┐  ┌──────────────────┐         │  │
│  │  │ Frontend Pod     │  │ Backend Pod      │         │  │
│  │  │ ─────────────    │  │ ─────────────     │         │  │
│  │  │ Next.js 15       │  │ FastAPI 0.115    │         │  │
│  │  │ nginx:alpine     │  │ Python 3.11      │         │  │
│  │  │ Port: 3000       │  │ Port: 8000       │         │  │
│  │  │ Memory: 256Mi    │  │ Memory: 512Mi    │         │  │
│  │  │ CPU: 250m        │  │ CPU: 500m        │         │  │
│  │  └────────┬─────────┘  └────────┬─────────┘         │  │
│  │           │                     │                     │  │
│  │  ┌────────▼─────────────────────▼─────────┐         │  │
│  │  │     Kubernetes Secrets               │         │  │
│  │  │  ─────────────────────────────────    │         │  │
│  │  │  • postgres-secret (6 keys)           │         │  │
│  │  │  • ai-secret (2 keys)                │         │  │
│  │  │  • auth-secret (2 keys)               │         │  │
│  │  └──────────────────────────────────────┘         │  │
│  │                                                        │  │
│  └──────────────────────────────────────────────────────┘  │
│                                                             │
│          │                                      │           │
│    NodePort :30080                   ClusterIP :8000       │
│          │                                      │           │
└──────────┼──────────────────────────────────────┼──────────┘
           │                                      │
           ▼                                      ▼
    User Access                          External Neon DB
  (minikube service)                 (PostgreSQL 16 Serverless)
```

### Components

1. **Frontend Pod**:
   - Next.js 15.1.0 with App Router
   - Nginx Alpine (serving static files)
   - 1 replica (low memory)
   - NodePort service on port 30080

2. **Backend Pod**:
   - FastAPI 0.115.6 + Uvicorn
   - Python 3.11 Alpine
   - 1 replica (low memory)
   - ClusterIP service on port 8000

3. **Kubernetes Secrets**:
   - `postgres-secret`: Database credentials from DATABASE_URL
   - `ai-secret`: OpenAI or Gemini API key
   - `auth-secret`: Better Auth and JWT secrets

4. **External Database**:
   - Neon Serverless PostgreSQL 16
   - No in-cluster database deployment (postgres.enabled=false)

---

## Prerequisites

### Required Software

| Tool | Version | Installation |
|------|---------|-------------|
| **Docker** | 24+ | [docker.com](https://www.docker.com/) |
| **Minikube** | 1.32+ | [minikube.sigs.k8s.io](https://minikube.sigs.k8s.io/) |
| **Helm** | 3.14+ | [helm.sh](https://helm.sh/) |
| **kubectl** | 1.28+ | Optional (Minikube includes embedded kubectl) |

### System Requirements

- **CPU**: 2 cores minimum
- **RAM**: 4GB total (2GB for Minikube, 2GB for system)
- **Disk**: 10GB free space
- **OS**: Linux, macOS, or Windows (WSL2)

### Required Files

1. **backend/.env**: Must contain all required secrets
   ```bash
   DATABASE_URL=postgresql://user:password@host:port/database
   OPENAI_API_KEY=sk-...  # OR GEMINI_API_KEY
   BETTER_AUTH_SECRET=your-secret-here
   JWT_SECRET_KEY=your-jwt-secret-here
   ```

2. **Helm Chart**: Located at `helm/todo-chatbot/`
3. **Scripts**: Located at `scripts/`

---

## Automated Deployment

### One-Command Deployment

```bash
./deploy-todo-k8s-automated.sh
```

This script automatically:
1. ✅ Verifies prerequisites (Docker, Minikube, Helm)
2. ✅ Starts Minikube with low-memory configuration
3. ✅ Extracts secrets from backend/.env
4. ✅ Builds Docker images in Minikube's daemon
5. ✅ Creates Kubernetes namespace
6. ✅ Applies Kubernetes Secrets
7. ✅ Installs Helm chart with correct configuration
8. ✅ Verifies deployment health
9. ✅ Provides access URL

### Expected Output

```
╔═══════════════════════════════════════════════════════╗
║  Todo Chatbot - Automated Kubernetes Deployment      ║
╚═══════════════════════════════════════════════════════╝

[STEP 1/9] Checking prerequisites...
✅ Prerequisites verified

[STEP 2/9] Starting Minikube cluster (low-memory config)...
✅ Minikube started successfully

[STEP 3/9] Extracting secrets from backend/.env...
✅ Secrets extracted successfully

[STEP 4/9] Building Docker images in Minikube's daemon...
✅ Images built successfully in Minikube

[STEP 5/9] Creating Kubernetes namespace...
✅ Namespace ready: todo-chatbot

[STEP 6/9] Applying Kubernetes secrets...
✅ Secrets applied to cluster

[STEP 7/9] Installing Helm chart...
✅ Helm chart deployed

[STEP 8/9] Verifying deployment...
✅ Backend pod: todo-chatbot-backend-xxxxx-xxxxx
✅ Frontend pod: todo-chatbot-frontend-xxxxx-xxxxx

[STEP 9/9] Getting application access URL...
✅ Frontend accessible at: http://192.168.49.2:30080

╔═══════════════════════════════════════════════════════╗
║  Deployment Complete! 🎉                              ║
╚═══════════════════════════════════════════════════════╝
```

---

## Manual Deployment

### Step 1: Start Minikube

```bash
minikube start --cpus=2 --memory=2048 --driver=docker --force
minikube addons enable ingress
```

### Step 2: Extract Secrets

```bash
./scripts/extract-secrets.sh --namespace todo-chatbot
```

### Step 3: Build Docker Images

```bash
# CRITICAL: Set Docker environment to Minikube
eval $(minikube -p minikube docker-env)

# Build images with exact tags
docker build -t todo-backend:1.0.0 -f backend/Dockerfile backend/
docker build -t todo-frontend:1.0.0 -f frontend/Dockerfile frontend/

# Verify images exist in Minikube
docker images | grep todo-
```

### Step 4: Create Namespace

```bash
kubectl create namespace todo-chatbot
```

### Step 5: Apply Secrets

```bash
kubectl apply -f /tmp/postgres-secret.yaml -n todo-chatbot
kubectl apply -f /tmp/ai-secret.yaml -n todo-chatbot
kubectl apply -f /tmp/auth-secret.yaml -n todo-chatbot
```

### Step 6: Install Helm Chart

```bash
helm install todo-chatbot ./helm/todo-chatbot \
  --namespace todo-chatbot \
  --create-namespace \
  -f helm/todo-chatbot/values-minikube.yaml \
  --wait --timeout=10m
```

### Step 7: Get Access URL

```bash
minikube service frontend-service -n todo-chatbot
```

---

## Secret Management

### Automated Extraction

The `scripts/extract-secrets.sh` script:

1. **Reads backend/.env** file
2. **Parses DATABASE_URL** using regex:
   ```bash
   postgresql://user:password@host:port/database?params
   ```
3. **Detects AI provider** (OpenAI or Gemini)
4. **Creates Kubernetes Secrets**:
   - `postgres-secret` (6 keys)
   - `ai-secret` (2 keys)
   - `auth-secret` (2 keys)

### Secret Mapping

| backend/.env Variable | Kubernetes Secret | Key Name |
|----------------------|-------------------|----------|
| DATABASE_URL | postgres-secret | connection-string |
| (parsed from DATABASE_URL) | postgres-secret | postgres-user |
| (parsed from DATABASE_URL) | postgres-secret | postgres-password |
| (parsed from DATABASE_URL) | postgres-secret | postgres-host |
| (parsed from DATABASE_URL) | postgres-secret | postgres-port |
| (parsed from DATABASE_URL) | postgres-secret | postgres-db |
| OPENAI_API_KEY or GEMINI_API_KEY | ai-secret | api-key |
| (detected) | ai-secret | provider |
| BETTER_AUTH_SECRET | auth-secret | better-auth-secret |
| JWT_SECRET_KEY | auth-secret | jwt-secret-key |

### Security Validation

✅ **No secrets in Docker images** (.dockerignore excludes .env)
✅ **No secrets in Helm templates** (references only)
✅ **Base64 encoded in manifests** (Kubernetes standard)
✅ **Stored in etcd** (encrypted at rest in production)

---

## Verification

### Check All Resources

```bash
kubectl get all -n todo-chatbot
```

Expected output:
```
NAME                                    READY   STATUS    RESTARTS   AGE
pod/todo-chatbot-backend-xxxxx-xxxxx    1/1     Running   0          2m
pod/todo-chatbot-frontend-xxxxx-xxxxx   1/1     Running   0          2m

NAME                       TYPE        CLUSTER-IP       EXTERNAL-IP   PORT(S)
service/backend-service    ClusterIP   10.96.1.1        <none>        8000/TCP
service/frontend-service   NodePort    10.96.1.2        <none>        80:30080/TCP
```

### Check Secrets

```bash
kubectl get secrets -n todo-chatbot
```

Expected output:
```
NAME               TYPE     DATA   AGE
postgres-secret    Opaque   6      2m
ai-secret          Opaque   2      2m
auth-secret        Opaque   2      2m
```

### Check Pod Logs

```bash
# Backend logs
kubectl logs -n todo-chatbot -l app.kubernetes.io/name=backend

# Frontend logs
kubectl logs -n todo-chatbot -l app.kubernetes.io/name=frontend
```

### Verify Health Probes

```bash
kubectl describe pod -n todo-chatbot -l app.kubernetes.io/name=backend | grep -A 10 "Liveness\|Readiness"
```

---

## Access & Usage

### Access Frontend

```bash
minikube service frontend-service -n todo-chatbot
```

This opens the application in your default browser.

### Manual Access

1. Get Minikube IP:
   ```bash
   minikube ip
   ```

2. Access via NodePort:
   ```
   http://<minikube-ip>:30080
   ```

### Test CRUD Operations

1. **Register/Login**: Create account or login
2. **Create Todo**: Add new todo item
3. **Update Todo**: Edit todo text
4. **Complete Todo**: Toggle completion status
5. **Delete Todo**: Remove todo item

### Test Chatbot

Navigate to `/chat` page and interact with the AI assistant powered by Gemini/OpenAI.

---

## Troubleshooting

See [TROUBLESHOOTING.md](./TROUBLESHOOTING.md) for comprehensive troubleshooting guide.

### Quick Fixes

**ImagePullBackOff Error**:
```bash
# Verify Docker environment is set to Minikube
eval $(minikube -p minikube docker-env)

# Verify images exist
docker images | grep todo-

# Rebuild if needed
./scripts/build-images.sh
```

**Pod CrashLoopBackOff**:
```bash
# Check logs
kubectl logs -n todo-chatbot <pod-name>

# Check secrets exist
kubectl get secrets -n todo-chatbot
```

**Service Not Accessible**:
```bash
# Verify service exists
kubectl get services -n todo-chatbot

# Use minikube service command
minikube service frontend-service -n todo-chatbot
```

---

## Cleanup

### Delete Deployment

```bash
helm uninstall todo-chatbot -n todo-chatbot
kubectl delete namespace todo-chatbot
```

### Stop Minikube

```bash
minikube stop
```

### Delete Minikube Cluster

```bash
minikube delete
```

---

## Additional Resources

- **Helm Chart**: `helm/todo-chatbot/`
- **Scripts**: `scripts/extract-secrets.sh`, `scripts/build-images.sh`
- **Deployment Script**: `deploy-todo-k8s-automated.sh`
- **Troubleshooting**: `docs/TROUBLESHOOTING.md`

---

**Last Updated**: 2026-02-03
**Version**: 1.0.0
**Maintainer**: AI Development Team
