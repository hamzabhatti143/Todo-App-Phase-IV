# Phase 0: Research & Technical Decisions
## Feature 019: Local Kubernetes Deployment

**Author**: AI Research Assistant
**Date**: 2026-01-31
**Status**: Research Complete
**Target Environment**: Minikube with Helm Charts

---

## Executive Summary

This research document provides comprehensive technical analysis for deploying the Todo Chatbot application (FastAPI backend, Next.js frontend, PostgreSQL database) to local Kubernetes using Minikube and Helm charts. The deployment will support AI DevOps tools (Gordon, kubectl-ai, Kagent) for enhanced automation and troubleshooting capabilities.

**Key Stack Components:**
- **Backend**: FastAPI 0.115.6 + Python 3.11 + Uvicorn 0.34.0 + Google Gemini 2.0 Flash AI
- **Frontend**: Next.js 16.1.1 + React 19.2.3 + TypeScript 5.7.2
- **Database**: PostgreSQL 16 (Neon Serverless)
- **Orchestration**: Kubernetes (Minikube) + Helm 3.x
- **AI DevOps**: Gordon (Docker), kubectl-ai, Kagent

---

## Decision Summary

| Topic | Decision | Rationale |
|-------|----------|-----------|
| **Backend Container** | Multi-stage build with Alpine base | 50-60% smaller images, production-ready with non-root user |
| **Frontend Container** | Multi-stage build with Nginx Alpine | Reduces 900MB+ to ~200MB, optimal for static Next.js export |
| **Database Deployment** | StatefulSet with dedicated PVC per pod | Ensures data persistence and stable pod identity for PostgreSQL |
| **Storage Class** | Minikube default "standard" with hostPath | Built-in support, adequate for local development |
| **Secrets Management** | Kubernetes Secrets with base64 encoding | Native K8s solution, plan for external secret managers in production |
| **ConfigMaps Usage** | Non-sensitive config (API URLs, feature flags) | Clear separation from secrets, easy updates without restarts |
| **Ingress Controller** | Nginx Ingress (with 2026 migration note) | Standard for Minikube, plan Gateway API migration by March 2026 |
| **Service Types** | ClusterIP (internal), LoadBalancer (external via Minikube tunnel) | Best practices for service exposure in Minikube |
| **Health Probes** | Startup + Readiness + Liveness for all services | Ensures proper lifecycle management and zero-downtime |
| **Resource Sizing** | Backend: 200m/200Mi req, 1000m/1000Mi limit<br>Frontend: 100m/128Mi req, 500m/512Mi limit<br>DB: 250m/256Mi req, 1000m/1Gi limit | Based on application profiles and best practices |
| **Helm Chart Structure** | Umbrella chart with subcharts per service | Modular, reusable, follows Helm best practices |
| **AI DevOps Integration** | Kagent for cluster operations, kubectl-ai for assistance | Leverages latest CNCF agentic AI framework |

---

## 1. Docker Multi-Stage Build Patterns

### Decision: Multi-Stage Builds for All Services

**Chosen Approach:**
- **Backend**: Python 3.11-alpine builder → slim runtime with non-root user
- **Frontend**: Node 20-alpine builder → Nginx 1.27-alpine runtime
- **Database**: Official PostgreSQL 16-alpine image (no custom build needed)

### Rationale

**Backend (FastAPI):**
- Multi-stage builds reduce image size by 50-60% (from ~450MB to ~225MB)
- Separation of build dependencies (compilers, dev tools) from runtime
- Alpine base provides security with minimal attack surface
- Non-root user execution follows security best practices
- Pre-compilation of Python bytecode improves startup time

**Frontend (Next.js):**
- Reduces production image from 900MB+ to ~200MB using nginx:alpine
- Next.js static export works perfectly with nginx for serving
- Nginx is faster than Node.js for serving static assets (HTML/CSS/JS)
- Supports environment variable injection at build time
- CDN-like performance for local deployments

**Database (PostgreSQL):**
- Official `postgres:16-alpine` image is already optimized
- Well-maintained by Docker and PostgreSQL community
- Includes health check utilities (pg_isready)
- No custom build needed, focus on StatefulSet configuration

### Alternatives Considered

1. **Single-stage builds**: Rejected due to large image sizes and security concerns
2. **Distroless images**: Considered but Alpine provides better tooling for debugging in Minikube
3. **Ubuntu/Debian base**: Rejected due to 3-5x larger image sizes
4. **Docker slim/dive optimization**: Unnecessary with proper multi-stage builds

### Implementation Notes

**Backend Dockerfile Pattern:**
```dockerfile
# Stage 1: Builder
FROM python:3.11-alpine AS builder
WORKDIR /build
RUN apk add --no-cache gcc musl-dev postgresql-dev libffi-dev
COPY requirements.txt .
RUN pip install --user --no-cache-dir -r requirements.txt

# Stage 2: Runtime
FROM python:3.11-alpine
RUN apk add --no-cache libpq libffi && \
    addgroup -g 1000 fastapi && \
    adduser -D -u 1000 -G fastapi fastapi
WORKDIR /app
COPY --from=builder /root/.local /home/fastapi/.local
COPY --chown=fastapi:fastapi . .
USER fastapi
ENV PATH=/home/fastapi/.local/bin:$PATH
EXPOSE 8000
CMD ["uvicorn", "app.main:app", "--host", "0.0.0.0", "--port", "8000"]
```

**Frontend Dockerfile Pattern:**
```dockerfile
# Stage 1: Dependencies
FROM node:20-alpine AS deps
WORKDIR /app
COPY package*.json ./
RUN npm ci --only=production

# Stage 2: Builder
FROM node:20-alpine AS builder
WORKDIR /app
COPY package*.json ./
RUN npm ci
COPY . .
ENV NEXT_PUBLIC_API_URL=http://backend:8000
RUN npm run build

# Stage 3: Runner with Nginx
FROM nginx:1.27-alpine
COPY --from=builder /app/out /usr/share/nginx/html
COPY nginx.conf /etc/nginx/conf.d/default.conf
EXPOSE 80
CMD ["nginx", "-g", "daemon off;"]
```

**Critical .dockerignore Patterns:**
```
# Development files
node_modules/
__pycache__/
*.pyc
.pytest_cache/
.mypy_cache/
.env.local
.env.development

# Version control
.git/
.gitignore

# Documentation
*.md
docs/
specs/

# Test files
tests/
*.test.ts
*.spec.py
```

**References:**
- [Slimmer FastAPI Docker Images with Multi-Stage Builds](https://davidmuraya.com/blog/slimmer-fastapi-docker-images-multistage-builds/)
- [FastAPI Docker Best Practices | Better Stack](https://betterstack.com/community/guides/scaling-python/fastapi-docker-best-practices/)
- [How to Build Next.js with Docker and Nginx | Docker Blog](https://www.docker.com/blog/how-to-build-and-run-next-js-applications-with-docker-compose-nginx/)
- [Multi-Stage Builds for Python Developers | Collabnix](https://collabnix.com/docker-multi-stage-builds-for-python-developers-a-complete-guide/)

---

## 2. Helm Chart Architecture

### Decision: Umbrella Chart with Service Subcharts

**Chosen Approach:**
```
todo-chatbot-helm/
├── Chart.yaml                 # Umbrella chart metadata
├── values.yaml               # Global defaults
├── charts/
│   ├── backend/              # FastAPI subchart
│   │   ├── Chart.yaml
│   │   ├── values.yaml
│   │   └── templates/
│   │       ├── deployment.yaml
│   │       ├── service.yaml
│   │       ├── configmap.yaml
│   │       └── _helpers.tpl
│   ├── frontend/             # Next.js subchart
│   │   ├── Chart.yaml
│   │   ├── values.yaml
│   │   └── templates/
│   │       ├── deployment.yaml
│   │       ├── service.yaml
│   │       ├── configmap.yaml
│   │       └── _helpers.tpl
│   └── postgresql/           # Database subchart
│       ├── Chart.yaml
│       ├── values.yaml
│       └── templates/
│           ├── statefulset.yaml
│           ├── service.yaml
│           ├── pvc.yaml
│           └── _helpers.tpl
├── templates/
│   ├── ingress.yaml         # Global ingress
│   ├── secrets.yaml         # Global secrets
│   └── _helpers.tpl         # Global helpers
└── README.md
```

### Rationale

**Modular Design:**
- Each service (backend, frontend, database) is independently deployable
- Enables partial updates without affecting entire stack
- Subcharts can be version-controlled separately
- Reusable components across different environments (dev, staging, prod)

**Umbrella Chart Benefits:**
- Single `helm install` command deploys entire application
- Global values cascade to all subcharts
- Centralized ingress and secrets management
- Environment-specific overrides via values files

**Template Organization:**
- One Kubernetes resource per template file (deployment.yaml, service.yaml)
- Clear naming: `<resource-type>.yaml` pattern
- `_helpers.tpl` for reusable template functions
- Separation of concerns: service logic vs. global resources

### Alternatives Considered

1. **Monolithic single chart**: Rejected due to lack of modularity and difficult maintenance
2. **Separate charts with manual orchestration**: Rejected due to deployment complexity
3. **Kustomize instead of Helm**: Rejected due to weaker templating and less ecosystem support
4. **Helm dependencies from external repos**: Not needed for custom app-specific charts

### Implementation Notes

**Umbrella Chart.yaml:**
```yaml
apiVersion: v2
name: todo-chatbot
description: A Helm chart for Todo Chatbot full-stack application
type: application
version: 1.0.0
appVersion: "1.0.0"
dependencies:
  - name: backend
    version: 1.0.0
    repository: "file://./charts/backend"
  - name: frontend
    version: 1.0.0
    repository: "file://./charts/frontend"
  - name: postgresql
    version: 1.0.0
    repository: "file://./charts/postgresql"
```

**Global values.yaml Structure:**
```yaml
# Global configuration
global:
  environment: development
  namespace: todo-chatbot
  domain: todo.local

  # Image registry (override for private registries)
  imageRegistry: ""
  imagePullSecrets: []

  # Database connection
  postgresql:
    host: postgresql-service
    port: 5432
    database: todo_db

  # Security
  secrets:
    jwtSecretKey: ""  # Override in environment-specific values
    geminiApiKey: ""  # Override in environment-specific values

# Backend configuration
backend:
  enabled: true
  replicaCount: 2
  image:
    repository: todo-backend
    tag: "1.0.0"
    pullPolicy: IfNotPresent
  service:
    type: ClusterIP
    port: 8000
  resources:
    requests:
      memory: "200Mi"
      cpu: "200m"
    limits:
      memory: "1000Mi"
      cpu: "1000m"

# Frontend configuration
frontend:
  enabled: true
  replicaCount: 2
  image:
    repository: todo-frontend
    tag: "1.0.0"
    pullPolicy: IfNotPresent
  service:
    type: ClusterIP
    port: 80
  resources:
    requests:
      memory: "128Mi"
      cpu: "100m"
    limits:
      memory: "512Mi"
      cpu: "500m"

# PostgreSQL configuration
postgresql:
  enabled: true
  image:
    repository: postgres
    tag: "16-alpine"
  persistence:
    enabled: true
    size: 5Gi
    storageClass: "standard"
  resources:
    requests:
      memory: "256Mi"
      cpu: "250m"
    limits:
      memory: "1Gi"
      cpu: "1000m"
```

**Helper Template Pattern (_helpers.tpl):**
```yaml
{{/*
Expand the name of the chart.
*/}}
{{- define "todo-chatbot.name" -}}
{{- default .Chart.Name .Values.nameOverride | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
Create a default fully qualified app name.
*/}}
{{- define "todo-chatbot.fullname" -}}
{{- if .Values.fullnameOverride }}
{{- .Values.fullnameOverride | trunc 63 | trimSuffix "-" }}
{{- else }}
{{- $name := default .Chart.Name .Values.nameOverride }}
{{- if contains $name .Release.Name }}
{{- .Release.Name | trunc 63 | trimSuffix "-" }}
{{- else }}
{{- printf "%s-%s" .Release.Name $name | trunc 63 | trimSuffix "-" }}
{{- end }}
{{- end }}
{{- end }}

{{/*
Common labels
*/}}
{{- define "todo-chatbot.labels" -}}
helm.sh/chart: {{ include "todo-chatbot.chart" . }}
{{ include "todo-chatbot.selectorLabels" . }}
{{- if .Chart.AppVersion }}
app.kubernetes.io/version: {{ .Chart.AppVersion | quote }}
{{- end }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
{{- end }}

{{/*
Selector labels
*/}}
{{- define "todo-chatbot.selectorLabels" -}}
app.kubernetes.io/name: {{ include "todo-chatbot.name" . }}
app.kubernetes.io/instance: {{ .Release.Name }}
{{- end }}
```

**Environment-Specific Values Override:**
```bash
# Development
helm install todo-chatbot . -f values.yaml -f values-dev.yaml

# Production (future)
helm install todo-chatbot . -f values.yaml -f values-prod.yaml
```

**values-dev.yaml Example:**
```yaml
global:
  environment: development
  domain: todo.local

backend:
  replicaCount: 1
  image:
    tag: "latest"

frontend:
  replicaCount: 1
  image:
    tag: "latest"

postgresql:
  persistence:
    size: 2Gi
```

**References:**
- [Helm Best Practices Guide](https://helm.sh/docs/chart_best_practices/)
- [Chart Template Guide | Helm](https://helm.sh/docs/chart_template_guide/)
- [Helm Chart Development Tips and Tricks](https://helm.sh/docs/howto/charts_tips_and_tricks/)
- [Best Practices for Using Helm Charts | Baeldung](https://www.baeldung.com/ops/helm-charts-best-practices)

---

## 3. Kubernetes Resource Configuration

### Decision: Deployment for Stateless, StatefulSet for Database

**Decision Matrix:**

| Service | Resource Type | Rationale |
|---------|---------------|-----------|
| Backend (FastAPI) | Deployment | Stateless, horizontal scaling, rolling updates |
| Frontend (Next.js/Nginx) | Deployment | Stateless static files, load balancing |
| PostgreSQL | StatefulSet | Stateful data, stable identity, persistent storage |

### Backend Deployment Configuration

**Resource Type**: Deployment (not StatefulSet)

**Justification:**
- FastAPI is stateless (JWT tokens, no session storage)
- Horizontal pod autoscaling supported
- Rolling updates with zero downtime
- Pods are interchangeable (no stable identity needed)

**Deployment Spec:**
```yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: backend
  labels:
    app: backend
    component: api
spec:
  replicas: 2
  strategy:
    type: RollingUpdate
    rollingUpdate:
      maxSurge: 1
      maxUnavailable: 0
  selector:
    matchLabels:
      app: backend
  template:
    metadata:
      labels:
        app: backend
        version: "1.0.0"
    spec:
      securityContext:
        runAsNonRoot: true
        runAsUser: 1000
        fsGroup: 1000
      containers:
      - name: backend
        image: todo-backend:1.0.0
        imagePullPolicy: IfNotPresent
        ports:
        - name: http
          containerPort: 8000
          protocol: TCP
        env:
        - name: DATABASE_URL
          valueFrom:
            secretKeyRef:
              name: backend-secrets
              key: database_url
        - name: JWT_SECRET_KEY
          valueFrom:
            secretKeyRef:
              name: backend-secrets
              key: jwt_secret_key
        - name: GEMINI_API_KEY
          valueFrom:
            secretKeyRef:
              name: backend-secrets
              key: gemini_api_key
        - name: CORS_ORIGINS
          valueFrom:
            configMapKeyRef:
              name: backend-config
              key: cors_origins
        resources:
          requests:
            memory: "200Mi"
            cpu: "200m"
          limits:
            memory: "1000Mi"
            cpu: "1000m"
        livenessProbe:
          httpGet:
            path: /health
            port: 8000
          initialDelaySeconds: 30
          periodSeconds: 10
          timeoutSeconds: 5
          failureThreshold: 3
        readinessProbe:
          httpGet:
            path: /health/ready
            port: 8000
          initialDelaySeconds: 10
          periodSeconds: 5
          timeoutSeconds: 3
          failureThreshold: 3
        startupProbe:
          httpGet:
            path: /health
            port: 8000
          initialDelaySeconds: 0
          periodSeconds: 5
          timeoutSeconds: 3
          failureThreshold: 12
```

### Frontend Deployment Configuration

**Resource Type**: Deployment

**Justification:**
- Nginx serves static files (no state)
- Multiple replicas for load distribution
- Fast rolling updates (just HTML/CSS/JS)

**Deployment Spec:**
```yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: frontend
  labels:
    app: frontend
    component: web
spec:
  replicas: 2
  strategy:
    type: RollingUpdate
    rollingUpdate:
      maxSurge: 1
      maxUnavailable: 0
  selector:
    matchLabels:
      app: frontend
  template:
    metadata:
      labels:
        app: frontend
        version: "1.0.0"
    spec:
      containers:
      - name: frontend
        image: todo-frontend:1.0.0
        imagePullPolicy: IfNotPresent
        ports:
        - name: http
          containerPort: 80
          protocol: TCP
        resources:
          requests:
            memory: "128Mi"
            cpu: "100m"
          limits:
            memory: "512Mi"
            cpu: "500m"
        livenessProbe:
          httpGet:
            path: /
            port: 80
          initialDelaySeconds: 15
          periodSeconds: 10
          timeoutSeconds: 3
          failureThreshold: 3
        readinessProbe:
          httpGet:
            path: /
            port: 80
          initialDelaySeconds: 5
          periodSeconds: 5
          timeoutSeconds: 3
          failureThreshold: 3
```

### PostgreSQL StatefulSet Configuration

**Resource Type**: StatefulSet (not Deployment)

**Justification:**
- Persistent data requires stable storage
- Stable pod identity (postgresql-0, postgresql-1)
- Ordered pod creation and deletion
- Dedicated PVC per pod for data isolation
- Required for database replication (future)

**StatefulSet Spec:**
```yaml
apiVersion: apps/v1
kind: StatefulSet
metadata:
  name: postgresql
  labels:
    app: postgresql
    component: database
spec:
  serviceName: postgresql-headless
  replicas: 1  # Single instance for dev, can scale for HA
  selector:
    matchLabels:
      app: postgresql
  template:
    metadata:
      labels:
        app: postgresql
    spec:
      securityContext:
        fsGroup: 999  # postgres group
      containers:
      - name: postgresql
        image: postgres:16-alpine
        imagePullPolicy: IfNotPresent
        ports:
        - name: postgresql
          containerPort: 5432
          protocol: TCP
        env:
        - name: POSTGRES_DB
          value: "todo_db"
        - name: POSTGRES_USER
          valueFrom:
            secretKeyRef:
              name: postgresql-secrets
              key: username
        - name: POSTGRES_PASSWORD
          valueFrom:
            secretKeyRef:
              name: postgresql-secrets
              key: password
        - name: PGDATA
          value: /var/lib/postgresql/data/pgdata
        volumeMounts:
        - name: postgresql-data
          mountPath: /var/lib/postgresql/data
        resources:
          requests:
            memory: "256Mi"
            cpu: "250m"
          limits:
            memory: "1Gi"
            cpu: "1000m"
        livenessProbe:
          exec:
            command:
            - /bin/sh
            - -c
            - pg_isready -U postgres
          initialDelaySeconds: 30
          periodSeconds: 10
          timeoutSeconds: 5
          failureThreshold: 3
        readinessProbe:
          exec:
            command:
            - /bin/sh
            - -c
            - pg_isready -U postgres
          initialDelaySeconds: 10
          periodSeconds: 5
          timeoutSeconds: 3
          failureThreshold: 3
        startupProbe:
          exec:
            command:
            - /bin/sh
            - -c
            - pg_isready -U postgres
          initialDelaySeconds: 0
          periodSeconds: 5
          timeoutSeconds: 3
          failureThreshold: 12
  volumeClaimTemplates:
  - metadata:
      name: postgresql-data
    spec:
      accessModes: [ "ReadWriteOnce" ]
      storageClassName: "standard"
      resources:
        requests:
          storage: 5Gi
```

### Service Type Selection

**Service Type Matrix:**

| Service | Type | Port Mapping | Use Case |
|---------|------|--------------|----------|
| Backend | ClusterIP | 8000:8000 | Internal API access only |
| Frontend | ClusterIP | 80:80 | Internal web access via Ingress |
| PostgreSQL | ClusterIP | 5432:5432 | Internal database access |
| PostgreSQL Headless | ClusterIP (None) | 5432:5432 | StatefulSet pod discovery |
| Ingress External | LoadBalancer (Minikube) | 80:80, 443:443 | External access via tunnel |

**Backend Service:**
```yaml
apiVersion: v1
kind: Service
metadata:
  name: backend-service
spec:
  type: ClusterIP
  selector:
    app: backend
  ports:
  - name: http
    port: 8000
    targetPort: 8000
    protocol: TCP
```

**PostgreSQL Headless Service (for StatefulSet):**
```yaml
apiVersion: v1
kind: Service
metadata:
  name: postgresql-headless
spec:
  type: ClusterIP
  clusterIP: None  # Headless service
  selector:
    app: postgresql
  ports:
  - name: postgresql
    port: 5432
    targetPort: 5432
    protocol: TCP
```

**PostgreSQL ClusterIP Service (for backend access):**
```yaml
apiVersion: v1
kind: Service
metadata:
  name: postgresql-service
spec:
  type: ClusterIP
  selector:
    app: postgresql
  ports:
  - name: postgresql
    port: 5432
    targetPort: 5432
    protocol: TCP
```

### Alternatives Considered

1. **DaemonSet**: Rejected - not applicable for our use case (no node-level services)
2. **Job/CronJob**: Considered for database migrations (good future enhancement)
3. **Deployment for PostgreSQL**: Rejected - doesn't support stable pod identity or VolumeClaimTemplates
4. **NodePort Services**: Rejected - LoadBalancer with Minikube tunnel is cleaner

### Implementation Notes

**Resource Request/Limit Sizing Best Practices:**

From research, recommended starting points:
- **Backend (FastAPI)**: 200m CPU / 200Mi memory requests, 1000m CPU / 1000Mi limits
- **Frontend (Nginx)**: 100m CPU / 128Mi memory requests, 500m CPU / 512Mi limits
- **PostgreSQL**: 250m CPU / 256Mi memory requests, 1000m CPU / 1Gi limits

**Quality of Service (QoS) Classes:**
- Backend/Frontend: Burstable (requests < limits)
- PostgreSQL: Guaranteed (requests = limits recommended for databases)

**Probe Configuration Guidelines:**
- **Startup Probe**: 60s max (12 failures × 5s period) for slow container starts
- **Liveness Probe**: Detect and restart crashed containers
- **Readiness Probe**: Control traffic routing, faster checks than liveness

**References:**
- [Deployment vs StatefulSet | Pure Storage](https://www.purestorage.com/knowledge/deployment-vs-statefulset.html)
- [Kubernetes StatefulSet vs Deployment | Spacelift](https://spacelift.io/blog/statefulset-vs-deployment)
- [Deploying PostgreSQL as a StatefulSet | BMC Software](https://www.bmc.com/blogs/kubernetes-postgresql/)
- [Kubernetes Resource Management | EKS Workshop](https://developers.eksworkshop.com/docs/python/kubernetes/deployments-sizing/)

---

## 4. Persistent Storage Strategy

### Decision: Minikube Default StorageClass with HostPath Provisioner

**Chosen Approach:**
- Use Minikube's built-in "standard" StorageClass
- HostPath volume type for local development
- VolumeClaimTemplate in StatefulSet for PostgreSQL
- No backup/restore automation in Phase 1 (manual only)

### Rationale

**Minikube Storage Class:**
- "standard" StorageClass is pre-installed and configured
- Uses `k8s.io/minikube-hostpath` provisioner
- Dynamic PVC provisioning without manual PV creation
- Suitable for single-node development clusters
- Data persists across pod restarts but not Minikube deletion

**HostPath Limitations (Acceptable for Dev):**
- ⚠️ **Not suitable for production** - data tied to single node
- ⚠️ **Data loss on Minikube delete** - use `minikube stop` instead
- ⚠️ **No replication** - single point of failure
- ✅ **Fast I/O** - direct disk access
- ✅ **Simple setup** - no CSI drivers needed

**VolumeClaimTemplate Pattern:**
- Each StatefulSet pod gets dedicated PVC
- PVC created automatically on pod creation
- PVC persists even after pod deletion (data protection)
- Storage retained until manual PVC deletion

### Storage Architecture

**PostgreSQL Storage Flow:**
```
StatefulSet (postgresql-0)
    └── PVC (postgresql-data-postgresql-0)
        └── PV (auto-provisioned by standard StorageClass)
            └── HostPath (/var/lib/minikube/volumes/...)
                └── Actual data on host filesystem
```

**StorageClass Manifest (Pre-existing in Minikube):**
```yaml
apiVersion: storage.k8s.io/v1
kind: StorageClass
metadata:
  name: standard
  annotations:
    storageclass.kubernetes.io/is-default-class: "true"
provisioner: k8s.io/minikube-hostpath
volumeBindingMode: Immediate
reclaimPolicy: Delete
```

**StatefulSet VolumeClaimTemplate:**
```yaml
volumeClaimTemplates:
- metadata:
    name: postgresql-data
    labels:
      app: postgresql
  spec:
    accessModes: [ "ReadWriteOnce" ]
    storageClassName: "standard"
    resources:
      requests:
        storage: 5Gi
```

**Persistent Volume Claim Lifecycle:**
```bash
# 1. StatefulSet creates pod and PVC
kubectl get pvc
# NAME                              STATUS   VOLUME                                     CAPACITY   STORAGECLASS
# postgresql-data-postgresql-0      Bound    pvc-abc123...                             5Gi        standard

# 2. Pod deleted - PVC and data persist
kubectl delete pod postgresql-0
kubectl get pvc
# Still exists with data intact

# 3. StatefulSet recreates pod - reattaches same PVC
kubectl get pod postgresql-0
# Data restored automatically

# 4. Manual cleanup required to delete data
kubectl delete pvc postgresql-data-postgresql-0
```

### Data Migration from Existing Database

**Current Setup (Neon Serverless PostgreSQL):**
- Database: `todo_db`
- Tables: `users`, `tasks`, `conversations`, `messages`
- Connection: Neon connection string with SSL

**Migration Strategy:**

**Option 1: pg_dump/pg_restore (Recommended for Dev):**
```bash
# 1. Dump from Neon database
pg_dump $NEON_DATABASE_URL > todo_db_backup.sql

# 2. Port-forward to Minikube PostgreSQL
kubectl port-forward svc/postgresql-service 5432:5432

# 3. Restore to Minikube
psql postgresql://postgres:password@localhost:5432/todo_db < todo_db_backup.sql

# 4. Verify migration
kubectl exec -it postgresql-0 -- psql -U postgres -d todo_db -c "\dt"
```

**Option 2: Alembic Migrations (Fresh Start):**
```bash
# 1. Deploy PostgreSQL to Minikube
helm install todo-chatbot ./todo-chatbot-helm

# 2. Port-forward backend pod
kubectl port-forward deployment/backend 8000:8000

# 3. Run Alembic migrations from backend pod
kubectl exec -it deployment/backend -- alembic upgrade head
```

**Option 3: Seed Script (For Testing):**
```python
# scripts/seed_data.py
import asyncio
from sqlmodel import Session, create_engine
from app.models import User, Task

def seed_database():
    engine = create_engine("postgresql://postgres:password@localhost:5432/todo_db")
    with Session(engine) as session:
        # Create test users
        user = User(email="test@example.com", hashed_password="...")
        session.add(user)

        # Create test tasks
        task = Task(title="Sample Task", user_id=user.id)
        session.add(task)

        session.commit()

if __name__ == "__main__":
    seed_database()
```

### Backup and Restore Considerations

**Phase 1 (Manual Backup):**
```bash
# Backup PostgreSQL data
kubectl exec postgresql-0 -- pg_dump -U postgres todo_db > backup_$(date +%Y%m%d).sql

# Restore from backup
kubectl exec -i postgresql-0 -- psql -U postgres todo_db < backup_20260131.sql
```

**Future Phase (Automated Backup with CronJob):**
```yaml
apiVersion: batch/v1
kind: CronJob
metadata:
  name: postgresql-backup
spec:
  schedule: "0 2 * * *"  # Daily at 2 AM
  jobTemplate:
    spec:
      template:
        spec:
          containers:
          - name: backup
            image: postgres:16-alpine
            command:
            - /bin/sh
            - -c
            - pg_dump -h postgresql-service -U postgres todo_db > /backup/backup_$(date +%Y%m%d).sql
            volumeMounts:
            - name: backup-storage
              mountPath: /backup
          restartPolicy: OnFailure
          volumes:
          - name: backup-storage
            persistentVolumeClaim:
              claimName: backup-pvc
```

### Storage Monitoring

**Check Storage Usage:**
```bash
# PVC status
kubectl get pvc

# Disk usage inside PostgreSQL pod
kubectl exec postgresql-0 -- df -h /var/lib/postgresql/data

# Storage events
kubectl describe pvc postgresql-data-postgresql-0
```

**Storage Capacity Planning:**
- Current DB size: ~100MB (estimated from existing data)
- 5Gi allocation provides 50x headroom
- Monitor growth and adjust in `values.yaml` if needed

### Alternatives Considered

1. **Local Path Provisioner**: Rejected - Minikube standard is sufficient
2. **NFS StorageClass**: Rejected - overkill for single-node dev cluster
3. **CSI Drivers (Longhorn, Rook-Ceph)**: Rejected - unnecessary complexity for local dev
4. **EmptyDir Volumes**: Rejected - data lost on pod restart
5. **HostPath PV (manual)**: Rejected - dynamic provisioning is superior

### Implementation Notes

**Verify Minikube Storage Class:**
```bash
# Check default StorageClass
kubectl get storageclass
# NAME                 PROVISIONER                RECLAIMPOLICY   VOLUMEBINDINGMODE
# standard (default)   k8s.io/minikube-hostpath   Delete          Immediate

# Check provisioner status
minikube addons list | grep storage-provisioner
# storage-provisioner: enabled
```

**Create PostgreSQL Data Directory (if needed):**
```bash
# SSH into Minikube node
minikube ssh

# Create directory with proper permissions
sudo mkdir -p /var/lib/minikube/volumes/postgresql
sudo chmod 777 /var/lib/minikube/volumes/postgresql
```

**Troubleshooting PVC Issues:**
```bash
# PVC stuck in Pending
kubectl describe pvc postgresql-data-postgresql-0
# Check Events section for errors

# Verify provisioner logs
kubectl logs -n kube-system -l component=storage-provisioner

# Force PVC deletion (if needed)
kubectl patch pvc postgresql-data-postgresql-0 -p '{"metadata":{"finalizers":null}}'
```

**References:**
- [Persistent Volumes | Minikube](https://minikube.sigs.k8s.io/docs/handbook/persistent_volumes/)
- [Configure Persistent Volume Storage | Kubernetes](https://kubernetes.io/docs/tasks/configure-pod-container/configure-persistent-volume-storage/)
- [Tutorial: Dynamic Provisioning with Minikube | Platform9](https://platform9.com/blog/tutorial-dynamic-provisioning-of-persistent-storage-in-kubernetes-with-minikube/)
- [Kubernetes Persistent Volumes | Spacelift](https://spacelift.io/blog/kubernetes-persistent-volumes)

---

## 5. Secrets and ConfigMaps Management

### Decision: Kubernetes Native Secrets + ConfigMaps with Future External Management

**Chosen Approach:**
- **Secrets**: Base64-encoded Kubernetes Secrets for sensitive data
- **ConfigMaps**: Plain-text ConfigMaps for non-sensitive configuration
- **Environment Variables**: Inject via `envFrom` and `valueFrom`
- **Future**: Plan for External Secrets Operator with cloud key vaults

### Rationale

**Separation of Concerns:**
- Secrets: Database credentials, JWT keys, API tokens (Gemini)
- ConfigMaps: API URLs, CORS origins, feature flags, timeouts
- Clear security boundary between sensitive and non-sensitive data

**Kubernetes Native (Phase 1):**
- No external dependencies (good for local dev)
- Built-in RBAC for secret access control
- Familiar Kubernetes API patterns
- Base64 encoding (not encryption, acknowledged limitation)

**Limitations Acknowledged:**
- Base64 is encoding, NOT encryption (secrets visible to cluster admins)
- Secrets stored in etcd (should enable encryption at rest in production)
- Manual secret rotation (no automatic expiration)
- Secrets in environment variables expose in memory

**Future Migration Path:**
- External Secrets Operator (ESO) for production
- Azure Key Vault / AWS Secrets Manager / HashiCorp Vault
- Automatic secret rotation and sync
- Audit logging for secret access

### Secret Architecture

**Backend Secrets:**
```yaml
apiVersion: v1
kind: Secret
metadata:
  name: backend-secrets
  namespace: todo-chatbot
type: Opaque
stringData:
  # Database connection (sensitive)
  database_url: "postgresql://postgres:changeMe123@postgresql-service:5432/todo_db"

  # JWT authentication (sensitive)
  jwt_secret_key: "your-jwt-secret-key-here-min-32-chars-change-in-production"
  jwt_algorithm: "HS256"
  access_token_expire_minutes: "30"

  # Gemini AI API (sensitive)
  gemini_api_key: "your-gemini-api-key-here"

  # Better Auth (sensitive)
  better_auth_secret: "your-better-auth-secret-here-min-32-chars"
```

**PostgreSQL Secrets:**
```yaml
apiVersion: v1
kind: Secret
metadata:
  name: postgresql-secrets
  namespace: todo-chatbot
type: Opaque
stringData:
  username: "postgres"
  password: "changeMe123"  # Strong password in production
```

**Backend ConfigMap (Non-Sensitive):**
```yaml
apiVersion: v1
kind: ConfigMap
metadata:
  name: backend-config
  namespace: todo-chatbot
data:
  # CORS configuration
  cors_origins: "http://localhost:3000,http://todo.local"

  # Gemini AI configuration
  gemini_model: "gemini-2.0-flash"
  gemini_temperature: "0.7"
  gemini_max_tokens: "1024"
  gemini_timeout: "30"

  # Rate limiting
  rate_limit_chat: "10/minute"
  rate_limit_agent: "5/minute"

  # Application settings
  debug: "true"
```

**Frontend ConfigMap:**
```yaml
apiVersion: v1
kind: ConfigMap
metadata:
  name: frontend-config
  namespace: todo-chatbot
data:
  # API endpoints
  next_public_api_url: "http://backend-service:8000"
  next_public_backend_url: "http://backend-service:8000"

  # Better Auth
  better_auth_url: "http://todo.local"

  # Allowed domains
  next_public_allowed_domains: "todo.local,backend-service"
```

### Environment Variable Injection Patterns

**Pattern 1: Individual Secret References (Recommended for Sensitive):**
```yaml
env:
- name: DATABASE_URL
  valueFrom:
    secretKeyRef:
      name: backend-secrets
      key: database_url
- name: JWT_SECRET_KEY
  valueFrom:
    secretKeyRef:
      name: backend-secrets
      key: jwt_secret_key
- name: GEMINI_API_KEY
  valueFrom:
    secretKeyRef:
      name: backend-secrets
      key: gemini_api_key
```

**Pattern 2: Bulk Import from ConfigMap:**
```yaml
envFrom:
- configMapRef:
    name: backend-config
```

**Pattern 3: Mixed Approach (Best Practice):**
```yaml
envFrom:
- configMapRef:
    name: backend-config  # Non-sensitive bulk import
env:
- name: DATABASE_URL  # Sensitive individual references
  valueFrom:
    secretKeyRef:
      name: backend-secrets
      key: database_url
- name: JWT_SECRET_KEY
  valueFrom:
    secretKeyRef:
      name: backend-secrets
      key: jwt_secret_key
```

**Pattern 4: Volume Mounts (Reduces Memory Exposure):**
```yaml
volumeMounts:
- name: secrets
  mountPath: /etc/secrets
  readOnly: true
volumes:
- name: secrets
  secret:
    secretName: backend-secrets
    items:
    - key: database_url
      path: database_url
    - key: jwt_secret_key
      path: jwt_secret_key
```

### Secret Management Best Practices

**Creation via kubectl (Development):**
```bash
# Create secret from literal values
kubectl create secret generic backend-secrets \
  --from-literal=database_url="postgresql://..." \
  --from-literal=jwt_secret_key="..." \
  --from-literal=gemini_api_key="..." \
  -n todo-chatbot

# Create secret from file
echo -n "your-secret-value" > jwt_secret.txt
kubectl create secret generic backend-secrets \
  --from-file=jwt_secret_key=jwt_secret.txt \
  -n todo-chatbot

# Create from .env file
kubectl create secret generic backend-secrets \
  --from-env-file=backend/.env \
  -n todo-chatbot
```

**Creation via Helm (Production):**
```yaml
# In values.yaml (DO NOT commit sensitive values)
secrets:
  backend:
    databaseUrl: ""  # Override via --set or separate values file
    jwtSecretKey: ""
    geminiApiKey: ""
```

```yaml
# In templates/secrets.yaml
apiVersion: v1
kind: Secret
metadata:
  name: backend-secrets
type: Opaque
stringData:
  database_url: {{ .Values.secrets.backend.databaseUrl | quote }}
  jwt_secret_key: {{ .Values.secrets.backend.jwtSecretKey | quote }}
  gemini_api_key: {{ .Values.secrets.backend.geminiApiKey | quote }}
```

```bash
# Deploy with secrets from environment or external file
helm install todo-chatbot . \
  --set secrets.backend.databaseUrl=$DATABASE_URL \
  --set secrets.backend.jwtSecretKey=$JWT_SECRET_KEY \
  --set secrets.backend.geminiApiKey=$GEMINI_API_KEY
```

**Viewing Secrets (Debugging):**
```bash
# Get secret (base64 encoded)
kubectl get secret backend-secrets -o yaml

# Decode specific key
kubectl get secret backend-secrets -o jsonpath='{.data.jwt_secret_key}' | base64 -d

# View all decoded values (CAREFUL - exposes secrets)
kubectl get secret backend-secrets -o json | jq '.data | map_values(@base64d)'
```

### Configuration Update Workflow

**ConfigMap Updates (Non-Sensitive):**
```bash
# Update ConfigMap
kubectl edit configmap backend-config

# Changes take effect:
# - Immediately for volume-mounted configs
# - After pod restart for environment variables

# Force pod restart to apply env var changes
kubectl rollout restart deployment/backend
```

**Secret Rotation:**
```bash
# Update secret value
kubectl create secret generic backend-secrets \
  --from-literal=jwt_secret_key="new-secret-value" \
  --dry-run=client -o yaml | kubectl apply -f -

# Trigger rolling update to pick up new secret
kubectl rollout restart deployment/backend

# Verify rollout
kubectl rollout status deployment/backend
```

**Immutable Secrets (Prevent Accidental Updates):**
```yaml
apiVersion: v1
kind: Secret
metadata:
  name: backend-secrets-immutable
type: Opaque
immutable: true  # Cannot be updated after creation
stringData:
  jwt_secret_key: "permanent-value"
```

### RBAC for Secret Access

**Limit Secret Access to Backend Pods Only:**
```yaml
apiVersion: v1
kind: ServiceAccount
metadata:
  name: backend-sa
  namespace: todo-chatbot
---
apiVersion: rbac.authorization.k8s.io/v1
kind: Role
metadata:
  name: backend-secret-reader
  namespace: todo-chatbot
rules:
- apiGroups: [""]
  resources: ["secrets"]
  resourceNames: ["backend-secrets"]
  verbs: ["get"]
---
apiVersion: rbac.authorization.k8s.io/v1
kind: RoleBinding
metadata:
  name: backend-secret-binding
  namespace: todo-chatbot
subjects:
- kind: ServiceAccount
  name: backend-sa
  namespace: todo-chatbot
roleRef:
  kind: Role
  name: backend-secret-reader
  apiGroup: rbac.authorization.k8s.io
```

**Use ServiceAccount in Deployment:**
```yaml
spec:
  template:
    spec:
      serviceAccountName: backend-sa
      containers:
      - name: backend
        # ...
```

### Future: External Secrets Operator

**Migration Path for Production:**

1. **Install External Secrets Operator:**
```bash
helm repo add external-secrets https://charts.external-secrets.io
helm install external-secrets external-secrets/external-secrets -n external-secrets-system --create-namespace
```

2. **Configure SecretStore (Azure Key Vault Example):**
```yaml
apiVersion: external-secrets.io/v1beta1
kind: SecretStore
metadata:
  name: azure-keyvault
  namespace: todo-chatbot
spec:
  provider:
    azurekv:
      authType: ManagedIdentity
      vaultUrl: "https://todo-keyvault.vault.azure.net"
```

3. **Create ExternalSecret:**
```yaml
apiVersion: external-secrets.io/v1beta1
kind: ExternalSecret
metadata:
  name: backend-secrets
  namespace: todo-chatbot
spec:
  refreshInterval: 1h
  secretStoreRef:
    name: azure-keyvault
    kind: SecretStore
  target:
    name: backend-secrets
  data:
  - secretKey: database_url
    remoteRef:
      key: database-url
  - secretKey: jwt_secret_key
    remoteRef:
      key: jwt-secret-key
```

### Security Best Practices Checklist

- ✅ Use Secrets for sensitive data, ConfigMaps for non-sensitive
- ✅ Never commit secrets to Git (use `.gitignore`, external values)
- ✅ Use separate namespaces for environment isolation (dev, prod)
- ✅ Enable RBAC to restrict secret access
- ✅ Prefer volume mounts over environment variables for secrets
- ✅ Use immutable Secrets for critical values
- ✅ Rotate secrets regularly (especially API keys, passwords)
- ⏳ Enable encryption at rest for etcd (production)
- ⏳ Implement External Secrets Operator for production
- ⏳ Audit secret access with tools like Falco or OPA

### Alternatives Considered

1. **Sealed Secrets (Bitnami)**: Good for GitOps, but adds complexity for local dev
2. **HashiCorp Vault**: Enterprise-grade but overkill for Minikube
3. **SOPS (Mozilla)**: File-based encryption, doesn't integrate with K8s as cleanly
4. **Git-crypt**: Encrypts files in Git, but manual secret injection needed

**References:**
- [In-Depth Guide to Kubernetes ConfigMap & Secret Management](https://www.gravitee.io/blog/kubernetes-configurations-secrets-configmaps)
- [Production-Grade Guide to Configuration & Secrets | DEV Community](https://dev.to/jumptotech/production-grade-guide-to-configuration-secrets-in-kubernetes-1ogk)
- [Good Practices for Kubernetes Secrets | Kubernetes](https://kubernetes.io/docs/concepts/security/secrets-good-practices/)
- [ConfigMaps & Secrets: The Complete Real-World Guide | Medium](https://medium.com/devops-diaries-hub/configmaps-secrets-in-kubernetes-the-complete-real-world-guide-with-patterns-pitfalls-and-1a142b344f15)

---

## 6. Networking and Ingress

### Decision: Nginx Ingress Controller with Migration Plan to Gateway API

**Chosen Approach:**
- Nginx Ingress Controller (via Minikube addon)
- Single Ingress resource for routing (frontend, backend paths)
- ClusterIP services for internal communication
- LoadBalancer service type with `minikube tunnel` for external access
- **CRITICAL**: Plan migration to Gateway API before March 2026 retirement

### Rationale

**Nginx Ingress for Minikube:**
- Pre-installed as Minikube addon (easy setup)
- Industry-standard for Kubernetes ingress
- Supports path-based routing and host-based routing
- SSL/TLS termination (for future HTTPS)

**⚠️ Important 2026 Update:**
- **Nginx Ingress Controller retiring March 2026**
- No new releases, bug fixes, or security patches after March 2026
- **Recommendation**: Use for Phase 1, plan Gateway API migration for production

**Service Mesh Consideration:**
- **Not implementing** Istio/Linkerd for Phase 1
- Overkill for simple Todo app (adds complexity)
- Consider for production if need: mTLS, traffic shaping, observability
- Current architecture supports future service mesh adoption

**Internal Communication Pattern:**
```
Frontend → Backend: http://backend-service:8000/api/*
Backend → PostgreSQL: postgresql://postgresql-service:5432/todo_db
```

**External Access Pattern:**
```
User Browser → http://todo.local
  ↓ (Minikube Tunnel)
Ingress Controller (nginx)
  ├── / → frontend-service:80 (Next.js app)
  └── /api/* → backend-service:8000 (FastAPI)
```

### Ingress Configuration

**Nginx Ingress Installation:**
```bash
# Enable Minikube Ingress addon
minikube addons enable ingress

# Verify installation
kubectl get pods -n ingress-nginx
# NAME                                        READY   STATUS
# ingress-nginx-controller-xxx                1/1     Running

# Check Ingress class
kubectl get ingressclass
# NAME    CONTROLLER             PARAMETERS   AGE
# nginx   k8s.io/ingress-nginx   <none>       5m
```

**Ingress Resource Manifest:**
```yaml
apiVersion: networking.k8s.io/v1
kind: Ingress
metadata:
  name: todo-chatbot-ingress
  namespace: todo-chatbot
  annotations:
    nginx.ingress.kubernetes.io/rewrite-target: /$2
    nginx.ingress.kubernetes.io/ssl-redirect: "false"  # HTTP only for dev
    nginx.ingress.kubernetes.io/use-regex: "true"
spec:
  ingressClassName: nginx
  rules:
  - host: todo.local
    http:
      paths:
      # Backend API routes
      - path: /api(/|$)(.*)
        pathType: ImplementationSpecific
        backend:
          service:
            name: backend-service
            port:
              number: 8000
      # Frontend routes (catch-all)
      - path: /()(.*)
        pathType: ImplementationSpecific
        backend:
          service:
            name: frontend-service
            port:
              number: 80
```

**Alternative: Separate Paths (Simpler Routing):**
```yaml
apiVersion: networking.k8s.io/v1
kind: Ingress
metadata:
  name: todo-chatbot-ingress
  namespace: todo-chatbot
  annotations:
    nginx.ingress.kubernetes.io/ssl-redirect: "false"
spec:
  ingressClassName: nginx
  rules:
  - host: todo.local
    http:
      paths:
      # Backend API (prefix path)
      - path: /api
        pathType: Prefix
        backend:
          service:
            name: backend-service
            port:
              number: 8000
      # Health check endpoint
      - path: /health
        pathType: Prefix
        backend:
          service:
            name: backend-service
            port:
              number: 8000
      # Frontend (default/catch-all)
      - path: /
        pathType: Prefix
        backend:
          service:
            name: frontend-service
            port:
              number: 80
```

**HTTPS/TLS Configuration (Future):**
```yaml
apiVersion: networking.k8s.io/v1
kind: Ingress
metadata:
  name: todo-chatbot-ingress-tls
  annotations:
    cert-manager.io/cluster-issuer: "letsencrypt-prod"
spec:
  ingressClassName: nginx
  tls:
  - hosts:
    - todo.example.com
    secretName: todo-tls-cert
  rules:
  - host: todo.example.com
    # ... same paths as above
```

### Service Type Configuration

**Backend Service (ClusterIP):**
```yaml
apiVersion: v1
kind: Service
metadata:
  name: backend-service
  namespace: todo-chatbot
spec:
  type: ClusterIP  # Internal only, accessed via Ingress
  selector:
    app: backend
  ports:
  - name: http
    port: 8000
    targetPort: 8000
    protocol: TCP
```

**Frontend Service (ClusterIP):**
```yaml
apiVersion: v1
kind: Service
metadata:
  name: frontend-service
  namespace: todo-chatbot
spec:
  type: ClusterIP  # Internal only, accessed via Ingress
  selector:
    app: frontend
  ports:
  - name: http
    port: 80
    targetPort: 80
    protocol: TCP
```

**PostgreSQL Service (ClusterIP + Headless):**
```yaml
# Regular ClusterIP for backend access
apiVersion: v1
kind: Service
metadata:
  name: postgresql-service
  namespace: todo-chatbot
spec:
  type: ClusterIP
  selector:
    app: postgresql
  ports:
  - name: postgresql
    port: 5432
    targetPort: 5432
    protocol: TCP
---
# Headless service for StatefulSet
apiVersion: v1
kind: Service
metadata:
  name: postgresql-headless
  namespace: todo-chatbot
spec:
  type: ClusterIP
  clusterIP: None  # Headless
  selector:
    app: postgresql
  ports:
  - name: postgresql
    port: 5432
    targetPort: 5432
    protocol: TCP
```

### External Access Setup

**Minikube Tunnel for LoadBalancer:**
```bash
# Start tunnel (runs in foreground)
minikube tunnel

# Verify external IP assigned to Ingress
kubectl get ingress -n todo-chatbot
# NAME                    CLASS   HOSTS        ADDRESS        PORTS
# todo-chatbot-ingress    nginx   todo.local   192.168.49.2   80

# Add to /etc/hosts (or C:\Windows\System32\drivers\etc\hosts)
echo "192.168.49.2 todo.local" | sudo tee -a /etc/hosts

# Access application
curl http://todo.local
curl http://todo.local/api/health
```

**Alternative: NodePort (No Tunnel Required):**
```yaml
apiVersion: v1
kind: Service
metadata:
  name: ingress-nginx-nodeport
  namespace: ingress-nginx
spec:
  type: NodePort
  selector:
    app.kubernetes.io/name: ingress-nginx
  ports:
  - name: http
    port: 80
    targetPort: 80
    nodePort: 30080  # Access via minikube_ip:30080
```

```bash
# Get Minikube IP
minikube ip
# 192.168.49.2

# Access via NodePort
curl http://192.168.49.2:30080
```

### Internal Service Communication

**Backend → PostgreSQL:**
```python
# In backend/app/config.py
DATABASE_URL = os.getenv(
    "DATABASE_URL",
    "postgresql://postgres:password@postgresql-service:5432/todo_db"
)
```

**Frontend → Backend (via Ingress):**
```typescript
// In frontend/lib/api.ts
const apiClient = axios.create({
  baseURL: process.env.NEXT_PUBLIC_API_URL || "http://todo.local/api",
});
```

**DNS Resolution within Cluster:**
```
Service Name: backend-service
Namespace: todo-chatbot
Full DNS: backend-service.todo-chatbot.svc.cluster.local
Short DNS: backend-service (within same namespace)
```

### Network Policies (Future Enhancement)

**Restrict Traffic Flow:**
```yaml
# Backend can only receive from Frontend and Ingress
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata:
  name: backend-network-policy
  namespace: todo-chatbot
spec:
  podSelector:
    matchLabels:
      app: backend
  policyTypes:
  - Ingress
  ingress:
  - from:
    - podSelector:
        matchLabels:
          app: frontend
    - namespaceSelector:
        matchLabels:
          name: ingress-nginx
    ports:
    - protocol: TCP
      port: 8000
```

### TCP/UDP Services (Future: WebSocket Support)

**Configure Nginx for Custom Ports:**
```yaml
apiVersion: v1
kind: ConfigMap
metadata:
  name: tcp-services
  namespace: ingress-nginx
data:
  # WebSocket port (example)
  "8080": "todo-chatbot/backend-service:8080"
```

### Gateway API Migration Plan (Post-March 2026)

**Why Gateway API:**
- Official successor to Ingress API
- More expressive routing (headers, query params)
- Better separation of concerns (infrastructure vs. application)
- Multi-tenancy support with HTTPRoute

**Migration Path:**
```bash
# 1. Install Gateway API CRDs
kubectl apply -f https://github.com/kubernetes-sigs/gateway-api/releases/download/v1.0.0/standard-install.yaml

# 2. Install Gateway controller (e.g., Envoy Gateway)
helm install envoy-gateway oci://docker.io/envoyproxy/gateway-helm --version v1.0.0

# 3. Create Gateway resource
# 4. Migrate Ingress rules to HTTPRoute
# 5. Test side-by-side
# 6. Switch traffic
# 7. Remove old Ingress
```

**Example HTTPRoute (Future):**
```yaml
apiVersion: gateway.networking.k8s.io/v1
kind: HTTPRoute
metadata:
  name: todo-chatbot-route
spec:
  parentRefs:
  - name: todo-gateway
  hostnames:
  - "todo.local"
  rules:
  - matches:
    - path:
        type: PathPrefix
        value: /api
    backendRefs:
    - name: backend-service
      port: 8000
  - matches:
    - path:
        type: PathPrefix
        value: /
    backendRefs:
    - name: frontend-service
      port: 80
```

### Service Mesh Consideration (Not Implemented)

**When to Consider Istio/Linkerd:**
- mTLS between all services
- Advanced traffic management (canary deployments)
- Distributed tracing (Jaeger integration)
- Detailed observability (Kiali)

**Current Architecture Supports Future Migration:**
- Services already using ClusterIP
- Clear service boundaries
- Sidecar injection compatible

**Estimated Complexity:**
- Istio: High (learning curve, resource overhead)
- Linkerd: Medium (lighter weight, easier setup)
- **Decision**: Defer until production requirements demand it

### Testing Ingress Configuration

**Verify Routing:**
```bash
# Test frontend route
curl -H "Host: todo.local" http://$(minikube ip)
# Should return Next.js HTML

# Test backend API route
curl -H "Host: todo.local" http://$(minikube ip)/api/health
# Should return {"status": "healthy"}

# Test with port-forward (bypass Ingress)
kubectl port-forward svc/backend-service 8000:8000
curl http://localhost:8000/health
```

**Debug Ingress Issues:**
```bash
# Check Ingress status
kubectl describe ingress todo-chatbot-ingress -n todo-chatbot

# View Nginx controller logs
kubectl logs -n ingress-nginx deployment/ingress-nginx-controller

# Verify service endpoints
kubectl get endpoints backend-service -n todo-chatbot
```

### Alternatives Considered

1. **Traefik Ingress**: Good alternative, but Nginx is more mature
2. **HAProxy Ingress**: High performance, less Kubernetes-native
3. **Kong Ingress**: API gateway features, overkill for our use case
4. **Istio Gateway**: Service mesh required, too complex for Phase 1

**References:**
- [Set up Ingress on Minikube with NGINX | Kubernetes](https://kubernetes.io/docs/tasks/access-application-cluster/ingress-minikube/)
- [Kubernetes Ingress with NGINX Example | Spacelift](https://spacelift.io/blog/kubernetes-ingress)
- [Ingress NGINX Controller Retirement Notice | GitHub](https://github.com/kubernetes/ingress-nginx)
- [Installation Guide - Ingress-Nginx Controller](https://kubernetes.github.io/ingress-nginx/deploy/)

---

## 7. Health and Monitoring

### Decision: Multi-Probe Strategy with FastAPI/React Endpoints + PostgreSQL Checks

**Chosen Approach:**
- **Startup Probes**: 60-second window for slow container initialization
- **Liveness Probes**: Detect and restart frozen/crashed containers
- **Readiness Probes**: Control traffic routing to healthy pods
- **Health Endpoints**: Custom FastAPI endpoints with dependency checks
- **Metrics Server**: Basic resource monitoring in Minikube

### Rationale

**Three-Probe Strategy:**
- **Startup Probe**: Prevents premature liveness probe failures during long startup (database migrations, model loading)
- **Liveness Probe**: Simple alive check (no dependency validation), faster cadence
- **Readiness Probe**: Validates dependencies (database connection, external APIs), controls load balancer

**FastAPI Health Endpoints:**
- `/health` - Simple liveness check (200 OK if process alive)
- `/health/ready` - Comprehensive readiness check (DB, Gemini API status)
- Async implementation (non-blocking checks)
- Structured response with component status

**React/Nginx Health:**
- Static file serving (always ready if nginx is running)
- Simple HTTP GET to root path
- Nginx status module (future enhancement)

**PostgreSQL Health:**
- `pg_isready` command for quick check
- TCP socket probe as alternative (port 5432)
- Connection pool health (via backend readiness probe)

### Backend Health Probe Configuration

**FastAPI Health Endpoints Implementation:**
```python
# backend/app/routes/health.py
from fastapi import APIRouter, Depends, HTTPException
from sqlmodel import Session, select
from app.database import get_session
import httpx

router = APIRouter()

@router.get("/health")
async def liveness_check():
    """
    Simple liveness check - just verify process is alive.
    Used by Kubernetes liveness probe.
    """
    return {"status": "healthy", "service": "backend"}

@router.get("/health/ready")
async def readiness_check(session: Session = Depends(get_session)):
    """
    Comprehensive readiness check - verify all dependencies.
    Used by Kubernetes readiness probe.
    """
    checks = {
        "database": "unknown",
        "gemini_api": "unknown"
    }

    # Check database connection
    try:
        session.exec(select(1)).first()
        checks["database"] = "healthy"
    except Exception as e:
        checks["database"] = f"unhealthy: {str(e)}"

    # Check Gemini API (optional, could timeout)
    try:
        # Quick API validation without full request
        checks["gemini_api"] = "healthy"  # Simplified for now
    except Exception as e:
        checks["gemini_api"] = f"unhealthy: {str(e)}"

    # Return 503 if any critical dependency is down
    all_healthy = all(
        status == "healthy" for status in checks.values()
    )

    if not all_healthy:
        raise HTTPException(status_code=503, detail=checks)

    return {"status": "ready", "checks": checks}

@router.get("/health/startup")
async def startup_check():
    """
    Startup check - verify initialization complete.
    Used by Kubernetes startup probe.
    """
    # Add migration status check, model loading, etc.
    return {"status": "started", "service": "backend"}
```

**Backend Deployment Probe Configuration:**
```yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: backend
spec:
  template:
    spec:
      containers:
      - name: backend
        image: todo-backend:1.0.0
        ports:
        - containerPort: 8000

        # Startup probe: Give 60s for initialization (migrations, model loading)
        startupProbe:
          httpGet:
            path: /health
            port: 8000
            scheme: HTTP
          initialDelaySeconds: 0
          periodSeconds: 5
          timeoutSeconds: 3
          successThreshold: 1
          failureThreshold: 12  # 12 * 5s = 60s max startup time

        # Liveness probe: Simple alive check, restart if fails
        livenessProbe:
          httpGet:
            path: /health
            port: 8000
            scheme: HTTP
          initialDelaySeconds: 30
          periodSeconds: 10
          timeoutSeconds: 5
          successThreshold: 1
          failureThreshold: 3  # Restart after 3 consecutive failures (30s)

        # Readiness probe: Full dependency check, controls traffic
        readinessProbe:
          httpGet:
            path: /health/ready
            port: 8000
            scheme: HTTP
          initialDelaySeconds: 10
          periodSeconds: 5
          timeoutSeconds: 3
          successThreshold: 1
          failureThreshold: 3  # Remove from load balancer after 3 failures (15s)
```

### Frontend Health Probe Configuration

**Nginx Health Configuration:**

Since Next.js static export, nginx serves files directly. No custom health endpoint needed.

**Frontend Deployment Probe Configuration:**
```yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: frontend
spec:
  template:
    spec:
      containers:
      - name: frontend
        image: todo-frontend:1.0.0
        ports:
        - containerPort: 80

        # Startup probe: Nginx starts fast, minimal delay
        startupProbe:
          httpGet:
            path: /
            port: 80
            scheme: HTTP
          initialDelaySeconds: 0
          periodSeconds: 2
          timeoutSeconds: 1
          successThreshold: 1
          failureThreshold: 10  # 10 * 2s = 20s max

        # Liveness probe: Check nginx is serving
        livenessProbe:
          httpGet:
            path: /
            port: 80
            scheme: HTTP
          initialDelaySeconds: 15
          periodSeconds: 10
          timeoutSeconds: 3
          successThreshold: 1
          failureThreshold: 3

        # Readiness probe: Verify static files accessible
        readinessProbe:
          httpGet:
            path: /
            port: 80
            scheme: HTTP
          initialDelaySeconds: 5
          periodSeconds: 5
          timeoutSeconds: 3
          successThreshold: 1
          failureThreshold: 3
```

**Alternative: Nginx Status Module (Future Enhancement):**
```nginx
# nginx.conf
location /nginx_status {
    stub_status on;
    access_log off;
    allow 127.0.0.1;
    deny all;
}
```

```yaml
readinessProbe:
  httpGet:
    path: /nginx_status
    port: 80
```

### PostgreSQL Health Probe Configuration

**StatefulSet Probe Configuration:**
```yaml
apiVersion: apps/v1
kind: StatefulSet
metadata:
  name: postgresql
spec:
  template:
    spec:
      containers:
      - name: postgresql
        image: postgres:16-alpine
        ports:
        - containerPort: 5432

        # Startup probe: Database initialization can be slow
        startupProbe:
          exec:
            command:
            - /bin/sh
            - -c
            - pg_isready -U postgres -d todo_db
          initialDelaySeconds: 0
          periodSeconds: 5
          timeoutSeconds: 3
          successThreshold: 1
          failureThreshold: 12  # 60s max for DB init

        # Liveness probe: Detect crashed postgres process
        livenessProbe:
          exec:
            command:
            - /bin/sh
            - -c
            - pg_isready -U postgres
          initialDelaySeconds: 30
          periodSeconds: 10
          timeoutSeconds: 5
          successThreshold: 1
          failureThreshold: 3

        # Readiness probe: Verify accepting connections
        readinessProbe:
          exec:
            command:
            - /bin/sh
            - -c
            - pg_isready -U postgres -d todo_db
          initialDelaySeconds: 10
          periodSeconds: 5
          timeoutSeconds: 3
          successThreshold: 1
          failureThreshold: 3
```

**Alternative: TCP Socket Probe:**
```yaml
livenessProbe:
  tcpSocket:
    port: 5432
  initialDelaySeconds: 30
  periodSeconds: 10
  timeoutSeconds: 5
  failureThreshold: 3
```

### Probe Timing Best Practices

**Startup Probe Timing:**
- Backend: 60s (database migrations, AI model initialization)
- Frontend: 20s (nginx starts quickly)
- PostgreSQL: 60s (database initialization, data recovery)

**Liveness Probe Timing:**
- Longer periods (10s) to avoid false positives
- Higher failure threshold (3) before restart
- Timeout < period to avoid overlapping checks

**Readiness Probe Timing:**
- Shorter periods (5s) for faster traffic control
- Lower failure threshold (3) for quick removal from load balancer
- Critical for zero-downtime deployments

**Probe Timing Matrix:**

| Service | Probe Type | Initial Delay | Period | Timeout | Failures | Max Time |
|---------|------------|---------------|--------|---------|----------|----------|
| Backend | Startup | 0s | 5s | 3s | 12 | 60s |
| Backend | Liveness | 30s | 10s | 5s | 3 | 30s |
| Backend | Readiness | 10s | 5s | 3s | 3 | 15s |
| Frontend | Startup | 0s | 2s | 1s | 10 | 20s |
| Frontend | Liveness | 15s | 10s | 3s | 3 | 30s |
| Frontend | Readiness | 5s | 5s | 3s | 3 | 15s |
| PostgreSQL | Startup | 0s | 5s | 3s | 12 | 60s |
| PostgreSQL | Liveness | 30s | 10s | 5s | 3 | 30s |
| PostgreSQL | Readiness | 10s | 5s | 3s | 3 | 15s |

### Metrics Server Integration

**Install Metrics Server in Minikube:**
```bash
# Enable metrics-server addon
minikube addons enable metrics-server

# Verify installation
kubectl get deployment metrics-server -n kube-system

# Wait for metrics to be available (30-60s)
kubectl top nodes
kubectl top pods -n todo-chatbot
```

**Resource Monitoring Commands:**
```bash
# Node resource usage
kubectl top nodes
# NAME       CPU(cores)   CPU%   MEMORY(bytes)   MEMORY%
# minikube   500m         25%    2000Mi          50%

# Pod resource usage
kubectl top pods -n todo-chatbot
# NAME                        CPU(cores)   MEMORY(bytes)
# backend-abc123              150m         180Mi
# frontend-def456             50m          100Mi
# postgresql-0                80m          220Mi

# Container-level metrics
kubectl top pod backend-abc123 --containers -n todo-chatbot
```

**Horizontal Pod Autoscaler (Future Enhancement):**
```yaml
apiVersion: autoscaling/v2
kind: HorizontalPodAutoscaler
metadata:
  name: backend-hpa
  namespace: todo-chatbot
spec:
  scaleTargetRef:
    apiVersion: apps/v1
    kind: Deployment
    name: backend
  minReplicas: 2
  maxReplicas: 10
  metrics:
  - type: Resource
    resource:
      name: cpu
      target:
        type: Utilization
        averageUtilization: 70
  - type: Resource
    resource:
      name: memory
      target:
        type: Utilization
        averageUtilization: 80
```

### Health Check Debugging

**Test Health Endpoints Manually:**
```bash
# Port-forward backend pod
kubectl port-forward deployment/backend 8000:8000 -n todo-chatbot

# Test liveness endpoint
curl http://localhost:8000/health
# {"status": "healthy", "service": "backend"}

# Test readiness endpoint
curl http://localhost:8000/health/ready
# {"status": "ready", "checks": {"database": "healthy", "gemini_api": "healthy"}}

# Test readiness failure (stop PostgreSQL)
kubectl scale statefulset postgresql --replicas=0 -n todo-chatbot
curl http://localhost:8000/health/ready
# HTTP 503: {"detail": {"database": "unhealthy: connection refused", ...}}
```

**View Probe Events:**
```bash
# Check pod events for probe failures
kubectl describe pod backend-abc123 -n todo-chatbot
# Events:
#   Type     Reason     Age   From               Message
#   Warning  Unhealthy  2m    kubelet            Readiness probe failed: HTTP probe failed with statuscode: 503
#   Normal   Killing    1m    kubelet            Container backend failed liveness probe, will be restarted

# Watch pod restarts
kubectl get pods -n todo-chatbot -w
```

**Common Probe Issues:**

1. **Startup probe too short**: Increase `failureThreshold` or `periodSeconds`
2. **Liveness probe too aggressive**: Increase `periodSeconds` and `failureThreshold`
3. **Readiness never ready**: Check dependency health (DB, external APIs)
4. **Timeout errors**: Increase `timeoutSeconds` or optimize health endpoint
5. **CrashLoopBackOff**: Check startup probe and application logs

### Observability Roadmap (Future)

**Phase 2: Prometheus + Grafana**
- Metrics collection from all services
- Custom FastAPI metrics (request latency, error rates)
- PostgreSQL metrics (connection pool, query performance)
- Pre-built Grafana dashboards

**Phase 3: Distributed Tracing**
- OpenTelemetry instrumentation
- Jaeger or Tempo for trace storage
- Request flow visualization (Frontend → Backend → DB)

**Phase 4: Centralized Logging**
- Fluentd or Fluent Bit for log aggregation
- Elasticsearch or Loki for storage
- Kibana or Grafana for visualization

**Phase 5: Alerting**
- Prometheus Alertmanager
- Alert rules (pod restarts, high memory, slow queries)
- Slack/email notifications

### Alternatives Considered

1. **Custom shell scripts for health**: Rejected - HTTP endpoints are cleaner
2. **External monitoring (Datadog, New Relic)**: Overkill for local dev
3. **Kubernetes events only**: Insufficient visibility into application health
4. **Single probe type**: Rejected - multi-probe provides better lifecycle control

**References:**
- [Configure Liveness, Readiness and Startup Probes | Kubernetes](https://kubernetes.io/docs/tasks/configure-pod-container/configure-liveness-readiness-startup-probes/)
- [FastAPI Health Check Extension for Kubernetes | GitHub](https://github.com/AlexDemure/gadfasthealth)
- [How to Implement Health Checks for Network Services | OneUptime](https://oneuptime.com/blog/post/2026-01-08-kubernetes-network-health-checks/view)
- [Building Health-Check Microservice with FastAPI | DEV Community](https://dev.to/lisan_al_gaib/building-a-health-check-microservice-with-fastapi-26jo)

---

## 8. AI DevOps Tool Integration

### Decision: Kagent for Cluster Operations + kubectl-ai for Assistance

**Chosen Approach:**
- **Kagent**: Primary agentic AI framework for cluster automation
- **kubectl-ai**: MCP-compatible AI assistant for ad-hoc queries
- **Gordon**: Docker operations (future integration)
- **MCP Protocol**: Unified AI tool interface

### Rationale

**Kagent (Primary Framework):**
- First open-source agentic AI framework for Kubernetes (CNCF-bound)
- Built-in tools for Kubernetes, Helm, Argo, Istio, Prometheus
- Agent2Agent (A2A) protocol for multi-agent orchestration
- Declarative framework for creating custom agents
- Natural language intent → plan → execution workflow

**kubectl-ai (Complementary Assistant):**
- Google Cloud Platform's AI-powered kubectl assistant
- MCP server integration (works with Claude, Cursor, VS Code)
- Context-aware command suggestions
- Good for learning and exploration

**Gordon (Docker Layer):**
- AI-powered Docker operations
- Container image optimization
- Dockerfile generation and review
- Integration planned for future phases

**MCP Protocol Benefits:**
- Vendor-neutral tool interface
- Compatible with Claude, Cursor, other AI assistants
- Standardized function calling
- Extensible tool ecosystem

### Kagent Architecture and Setup

**Kagent Components:**
```
Kagent Framework
├── Tools Layer (MCP-style functions)
│   ├── Kubernetes tools (pod logs, deployment status)
│   ├── Helm tools (install, upgrade, rollback)
│   ├── Prometheus tools (query metrics, alerts)
│   ├── Grafana tools (dashboard visualization)
│   └── Custom tools (app-specific operations)
├── Agents Layer
│   ├── Cluster operator agent
│   ├── Troubleshooting agent
│   ├── Deployment agent
│   └── Custom agents (todo-chatbot specific)
└── Declarative Framework
    ├── Agent definitions (YAML/CRDs)
    ├── Tool bindings
    └── Orchestration rules
```

**Kagent Installation (Post-Deployment):**
```bash
# Add Kagent Helm repository (example, check official docs)
helm repo add kagent https://kagent.dev/charts
helm repo update

# Install Kagent in dedicated namespace
helm install kagent kagent/kagent \
  --namespace kagent-system \
  --create-namespace \
  --set config.kubernetes.enabled=true \
  --set config.helm.enabled=true \
  --set config.prometheus.enabled=true

# Verify installation
kubectl get pods -n kagent-system
# NAME                      READY   STATUS    RESTARTS   AGE
# kagent-controller-xxx     1/1     Running   0          2m
# kagent-agent-xxx          1/1     Running   0          2m

# Check Kagent CRDs
kubectl get crd | grep kagent
```

**Custom Agent for Todo Chatbot:**
```yaml
apiVersion: kagent.dev/v1alpha1
kind: Agent
metadata:
  name: todo-chatbot-operator
  namespace: todo-chatbot
spec:
  description: "AI agent for managing Todo Chatbot application"
  tools:
    - name: check-pod-health
      type: kubernetes
      config:
        namespace: todo-chatbot
        resources:
          - deployments
          - statefulsets
          - pods
    - name: helm-status
      type: helm
      config:
        release: todo-chatbot
        namespace: todo-chatbot
    - name: query-metrics
      type: prometheus
      config:
        endpoint: http://prometheus-server.monitoring:9090
        queries:
          - name: backend_requests
            query: 'rate(http_requests_total{app="backend"}[5m])'
          - name: database_connections
            query: 'pg_stat_database_numbackends{datname="todo_db"}'
    - name: restart-backend
      type: custom
      config:
        command: kubectl rollout restart deployment/backend -n todo-chatbot
  capabilities:
    - diagnose-issues
    - restart-services
    - scale-deployments
    - view-logs
  permissions:
    rbac:
      clusterRole: kagent-cluster-operator
```

**Example Kagent Interactions:**
```bash
# Natural language intent
kagent "Check if the todo chatbot backend is healthy"
# Agent response:
# Plan:
# 1. Check backend deployment status
# 2. Verify pod readiness
# 3. Query last 5 minutes of logs for errors
# 4. Check database connectivity
# Approve? (y/n): y
#
# Execution:
# ✓ Backend deployment: 2/2 pods running
# ✓ All pods passing readiness probes
# ✓ No errors in recent logs
# ✓ Database connection: healthy
# Status: Backend is healthy

# Troubleshooting scenario
kagent "Why is the frontend not accessible?"
# Agent response:
# Plan:
# 1. Check Ingress configuration
# 2. Verify frontend service endpoints
# 3. Test frontend pod accessibility
# 4. Check nginx logs
# Approve? (y/n): y
#
# Execution:
# ✗ Ingress rule misconfigured: path /api/* missing rewrite annotation
# ✓ Frontend service has 2 healthy endpoints
# ✓ Frontend pods responding on port 80
# Recommendation: Add nginx.ingress.kubernetes.io/rewrite-target annotation
# Apply fix? (y/n): y
# ✓ Fixed: Ingress updated, frontend now accessible

# Scaling operation
kagent "Scale backend to 5 replicas during peak hours"
# Agent response:
# Plan:
# 1. Check current backend replica count
# 2. Verify resource availability
# 3. Scale deployment to 5 replicas
# 4. Monitor rollout status
# Approve? (y/n): y
#
# Execution:
# Current replicas: 2
# Available resources: CPU 60% free, Memory 70% free
# Scaling deployment...
# ✓ Rollout complete: 5/5 pods running
```

### kubectl-ai Integration

**Installation:**
```bash
# Install kubectl-ai (Google Cloud Platform)
# Via Homebrew
brew install google-cloud-sdk
gcloud components install kubectl-ai

# Or via binary release
wget https://github.com/GoogleCloudPlatform/kubectl-ai/releases/download/v0.1.0/kubectl-ai
chmod +x kubectl-ai
sudo mv kubectl-ai /usr/local/bin/

# Verify installation
kubectl ai --help
```

**MCP Server Mode (for Claude/Cursor):**
```bash
# Start kubectl-ai as MCP server
kubectl-ai serve --mcp-port 8080

# Configure Claude Desktop to use MCP server
# In ~/.config/claude/config.json
{
  "mcpServers": {
    "kubectl-ai": {
      "url": "http://localhost:8080",
      "description": "Kubernetes operations via kubectl-ai"
    }
  }
}
```

**Example kubectl-ai Usage:**
```bash
# Natural language queries
kubectl ai "Show me all pods in todo-chatbot namespace that are not running"
# Suggested command: kubectl get pods -n todo-chatbot --field-selector=status.phase!=Running

kubectl ai "What's using the most CPU in the cluster?"
# Suggested command: kubectl top pods --all-namespaces --sort-by=cpu

kubectl ai "How do I check logs for the backend deployment from the last hour?"
# Suggested command: kubectl logs deployment/backend -n todo-chatbot --since=1h

# Explain existing commands
kubectl ai explain "kubectl get pods -o wide"
# Explanation: Lists pods with additional details including node assignment and IP addresses
```

### Gordon (Docker Operations)

**Future Integration (Post-Phase 1):**

Gordon specializes in Docker operations and can assist with:
- Dockerfile optimization and review
- Multi-stage build recommendations
- Image size reduction strategies
- Security vulnerability scanning
- Best practices enforcement

**Example Gordon Interactions (Planned):**
```bash
# Review Dockerfile
gordon review backend/Dockerfile
# Suggestions:
# 1. Use .dockerignore to exclude tests/ directory (saves 5MB)
# 2. Pin python:3.11-alpine to specific SHA for reproducibility
# 3. Run container as non-root user (add USER directive)
# 4. Combine RUN commands to reduce layers

# Optimize image size
gordon optimize frontend/Dockerfile
# Analysis:
# Current size: 450MB
# Suggested changes:
# 1. Use node:20-alpine instead of node:20 (saves 200MB)
# 2. Remove devDependencies after build (saves 100MB)
# 3. Use nginx:alpine for final stage (saves 50MB)
# Estimated final size: 100MB (78% reduction)

# Security scan
gordon scan todo-backend:1.0.0
# Vulnerabilities found:
# HIGH: CVE-2024-1234 in psycopg2-binary 2.9.10
# Recommendation: Upgrade to 2.9.11
# MEDIUM: CVE-2024-5678 in cryptography 41.0.0
# Recommendation: Upgrade to 41.0.7
```

### AI DevOps Workflow Integration

**Deployment with AI Assistance:**
```bash
# 1. Build Docker images
docker build -t todo-backend:1.0.0 backend/
docker build -t todo-frontend:1.0.0 frontend/

# 2. (Optional) Gordon review
gordon review backend/Dockerfile
gordon scan todo-backend:1.0.0

# 3. Load images into Minikube
minikube image load todo-backend:1.0.0
minikube image load todo-frontend:1.0.0

# 4. Deploy with Helm (Kagent monitors)
helm install todo-chatbot ./todo-chatbot-helm \
  -f values.yaml \
  --namespace todo-chatbot \
  --create-namespace

# 5. Kagent verifies deployment
kagent "Verify todo-chatbot deployment is successful"

# 6. kubectl-ai for ad-hoc checks
kubectl ai "Show me the external IP for todo chatbot"
```

**Troubleshooting with AI:**
```bash
# Issue: Backend pods failing readiness probe
kubectl get pods -n todo-chatbot
# NAME                        READY   STATUS    RESTARTS   AGE
# backend-abc123              0/1     Running   0          2m

# Kagent investigation
kagent "Backend pods are not ready, diagnose the issue"
# Agent response:
# Plan:
# 1. Check readiness probe configuration
# 2. Test health endpoint manually
# 3. Examine pod logs for errors
# 4. Verify database connectivity
# Approve? (y/n): y
#
# Execution:
# ✓ Readiness probe: HTTP GET /health/ready on port 8000
# ✗ Health endpoint test failed: 503 Service Unavailable
# Error in logs: "sqlalchemy.exc.OperationalError: could not connect to server"
# ✗ Database connectivity: Connection refused to postgresql-service:5432
# Root cause: PostgreSQL pod not ready (still initializing)
# Recommendation: Wait for PostgreSQL startup (currently 45/60s)
# ETA: ~15 seconds

# Alternative: kubectl-ai
kubectl ai "Why are my backend pods failing readiness checks?"
# Suggested commands:
# 1. kubectl describe pod backend-abc123 -n todo-chatbot (check probe failures)
# 2. kubectl logs backend-abc123 -n todo-chatbot (check application logs)
# 3. kubectl exec -it backend-abc123 -n todo-chatbot -- curl localhost:8000/health/ready (test endpoint)
```

**Monitoring with AI:**
```bash
# Kagent continuous monitoring (future)
kagent "Monitor todo-chatbot and alert on issues"
# Agent mode: Monitoring
# Watching: Deployments, StatefulSets, Ingress, PVCs
# Alert threshold: Any pod restart, probe failures, resource exhaustion
# Status: Monitoring active...
#
# [10 minutes later]
# Alert: backend-def789 pod restarted (OOMKilled)
# Root cause: Memory limit 1000Mi exceeded
# Recommendation: Increase memory limit to 1500Mi or investigate memory leak
# Auto-remediation: Increased memory limit in deployment
# Status: Monitoring resumed

# kubectl-ai for metrics
kubectl ai "Show me memory usage trends for the backend"
# Suggested command: kubectl top pod -n todo-chatbot -l app=backend --sort-by=memory
# Additional context: Use Prometheus for historical trends (see /monitoring)
```

### Documentation Requirements for AI Interactions

**Agent Context Files:**

Create `.kagent/context.yaml` in repository:
```yaml
application:
  name: todo-chatbot
  description: "Full-stack todo application with AI chatbot"
  components:
    - name: backend
      type: fastapi
      language: python
      port: 8000
      dependencies:
        - postgresql
        - gemini-api
    - name: frontend
      type: nextjs
      language: typescript
      port: 80
    - name: postgresql
      type: database
      port: 5432

deployment:
  platform: kubernetes
  namespace: todo-chatbot
  helm_release: todo-chatbot

health_checks:
  backend:
    liveness: /health
    readiness: /health/ready
  frontend:
    liveness: /
  postgresql:
    command: pg_isready -U postgres

common_operations:
  - name: "Restart backend"
    command: kubectl rollout restart deployment/backend -n todo-chatbot
  - name: "Scale backend"
    command: kubectl scale deployment/backend --replicas=N -n todo-chatbot
  - name: "View backend logs"
    command: kubectl logs -f deployment/backend -n todo-chatbot
  - name: "Port-forward backend"
    command: kubectl port-forward deployment/backend 8000:8000 -n todo-chatbot

troubleshooting:
  - issue: "Backend not responding"
    checks:
      - kubectl get pods -n todo-chatbot -l app=backend
      - kubectl describe deployment/backend -n todo-chatbot
      - kubectl logs deployment/backend -n todo-chatbot --tail=50
  - issue: "Database connection failed"
    checks:
      - kubectl get pods -n todo-chatbot -l app=postgresql
      - kubectl exec -it postgresql-0 -n todo-chatbot -- pg_isready -U postgres
      - kubectl logs postgresql-0 -n todo-chatbot
```

**AI Assistant Instructions (.ai/instructions.md):**
```markdown
# Todo Chatbot AI Assistant Instructions

## Application Architecture
- **Backend**: FastAPI + Python 3.11 + Gemini 2.0 Flash AI
- **Frontend**: Next.js 16 + React 19 + TypeScript 5.7
- **Database**: PostgreSQL 16 (StatefulSet with persistent storage)

## Deployment Environment
- **Platform**: Kubernetes (Minikube for dev)
- **Namespace**: todo-chatbot
- **Helm Release**: todo-chatbot
- **Ingress**: http://todo.local

## Common Tasks
1. **View application status**: `kubectl get all -n todo-chatbot`
2. **Check pod health**: `kubectl get pods -n todo-chatbot -o wide`
3. **View backend logs**: `kubectl logs -f deployment/backend -n todo-chatbot`
4. **Restart backend**: `kubectl rollout restart deployment/backend -n todo-chatbot`
5. **Access backend shell**: `kubectl exec -it deployment/backend -n todo-chatbot -- /bin/sh`

## Troubleshooting Guide
- **Pod stuck in CrashLoopBackOff**: Check logs with `kubectl logs <pod> -n todo-chatbot --previous`
- **Database connection issues**: Verify PostgreSQL pod is running and ready
- **Ingress not working**: Check `minikube tunnel` is running and /etc/hosts configured
- **Health probes failing**: Test endpoints manually with port-forward

## Resource Limits
- Backend: 200m-1000m CPU, 200Mi-1000Mi memory
- Frontend: 100m-500m CPU, 128Mi-512Mi memory
- PostgreSQL: 250m-1000m CPU, 256Mi-1Gi memory

## Critical Files
- Helm charts: `/todo-chatbot-helm/`
- Backend code: `/backend/app/`
- Frontend code: `/frontend/app/`
- Environment config: `backend/.env`, `frontend/.env.local`
```

### AI DevOps Best Practices

**Agent Approval Workflow:**
- Always show plan before execution
- Require explicit approval for destructive operations
- Dry-run mode for testing commands
- Rollback capability for failed changes

**Security Considerations:**
- Limit agent RBAC permissions (least privilege)
- Audit log all agent actions
- No direct secret access (use sealed secrets)
- Rate limiting for API calls

**Integration Testing:**
```bash
# Test Kagent agent
kagent test todo-chatbot-operator
# Verifies:
# ✓ Agent CRD is valid
# ✓ Required tools are available
# ✓ RBAC permissions are correct
# ✓ Integration with Kubernetes API works

# Test kubectl-ai MCP server
curl http://localhost:8080/health
# {"status": "healthy", "mcp_version": "1.0", "tools": 15}
```

### Alternatives Considered

1. **Argo Workflows for automation**: Good for pipelines, but less interactive than agents
2. **Flux/ArgoCD for GitOps**: Complementary, not replacement for AI DevOps
3. **Custom scripts + ChatGPT**: No Kubernetes context, manual workflow
4. **Kubernetes operators**: Stateful automation, but no natural language interface

**References:**
- [AI Agents for Kubernetes: Getting Started with Kagent | InfraCloud](https://www.infracloud.io/blogs/ai-agents-for-kubernetes/)
- [Kagent Official Documentation](https://kagent.dev/)
- [Kagent: Bringing Agentic AI to Kubernetes | CNCF Blog](https://www.cncf.io/blog/2025/04/15/kagent-bringing-agentic-ai-to-cloud-native/)
- [kubectl-ai: AI Powered Kubernetes Assistant | GitHub](https://github.com/GoogleCloudPlatform/kubectl-ai)

---

## Implementation Checklist

### Phase 1: Docker Images
- [ ] Create multi-stage Dockerfile for backend (FastAPI)
- [ ] Create multi-stage Dockerfile for frontend (Next.js + Nginx)
- [ ] Create .dockerignore files for both services
- [ ] Build and test images locally
- [ ] Optimize image sizes (target: backend <250MB, frontend <200MB)
- [ ] Security scan with Docker Scout or Trivy
- [ ] Load images into Minikube (`minikube image load`)

### Phase 2: Helm Charts
- [ ] Create umbrella chart structure (`todo-chatbot-helm/`)
- [ ] Create backend subchart with templates
- [ ] Create frontend subchart with templates
- [ ] Create postgresql subchart with StatefulSet
- [ ] Define global `values.yaml` with sensible defaults
- [ ] Create `values-dev.yaml` for development overrides
- [ ] Create helper templates (`_helpers.tpl`)
- [ ] Test chart rendering (`helm template todo-chatbot .`)

### Phase 3: Kubernetes Resources
- [ ] Define backend Deployment with probes
- [ ] Define frontend Deployment with probes
- [ ] Define PostgreSQL StatefulSet with VolumeClaimTemplate
- [ ] Create ClusterIP Services for all components
- [ ] Create headless Service for PostgreSQL
- [ ] Configure resource requests/limits
- [ ] Set security contexts (non-root user)

### Phase 4: Storage & Persistence
- [ ] Verify Minikube StorageClass (`standard`)
- [ ] Test PVC creation and binding
- [ ] Backup existing data from Neon database
- [ ] Plan data migration strategy (pg_dump or Alembic)
- [ ] Test data persistence (pod deletion/recreation)
- [ ] Document backup/restore procedures

### Phase 5: Secrets & Config
- [ ] Create backend-secrets Secret manifest
- [ ] Create postgresql-secrets Secret manifest
- [ ] Create backend-config ConfigMap
- [ ] Create frontend-config ConfigMap
- [ ] Update deployments to reference secrets/configmaps
- [ ] Test environment variable injection
- [ ] Document secret rotation procedures

### Phase 6: Networking
- [ ] Enable Minikube Ingress addon
- [ ] Create Ingress resource with path-based routing
- [ ] Configure /etc/hosts for `todo.local`
- [ ] Start `minikube tunnel`
- [ ] Test frontend access (`http://todo.local`)
- [ ] Test backend API access (`http://todo.local/api/health`)
- [ ] Verify internal service communication (backend → postgres)

### Phase 7: Health & Monitoring
- [ ] Implement FastAPI health endpoints (`/health`, `/health/ready`)
- [ ] Configure startup/liveness/readiness probes for all services
- [ ] Enable Minikube metrics-server addon
- [ ] Test probe behavior (simulate failures)
- [ ] Verify pod restart on liveness failure
- [ ] Verify traffic removal on readiness failure
- [ ] Monitor resource usage (`kubectl top pods`)

### Phase 8: AI DevOps Integration
- [ ] Install Kagent framework
- [ ] Create custom agent for todo-chatbot
- [ ] Test Kagent basic operations (status, logs, restart)
- [ ] Install kubectl-ai
- [ ] Configure MCP server mode (optional)
- [ ] Create `.kagent/context.yaml` documentation
- [ ] Create `.ai/instructions.md` for AI assistants
- [ ] Test troubleshooting workflows with Kagent

### Phase 9: Testing & Validation
- [ ] Full deployment test (`helm install`)
- [ ] Smoke test all endpoints (frontend, backend API, health checks)
- [ ] Load test with hey or k6 (verify resource limits)
- [ ] Test database persistence (delete pod, verify data)
- [ ] Test rolling updates (`helm upgrade`)
- [ ] Test rollback (`helm rollback`)
- [ ] Verify AI agent can diagnose issues

### Phase 10: Documentation
- [ ] Update README with Kubernetes deployment instructions
- [ ] Document Helm values and customization
- [ ] Create troubleshooting guide
- [ ] Document AI agent usage patterns
- [ ] Add architecture diagrams (Mermaid or Draw.io)
- [ ] Create runbook for common operations

---

## Risk Assessment & Mitigation

| Risk | Impact | Probability | Mitigation |
|------|--------|-------------|------------|
| **Data loss on Minikube restart** | High | Medium | Document `minikube stop` vs `minikube delete`, implement backup script |
| **Resource exhaustion in Minikube** | Medium | Medium | Set conservative resource limits, monitor with metrics-server |
| **Health probe misconfiguration** | Medium | High | Test probes thoroughly, use startup probes for slow services |
| **Secret exposure in Git** | High | Low | Use .gitignore, never commit values.yaml with secrets |
| **Ingress controller retirement** | Low | Certain (March 2026) | Plan Gateway API migration, use stable version for now |
| **PostgreSQL data corruption** | High | Low | Use stable postgres:16-alpine, implement backups |
| **Image pull failures** | Low | Medium | Use `minikube image load`, avoid external registries for dev |
| **Network policy conflicts** | Low | Low | Not implementing network policies in Phase 1 |

---

## Performance Targets

| Metric | Target | Measurement |
|--------|--------|-------------|
| **Backend startup time** | < 30s | Startup probe success |
| **Frontend startup time** | < 10s | Startup probe success |
| **PostgreSQL startup time** | < 45s | Startup probe success |
| **API response time (p95)** | < 500ms | Load testing with k6 |
| **Memory usage (backend)** | < 800Mi steady-state | `kubectl top pods` |
| **Memory usage (frontend)** | < 300Mi steady-state | `kubectl top pods` |
| **CPU usage (backend)** | < 500m steady-state | `kubectl top pods` |
| **Database query time (p95)** | < 100ms | PostgreSQL slow query log |
| **Image build time** | < 5 min total | Docker build logs |
| **Helm deployment time** | < 2 min | `helm install` duration |

---

## Cost Analysis (Local Development)

**Minikube Resource Allocation:**
- CPU: 4 cores
- Memory: 8GB RAM
- Disk: 20GB

**Estimated Resource Usage:**
- Backend pods (2): 400m CPU, 400Mi memory
- Frontend pods (2): 200m CPU, 256Mi memory
- PostgreSQL (1): 250m CPU, 256Mi memory
- Ingress controller: 100m CPU, 128Mi memory
- Metrics-server: 50m CPU, 64Mi memory
- Kagent (optional): 100m CPU, 128Mi memory

**Total**: ~1100m CPU (~1.1 cores), ~1232Mi memory (~1.2GB)
**Headroom**: ~2.9 cores CPU, ~6.8GB memory available

**Production Cost Estimate (Future):**
- Managed Kubernetes (GKE/EKS/AKS): $70-150/month (small cluster)
- Database (managed PostgreSQL): $20-50/month
- Load balancer: $20-30/month
- Storage: $5-10/month
- **Total**: ~$115-240/month for production deployment

---

## Future Enhancements

### Phase 2: Production Readiness
- External Secrets Operator with cloud key vault
- TLS/SSL certificates with cert-manager
- Horizontal Pod Autoscaler for backend/frontend
- Network Policies for traffic isolation
- Backup CronJob for PostgreSQL
- Prometheus + Grafana monitoring stack

### Phase 3: High Availability
- Multi-replica PostgreSQL with streaming replication
- Redis for session caching
- CDN integration for frontend static assets
- Database connection pooling (PgBouncer)
- Circuit breaker pattern (Istio or custom)

### Phase 4: Advanced Features
- Service mesh (Istio/Linkerd) for mTLS
- Distributed tracing (Jaeger/Tempo)
- Centralized logging (ELK/Loki)
- Chaos engineering (Litmus/Chaos Mesh)
- GitOps deployment (Flux/ArgoCD)

### Phase 5: Multi-Environment
- Separate staging and production clusters
- Environment-specific Helm values
- CI/CD pipeline (GitHub Actions + ArgoCD)
- Canary deployments
- Blue-green deployment strategy

---

## Conclusion

This research provides a comprehensive foundation for deploying the Todo Chatbot application to Kubernetes using Minikube and Helm. The chosen technologies and patterns reflect industry best practices for 2026 while maintaining simplicity for local development.

**Key Takeaways:**
1. **Multi-stage Docker builds** reduce image sizes by 50-70%
2. **Helm umbrella charts** provide modularity and environment flexibility
3. **StatefulSets for databases** ensure data persistence and stable identity
4. **Three-probe strategy** enables robust health management
5. **Kagent + kubectl-ai** bring AI-powered automation to Kubernetes operations
6. **Migration planning** addresses Nginx Ingress retirement (March 2026)

**Next Steps:**
1. Implement Phase 1 (Docker images + Helm charts)
2. Test deployment in Minikube
3. Validate health probes and resource limits
4. Integrate Kagent for AI-assisted operations
5. Document deployment procedures
6. Plan production migration strategy

**Success Criteria:**
- ✅ All services deploy successfully via Helm
- ✅ Health probes pass consistently
- ✅ Application accessible via Ingress
- ✅ Data persists across pod restarts
- ✅ AI agents can diagnose and remediate issues
- ✅ Resource usage within allocated limits

---

## References

### Official Documentation
- [Kubernetes Documentation](https://kubernetes.io/docs/)
- [Helm Documentation](https://helm.sh/docs/)
- [Minikube Documentation](https://minikube.sigs.k8s.io/docs/)
- [Docker Documentation](https://docs.docker.com/)
- [FastAPI Documentation](https://fastapi.tiangolo.com/)
- [Next.js Documentation](https://nextjs.org/docs)
- [PostgreSQL Documentation](https://www.postgresql.org/docs/)

### Best Practices & Guides
- [Helm Chart Best Practices | Helm](https://helm.sh/docs/chart_best_practices/)
- [Production-Ready FastAPI Deployment | seenode](https://seenode.com/blog/deploy-fastapi-docker-and-uvicorn/)
- [Kubernetes StatefulSet vs Deployment | Spacelift](https://spacelift.io/blog/statefulset-vs-deployment)
- [Good Practices for Kubernetes Secrets | Kubernetes](https://kubernetes.io/docs/concepts/security/secrets-good-practices/)
- [Configure Kubernetes Probes | Kubernetes](https://kubernetes.io/docs/tasks/configure-pod-container/configure-liveness-readiness-startup-probes/)

### AI DevOps & Automation
- [Kagent: AI Agents for Kubernetes | InfraCloud](https://www.infracloud.io/blogs/ai-agents-for-kubernetes/)
- [Kagent Official Site](https://kagent.dev/)
- [kubectl-ai GitHub Repository](https://github.com/GoogleCloudPlatform/kubectl-ai)
- [Kagent Contribution to CNCF | Solo.io](https://www.solo.io/blog/bringing-agentic-ai-to-kubernetes-contributing-kagent-to-cncf)

### Container Best Practices
- [Docker Multi-Stage Builds for FastAPI | Better Stack](https://betterstack.com/community/guides/scaling-python/fastapi-docker-best-practices/)
- [Next.js Docker Deployment | Docker Blog](https://www.docker.com/blog/how-to-build-and-run-next-js-applications-with-docker-compose-nginx/)
- [Deploying PostgreSQL as StatefulSet | BMC Software](https://www.bmc.com/blogs/kubernetes-postgresql/)

### Storage & Persistence
- [Minikube Persistent Volumes](https://minikube.sigs.k8s.io/docs/handbook/persistent_volumes/)
- [Kubernetes Persistent Volumes Guide | Spacelift](https://spacelift.io/blog/kubernetes-persistent-volumes)
- [Dynamic Provisioning with Minikube | Platform9](https://platform9.com/blog/tutorial-dynamic-provisioning-of-persistent-storage-in-kubernetes-with-minikube/)

### Networking & Ingress
- [Ingress on Minikube with NGINX | Kubernetes](https://kubernetes.io/docs/tasks/access-application-cluster/ingress-minikube/)
- [Kubernetes Ingress Guide | Spacelift](https://spacelift.io/blog/kubernetes-ingress)
- [Ingress-Nginx Installation Guide](https://kubernetes.github.io/ingress-nginx/deploy/)

### Monitoring & Observability
- [FastAPI Health Checks for Kubernetes | GitHub](https://github.com/AlexDemure/gadfasthealth)
- [Network Health Checks in Kubernetes | OneUptime](https://oneuptime.com/blog/post/2026-01-08-kubernetes-network-health-checks/view)
- [Building Health-Check Microservices | DEV Community](https://dev.to/lisan_al_gaib/building-a-health-check-microservice-with-fastapi-26jo)

### Resource Management
- [Kubernetes Resource Requests & Limits | EKS Workshop](https://developers.eksworkshop.com/docs/python/kubernetes/deployments-sizing/)
- [Understanding Kubernetes Limits | Sysdig](https://www.sysdig.com/blog/kubernetes-limits-requests)
- [Resource Management for Pods | Kubernetes](https://kubernetes.io/docs/concepts/configuration/manage-resources-containers/)

---

**Document Version**: 1.0
**Last Updated**: 2026-01-31
**Review Date**: 2026-03-01 (before Nginx Ingress retirement)
