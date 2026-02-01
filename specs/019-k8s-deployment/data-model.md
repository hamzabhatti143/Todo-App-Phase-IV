# Phase 1: Kubernetes Resource Data Model

**Feature**: 019-k8s-deployment
**Created**: 2026-01-31
**Purpose**: Define Kubernetes entities and their relationships for Todo Chatbot deployment

## Overview

This document defines all Kubernetes resources required to deploy the Todo Chatbot application on Minikube. The deployment follows cloud-native principles with proper resource isolation, persistent storage, and health management.

## Entity Diagram

```
┌─────────────────────────────────────────────────────────────────┐
│                      Namespace: todo-chatbot                     │
│                                                                  │
│  ┌────────────────┐           ┌────────────────┐               │
│  │   Ingress      │           │  ResourceQuota │               │
│  │  (External)    │           │                 │               │
│  └────────┬───────┘           └─────────────────┘               │
│           │                                                      │
│  ┌────────▼─────────────────────────────────┐                  │
│  │                                           │                  │
│  │  ┌──────────────┐      ┌──────────────┐ │                  │
│  │  │   Frontend   │      │   Backend    │ │                  │
│  │  │  Deployment  │      │  Deployment  │ │                  │
│  │  │ (2 replicas) │      │ (2 replicas) │ │                  │
│  │  └──────┬───────┘      └──────┬───────┘ │                  │
│  │         │                     │          │                  │
│  │  ┌──────▼───────┐      ┌──────▼───────┐ │                  │
│  │  │   Frontend   │      │   Backend    │ │                  │
│  │  │   Service    │      │   Service    │ │                  │
│  │  │  (ClusterIP) │      │  (ClusterIP) │ │                  │
│  │  └──────────────┘      └──────┬───────┘ │                  │
│  │                               │          │                  │
│  │                        ┌──────▼───────┐ │                  │
│  │                        │  PostgreSQL  │ │                  │
│  │                        │ StatefulSet  │ │                  │
│  │                        │  (1 replica) │ │                  │
│  │                        └──────┬───────┘ │                  │
│  │                               │          │                  │
│  │                        ┌──────▼───────┐ │                  │
│  │                        │  PostgreSQL  │ │                  │
│  │                        │   Service    │ │                  │
│  │                        │  (ClusterIP) │ │                  │
│  │                        └──────┬───────┘ │                  │
│  │                               │          │                  │
│  │                        ┌──────▼───────┐ │                  │
│  │                        │     PVC      │ │                  │
│  │                        │  (5Gi data)  │ │                  │
│  │                        └──────┬───────┘ │                  │
│  │                               │          │                  │
│  │                        ┌──────▼───────┐ │                  │
│  │                        │      PV      │ │                  │
│  │                        │  (hostPath)  │ │                  │
│  │                        └──────────────┘ │                  │
│  │                                          │                  │
│  └──────────────────────────────────────────┘                  │
│                                                                  │
│  ConfigMaps:                     Secrets:                       │
│  ├── backend-config              ├── backend-secrets            │
│  ├── frontend-config             └── postgresql-secrets         │
│                                                                  │
└─────────────────────────────────────────────────────────────────┘
```

## Kubernetes Entities

### 1. Namespace

**Purpose**: Logical isolation for todo-chatbot application resources

**Attributes**:
- Name: `todo-chatbot`
- Labels:
  - `app.kubernetes.io/name: todo-chatbot`
  - `app.kubernetes.io/managed-by: helm`
  - `environment: development`

**Resource Quota**:
- CPU requests: 2000m (2 cores)
- CPU limits: 4000m (4 cores)
- Memory requests: 2Gi
- Memory limits: 6Gi
- Storage: 20Gi
- PVC count: 5

**Relationships**:
- Contains: All application resources (Deployments, Services, ConfigMaps, Secrets, etc.)

---

### 2. Backend Deployment

**Purpose**: Manages FastAPI backend pod replicas with rolling updates

**Attributes**:
- Name: `backend`
- Namespace: `todo-chatbot`
- Replicas: 2
- Strategy: RollingUpdate (maxSurge: 1, maxUnavailable: 0)
- Labels:
  - `app: backend`
  - `component: api`
  - `version: 1.0.0`

**Container Spec**:
- Image: `todo-backend:1.0.0`
- Port: 8000 (HTTP)
- Resource Requests: 200m CPU, 200Mi memory
- Resource Limits: 1000m CPU, 1000Mi memory

**Probes**:
- Startup: HTTP GET `/health` (12 failures × 5s = 60s max)
- Liveness: HTTP GET `/health` (every 10s, 3 failures = restart)
- Readiness: HTTP GET `/health/ready` (every 5s, 3 failures = traffic removal)

**Environment Variables** (from ConfigMap/Secret):
- `DATABASE_URL` (secret)
- `JWT_SECRET_KEY` (secret)
- `GEMINI_API_KEY` (secret)
- `CORS_ORIGINS` (configmap)
- `DEBUG` (configmap)

**Relationships**:
- Exposes: Backend Service (ClusterIP)
- Uses: backend-secrets, backend-config
- Depends on: PostgreSQL Service

---

### 3. Frontend Deployment

**Purpose**: Manages Next.js/Nginx frontend pod replicas

**Attributes**:
- Name: `frontend`
- Namespace: `todo-chatbot`
- Replicas: 2
- Strategy: RollingUpdate (maxSurge: 1, maxUnavailable: 0)
- Labels:
  - `app: frontend`
  - `component: web`
  - `version: 1.0.0`

**Container Spec**:
- Image: `todo-frontend:1.0.0`
- Port: 80 (HTTP)
- Resource Requests: 100m CPU, 128Mi memory
- Resource Limits: 500m CPU, 512Mi memory

**Probes**:
- Startup: HTTP GET `/` (10 failures × 2s = 20s max)
- Liveness: HTTP GET `/` (every 10s, 3 failures = restart)
- Readiness: HTTP GET `/` (every 5s, 3 failures = traffic removal)

**Environment Variables** (from ConfigMap):
- `NEXT_PUBLIC_API_URL` (configmap)
- `BETTER_AUTH_URL` (configmap)

**Relationships**:
- Exposes: Frontend Service (ClusterIP)
- Uses: frontend-config
- Communicates with: Backend Service (via Ingress)

---

### 4. PostgreSQL StatefulSet

**Purpose**: Manages stateful PostgreSQL database with persistent storage

**Attributes**:
- Name: `postgresql`
- Namespace: `todo-chatbot`
- Replicas: 1
- ServiceName: `postgresql-headless`
- Labels:
  - `app: postgresql`
  - `component: database`

**Container Spec**:
- Image: `postgres:16-alpine`
- Port: 5432 (PostgreSQL)
- Resource Requests: 250m CPU, 256Mi memory
- Resource Limits: 1000m CPU, 1Gi memory

**Probes**:
- Startup: Exec `pg_isready -U postgres` (12 failures × 5s = 60s max)
- Liveness: Exec `pg_isready -U postgres` (every 10s, 3 failures = restart)
- Readiness: Exec `pg_isready -U postgres -d todo_db` (every 5s)

**Environment Variables** (from Secret):
- `POSTGRES_DB: todo_db`
- `POSTGRES_USER` (secret)
- `POSTGRES_PASSWORD` (secret)
- `PGDATA: /var/lib/postgresql/data/pgdata`

**Volume Mounts**:
- `/var/lib/postgresql/data` → PVC `postgresql-data`

**Relationships**:
- Exposes: PostgreSQL Service (ClusterIP), PostgreSQL Headless Service
- Uses: postgresql-secrets
- Owns: PersistentVolumeClaim `postgresql-data-postgresql-0`

---

### 5. Backend Service (ClusterIP)

**Purpose**: Stable internal endpoint for backend API

**Attributes**:
- Name: `backend-service`
- Namespace: `todo-chatbot`
- Type: ClusterIP
- Selector: `app: backend`
- Port: 8000 → TargetPort: 8000

**Endpoints**:
- DNS: `backend-service.todo-chatbot.svc.cluster.local`
- Short DNS: `backend-service` (within namespace)
- Internal URL: `http://backend-service:8000`

**Relationships**:
- Routes to: Backend Deployment pods
- Accessed by: Frontend (via Ingress), Ingress Controller

---

### 6. Frontend Service (ClusterIP)

**Purpose**: Stable internal endpoint for frontend web

**Attributes**:
- Name: `frontend-service`
- Namespace: `todo-chatbot`
- Type: ClusterIP
- Selector: `app: frontend`
- Port: 80 → TargetPort: 80

**Endpoints**:
- DNS: `frontend-service.todo-chatbot.svc.cluster.local`
- Short DNS: `frontend-service` (within namespace)
- Internal URL: `http://frontend-service:80`

**Relationships**:
- Routes to: Frontend Deployment pods
- Accessed by: Ingress Controller

---

### 7. PostgreSQL Service (ClusterIP)

**Purpose**: Stable internal endpoint for database access

**Attributes**:
- Name: `postgresql-service`
- Namespace: `todo-chatbot`
- Type: ClusterIP
- Selector: `app: postgresql`
- Port: 5432 → TargetPort: 5432

**Endpoints**:
- DNS: `postgresql-service.todo-chatbot.svc.cluster.local`
- Short DNS: `postgresql-service` (within namespace)
- Internal URL: `postgresql://postgresql-service:5432`

**Relationships**:
- Routes to: PostgreSQL StatefulSet pod (postgresql-0)
- Accessed by: Backend Deployment

---

### 8. PostgreSQL Headless Service

**Purpose**: StatefulSet pod discovery (no load balancing)

**Attributes**:
- Name: `postgresql-headless`
- Namespace: `todo-chatbot`
- Type: ClusterIP (clusterIP: None)
- Selector: `app: postgresql`
- Port: 5432 → TargetPort: 5432

**Endpoints**:
- Pod-specific DNS: `postgresql-0.postgresql-headless.todo-chatbot.svc.cluster.local`

**Relationships**:
- Required by: PostgreSQL StatefulSet (serviceName)
- Provides: Stable network identity for StatefulSet pods

---

### 9. Ingress

**Purpose**: HTTP routing from external traffic to internal services

**Attributes**:
- Name: `todo-chatbot-ingress`
- Namespace: `todo-chatbot`
- IngressClass: `nginx`
- Host: `todo.local`

**Routing Rules**:
1. Path `/api/*` → Backend Service (port 8000)
2. Path `/health/*` → Backend Service (port 8000)
3. Path `/` (default) → Frontend Service (port 80)

**Annotations**:
- `nginx.ingress.kubernetes.io/ssl-redirect: "false"` (HTTP only for dev)
- `nginx.ingress.kubernetes.io/rewrite-target: /$2` (path rewriting)

**Relationships**:
- Routes to: Frontend Service, Backend Service
- Requires: Nginx Ingress Controller (Minikube addon)
- External Access: via `minikube tunnel` + `/etc/hosts` entry

---

### 10. PersistentVolumeClaim (PVC)

**Purpose**: Request for persistent storage for PostgreSQL data

**Attributes**:
- Name: `postgresql-data-postgresql-0` (auto-generated by StatefulSet)
- Namespace: `todo-chatbot`
- AccessMode: ReadWriteOnce
- StorageClass: `standard` (Minikube default)
- Storage Request: 5Gi

**Status**:
- Phase: Bound
- Volume: PV (auto-provisioned)

**Relationships**:
- Created by: PostgreSQL StatefulSet (VolumeClaimTemplate)
- Bound to: PersistentVolume (auto-provisioned)
- Mounted in: PostgreSQL pod `/var/lib/postgresql/data`

**Lifecycle**:
- Created: When StatefulSet creates pod
- Persists: Even after pod deletion
- Deleted: Only on manual PVC deletion

---

### 11. PersistentVolume (PV)

**Purpose**: Physical storage resource provisioned for PVC

**Attributes**:
- Name: `pvc-<uuid>` (auto-generated)
- Provisioner: `k8s.io/minikube-hostpath`
- StorageClass: `standard`
- Capacity: 5Gi
- Access Mode: ReadWriteOnce
- Reclaim Policy: Delete

**Backing Storage**:
- Type: HostPath
- Path: `/var/lib/minikube/volumes/pvc-<uuid>/`

**Relationships**:
- Provisioned by: Minikube hostpath provisioner
- Bound to: PVC `postgresql-data-postgresql-0`
- Lifecycle: Deleted when PVC is deleted

---

### 12. ConfigMap: backend-config

**Purpose**: Non-sensitive backend configuration

**Attributes**:
- Name: `backend-config`
- Namespace: `todo-chatbot`

**Data**:
```yaml
cors_origins: "http://localhost:3000,http://todo.local"
gemini_model: "gemini-2.0-flash"
gemini_temperature: "0.7"
gemini_max_tokens: "1024"
gemini_timeout: "30"
rate_limit_chat: "10/minute"
rate_limit_agent: "5/minute"
debug: "true"
```

**Relationships**:
- Used by: Backend Deployment (environment variables)
- Update triggers: Manual pod rollout restart required

---

### 13. ConfigMap: frontend-config

**Purpose**: Non-sensitive frontend configuration

**Attributes**:
- Name: `frontend-config`
- Namespace: `todo-chatbot`

**Data**:
```yaml
next_public_api_url: "http://backend-service:8000"
next_public_backend_url: "http://backend-service:8000"
better_auth_url: "http://todo.local"
next_public_allowed_domains: "todo.local,backend-service"
```

**Relationships**:
- Used by: Frontend Deployment (environment variables)
- Update triggers: Manual pod rollout restart required

---

### 14. Secret: backend-secrets

**Purpose**: Sensitive backend credentials and keys

**Attributes**:
- Name: `backend-secrets`
- Namespace: `todo-chatbot`
- Type: Opaque

**Data** (base64-encoded):
```yaml
database_url: "postgresql://postgres:PASSWORD@postgresql-service:5432/todo_db"
jwt_secret_key: "<32+ character secret>"
jwt_algorithm: "HS256"
access_token_expire_minutes: "30"
gemini_api_key: "<gemini api key>"
better_auth_secret: "<32+ character secret>"
```

**Relationships**:
- Used by: Backend Deployment (environment variables)
- RBAC: Restricted to backend ServiceAccount
- Update triggers: Manual pod rollout restart required

---

### 15. Secret: postgresql-secrets

**Purpose**: PostgreSQL database credentials

**Attributes**:
- Name: `postgresql-secrets`
- Namespace: `todo-chatbot`
- Type: Opaque

**Data** (base64-encoded):
```yaml
username: "postgres"
password: "<strong password>"
```

**Relationships**:
- Used by: PostgreSQL StatefulSet (environment variables)
- RBAC: Restricted to postgresql ServiceAccount
- Referenced in: backend-secrets (DATABASE_URL)

---

### 16. ResourceQuota

**Purpose**: Limit resource consumption in namespace

**Attributes**:
- Name: `todo-chatbot-quota`
- Namespace: `todo-chatbot`

**Limits**:
```yaml
requests.cpu: "2000m"
requests.memory: "2Gi"
limits.cpu: "4000m"
limits.memory: "6Gi"
requests.storage: "20Gi"
persistentvolumeclaims: "5"
pods: "20"
services: "10"
```

**Relationships**:
- Applies to: All resources in todo-chatbot namespace
- Enforces: Resource requests/limits compliance

---

## Resource Relationships Matrix

| Resource | Depends On | Exposes | Uses |
|----------|------------|---------|------|
| Backend Deployment | PostgreSQL Service | Backend Service | backend-secrets, backend-config |
| Frontend Deployment | - | Frontend Service | frontend-config |
| PostgreSQL StatefulSet | - | PostgreSQL Service, Headless Service | postgresql-secrets, PVC |
| Backend Service | Backend Deployment | Internal endpoint | - |
| Frontend Service | Frontend Deployment | Internal endpoint | - |
| PostgreSQL Service | PostgreSQL StatefulSet | Internal endpoint | - |
| Ingress | Frontend/Backend Services | External access | Nginx Ingress Controller |
| PVC | PV (auto-provisioned) | Storage volume | StorageClass |
| PV | StorageClass provisioner | Physical storage | - |
| backend-config | - | Configuration | - |
| frontend-config | - | Configuration | - |
| backend-secrets | postgresql-secrets | Credentials | - |
| postgresql-secrets | - | DB credentials | - |

---

## Deployment Order

**Phase 1: Foundation** (no dependencies):
1. Namespace
2. ResourceQuota
3. ConfigMaps (backend-config, frontend-config)
4. Secrets (postgresql-secrets, backend-secrets)

**Phase 2: Stateful Services** (depends on Phase 1):
5. PostgreSQL Headless Service
6. PostgreSQL StatefulSet
7. PostgreSQL Service
8. Wait for PostgreSQL pod ready (readiness probe)

**Phase 3: Stateless Services** (depends on Phase 2):
9. Backend Deployment
10. Backend Service
11. Wait for Backend pods ready
12. Frontend Deployment
13. Frontend Service
14. Wait for Frontend pods ready

**Phase 4: External Access** (depends on Phase 3):
15. Ingress
16. Wait for Ingress IP assignment

**Total Deployment Time**: ~2-5 minutes (depending on image pull and database init)

---

## Scaling Characteristics

### Horizontal Scaling

| Resource | Min Replicas | Max Replicas | Scaling Strategy |
|----------|--------------|--------------|------------------|
| Backend | 1 | 10 | Manual (future: HPA based on CPU/memory) |
| Frontend | 1 | 10 | Manual (future: HPA based on CPU/memory) |
| PostgreSQL | 1 | 3 | Manual (requires replication setup) |

### Vertical Scaling

| Resource | Current Limits | Scaling Path |
|----------|----------------|--------------|
| Backend | 1000m CPU, 1000Mi memory | Increase limits, restart pod |
| Frontend | 500m CPU, 512Mi memory | Increase limits, restart pod |
| PostgreSQL | 1000m CPU, 1Gi memory | Increase limits, increase PVC size |

### Storage Scaling

```bash
# Expand PVC (requires StorageClass support)
kubectl patch pvc postgresql-data-postgresql-0 \
  -p '{"spec":{"resources":{"requests":{"storage":"10Gi"}}}}' \
  -n todo-chatbot

# Wait for expansion
kubectl get pvc postgresql-data-postgresql-0 -n todo-chatbot -w
```

---

## Health & Monitoring

### Health Check Endpoints

| Service | Liveness | Readiness | Protocol |
|---------|----------|-----------|----------|
| Backend | `/health` | `/health/ready` | HTTP GET on port 8000 |
| Frontend | `/` | `/` | HTTP GET on port 80 |
| PostgreSQL | `pg_isready -U postgres` | `pg_isready -U postgres -d todo_db` | Exec command |

### Monitoring Queries

```bash
# Pod status
kubectl get pods -n todo-chatbot -o wide

# Resource usage
kubectl top pods -n todo-chatbot

# Service endpoints
kubectl get endpoints -n todo-chatbot

# Ingress status
kubectl get ingress -n todo-chatbot

# PVC status
kubectl get pvc -n todo-chatbot

# Events (troubleshooting)
kubectl get events -n todo-chatbot --sort-by='.lastTimestamp'
```

---

## Security Model

### Network Policies (Future Enhancement)

```yaml
# Backend: Only accept from Frontend and Ingress
# Frontend: Only accept from Ingress
# PostgreSQL: Only accept from Backend
```

### RBAC

```yaml
# ServiceAccounts:
# - backend-sa: Read backend-secrets, backend-config
# - frontend-sa: Read frontend-config
# - postgresql-sa: Read postgresql-secrets
```

### Pod Security

- Run as non-root user (backend: uid 1000, frontend: default nginx, postgresql: uid 999)
- Read-only root filesystem (future enhancement)
- Seccomp profile: RuntimeDefault
- Drop all capabilities except required

---

## Data Flow

### External Request Flow

```
User Browser
    ↓ http://todo.local
Minikube Tunnel
    ↓ :80
Nginx Ingress Controller
    ├─ / → Frontend Service :80
    │       ↓
    │   Frontend Pod (Nginx serving static files)
    │       ↓
    │   Returns HTML/CSS/JS
    │
    └─ /api/* → Backend Service :8000
            ↓
        Backend Pod (FastAPI + Uvicorn)
            ↓ database query
        PostgreSQL Service :5432
            ↓
        PostgreSQL Pod
            ↓ read/write
        PVC → PV → HostPath
```

### Internal Communication

```
Backend → PostgreSQL:
  postgresql://postgresql-service:5432/todo_db

Frontend → Backend (via Ingress):
  http://todo.local/api/*
```

---

## Disaster Recovery

### Backup Strategy

```bash
# Manual PostgreSQL backup
kubectl exec postgresql-0 -n todo-chatbot -- \
  pg_dump -U postgres todo_db > backup_$(date +%Y%m%d).sql

# Restore from backup
kubectl exec -i postgresql-0 -n todo-chatbot -- \
  psql -U postgres todo_db < backup_20260131.sql
```

### Recovery Scenarios

| Scenario | Recovery Procedure | RTO | RPO |
|----------|-------------------|-----|-----|
| Pod crash | Automatic restart (liveness probe) | <1 min | 0 (stateless) |
| Deployment failure | Helm rollback | <5 min | 0 |
| Data corruption | Restore from backup | <15 min | Last backup |
| Minikube cluster loss | Redeploy + restore backup | <30 min | Last backup |
| PVC deletion | Data loss (manual restore) | <30 min | Last backup |

---

## Performance Tuning

### Resource Optimization

```yaml
# Backend (FastAPI + Uvicorn)
Requests: 200m CPU, 200Mi memory  # Baseline for 10 RPS
Limits: 1000m CPU, 1000Mi memory  # Burst capacity for 100 RPS

# Frontend (Nginx)
Requests: 100m CPU, 128Mi memory  # Static file serving
Limits: 500m CPU, 512Mi memory    # Burst capacity

# PostgreSQL
Requests: 250m CPU, 256Mi memory  # Small working set
Limits: 1000m CPU, 1Gi memory     # Query cache + connections
```

### Connection Pooling

```python
# Backend connection pool settings
DATABASE_POOL_SIZE = 5
DATABASE_MAX_OVERFLOW = 10
DATABASE_POOL_TIMEOUT = 30
```

---

## Future Enhancements

### Phase 2: High Availability
- Multi-replica PostgreSQL with streaming replication
- PostgreSQL replication via StatefulSet (3 replicas)
- PgBouncer connection pooler
- Read replicas for query distribution

### Phase 3: Observability
- Prometheus metrics exporters
- Grafana dashboards
- Alert rules for pod restarts, high memory, slow queries
- Distributed tracing with OpenTelemetry

### Phase 4: Advanced Features
- Service mesh (Istio) for mTLS
- Network Policies for traffic isolation
- External Secrets Operator
- GitOps with ArgoCD
- Horizontal Pod Autoscaler

---

**Document Version**: 1.0
**Last Updated**: 2026-01-31
**Next Review**: After Phase 1 deployment
