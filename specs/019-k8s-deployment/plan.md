# Implementation Plan: Local Kubernetes Deployment for Todo Chatbot

**Branch**: `019-k8s-deployment` | **Date**: 2026-02-03 | **Spec**: [spec.md](./spec.md)
**Input**: Feature specification from `/specs/019-k8s-deployment/spec.md`

## Summary

Deploy the existing Phase III Todo Chatbot application (FastAPI backend + React frontend + external Neon PostgreSQL + AI integration) to a local Kubernetes cluster using Minikube with comprehensive secret management automation. The deployment prioritizes security through automated secret extraction from `backend/.env`, supports low-memory systems (2GB RAM), builds images directly in Minikube's Docker daemon, and provides a single-command automated deployment workflow. All infrastructure is declarative, version-controlled, and AI-assisted where possible (Gordon for Docker, kubectl-ai for Kubernetes, Kagent for optimization).

## Technical Context

**Language/Version**:
- Backend: Python 3.11+
- Frontend: Node.js 18+/20+ (for React 18 build)
- Infrastructure: Bash 4+ (deployment scripts)

**Primary Dependencies**:
- Container Runtime: Docker 24+ (Docker Desktop 4.53+ preferred for Gordon support)
- Orchestration: Kubernetes 1.28+ via Minikube 1.32+
- Package Manager: Helm 3.14+
- Backend: FastAPI 0.115+, SQLAlchemy 2.0+, Pydantic 2.10+
- Frontend: React 18+, Vite 5+, TailwindCSS 4+
- AI DevOps Tools: Gordon (optional), kubectl-ai (optional), Kagent (optional)

**Storage**:
- Application Data: External Neon Serverless PostgreSQL 16 (not deployed in cluster)
- Persistent Volumes: Not required (external database only)
- Container Images: Minikube's local Docker registry

**Testing**:
- Container Testing: Docker build validation, security scanning
- Deployment Testing: Helm lint, kubectl dry-run, end-to-end health checks
- Integration Testing: Database connectivity, AI API validation, CRUD operations
- Load Testing: 20 concurrent users (per success criteria)

**Target Platform**:
- Development: Minikube on Linux/macOS/Windows WSL2
- Resource Constraints: 2GB RAM minimum, 2 CPU cores, 10GB disk
- Network: Local cluster with Ingress for HTTP access

**Project Type**: Infrastructure/DevOps (deploying existing web application)

**Performance Goals**:
- Secret extraction: <10 seconds
- Image build: <5 minutes total (both services)
- Deployment: <5 minutes (Helm install to all pods Running)
- Application response: <1000ms for CRUD operations, <5000ms for AI responses

**Constraints**:
- Memory: Total cluster usage <2GB (1 replica per service)
- Image Size: Backend <200MB, Frontend <100MB
- Build Location: MUST build in Minikube's Docker daemon (not local Docker)
- Secret Management: NO manual secret entry - automated extraction only
- Database: External only (no in-cluster PostgreSQL deployment)

**Scale/Scope**:
- Services: 2 (backend, frontend) - database is external
- Kubernetes Resources: ~15 manifests (Namespace, Deployments, Services, ConfigMaps, Secrets, Ingress)
- Helm Chart: 1 chart with ~10 templates
- Scripts: 1 automated deployment script
- Documentation: 3 files (DEPLOYMENT_SUMMARY.md, TROUBLESHOOTING.md, AI_INTERACTIONS.md)

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

### XI. Cloud-Native First (Phase IV)
- ✅ **Containerization**: All services run in containers (Docker multi-stage builds)
- ✅ **Orchestration**: Kubernetes via Minikube for local deployment
- ✅ **Declarative Configuration**: All manifests in k8s/ and helm/ directories as YAML
- ✅ **Stateless Services**: Application state in external Neon PostgreSQL
- ✅ **Health Checks**: Liveness and readiness probes defined for both services
- ✅ **Resource Limits**: CPU and memory limits specified for low-memory constraints
- ✅ **12-Factor App**: Configuration via environment variables, logs to stdout

### XII. Infrastructure as Code (Phase IV - NON-NEGOTIABLE)
- ✅ **Containerization**: Dockerfiles in `backend/Dockerfile` and `frontend/Dockerfile`
- ✅ **Orchestration**: Kubernetes manifests in `k8s/` directory
- ✅ **Package Management**: Helm chart in `helm/todo-chatbot/`
- ✅ **Version Control**: All manifests committed to Git (019-k8s-deployment branch)
- ✅ **No Manual Configuration**: Automated deployment script eliminates manual steps
- ✅ **Reproducibility**: Complete deployment from Git clone + backend/.env file

### XIII. AI-Assisted DevOps (Phase IV - NON-NEGOTIABLE)
- ✅ **Docker Operations**: Use Gordon if available, otherwise standard Docker with best practices
- ✅ **Kubernetes Deployments**: Use kubectl-ai if available for deployment operations
- ✅ **Cluster Analysis**: Use Kagent if available for health monitoring
- ✅ **Progressive Workflow**: develop (Dockerfiles) → build (images) → deploy (Helm) → verify (health checks)
- ✅ **Documentation**: AI_INTERACTIONS.md records all Gordon/kubectl-ai/Kagent prompts
- ✅ **Learning**: Document successful patterns in DEPLOYMENT_SUMMARY.md
- ✅ **Secret Management**: Automated extraction from `backend/.env` via Bash script (NEVER manual entry)

### XIV. Kubernetes Deployment Standards (Phase IV)
- ✅ **Namespace Isolation**: Dedicated `todo-chatbot` namespace
- ✅ **Resource Quotas**: Namespace quotas for CPU (1000m) and memory (2Gi) to prevent overcommit
- ✅ **Deployment Strategy**: Rolling updates with maxUnavailable=0 for zero downtime
- ✅ **Service Discovery**: ClusterIP service for backend, LoadBalancer/NodePort for frontend
- ✅ **Ingress**: Ingress resource for HTTP access (optional, can use minikube service)
- ✅ **ConfigMaps**: Non-sensitive config (API URLs, feature flags) in ConfigMap
- ✅ **Secrets**: Database credentials, AI API keys, auth secrets from backend/.env
- ✅ **Persistent Storage**: N/A (external database, no StatefulSet needed)
- ✅ **Labels**: Consistent app/component/version labels on all resources

### XV. Container Security & Optimization (Phase IV)
- ✅ **Base Images**: Python 3.11-slim for backend, Node 20-alpine for frontend build
- ✅ **Multi-stage Builds**: Separate build and runtime stages for both services
- ✅ **Security Scanning**: Docker scan or Trivy for vulnerability detection
- ✅ **Secret Scanning**: Verify no secrets in images (scan for DATABASE_URL, API_KEY patterns)
- ✅ **Non-root User**: Run containers as non-root user (UID 1000)
- ✅ **Image Size**: Optimize with .dockerignore, remove build tools from runtime stage
- ✅ **Layer Caching**: Order Dockerfile instructions for maximum cache reuse
- ✅ **Version Pinning**: Pin all dependencies in requirements.txt and package.json
- ✅ **Health Endpoints**: Backend exposes /health and /ready, frontend serves nginx status

### XVI. Secret Management (Phase IV - NON-NEGOTIABLE)
- ✅ **Single Source of Truth**: `backend/.env` is the ONLY location for secrets
- ✅ **Automated Extraction**: Bash script parses .env and creates Kubernetes Secrets
- ✅ **DATABASE_URL Parsing**: Extract user, password, host, port, database from connection string
- ✅ **AI Provider Detection**: Identify OPENAI_API_KEY or GEMINI_API_KEY automatically
- ✅ **Programmatic Secret Creation**: kubectl create secret from parsed values (NO manual input)
- ✅ **No Hardcoded Secrets**: Scan all manifests and Dockerfiles for embedded secrets
- ✅ **Version Control Exclusion**: .env in .gitignore, .dockerignore
- ✅ **Secret Rotation**: Document procedure in DEPLOYMENT_SUMMARY.md

**GATE RESULT**: ✅ ALL CHECKS PASS - Proceed to Phase 0 Research

## Project Structure

### Documentation (this feature)

```text
specs/019-k8s-deployment/
├── spec.md                 # Feature specification (completed)
├── plan.md                 # This file (/sp.plan command output)
├── research.md             # Phase 0 output (technology decisions, best practices)
├── data-model.md           # Phase 1 output (Kubernetes resource models)
├── quickstart.md           # Phase 1 output (deployment guide)
├── contracts/              # Phase 1 output (Helm values schema, manifest examples)
│   ├── helm-values-schema.yaml
│   ├── backend-deployment.yaml
│   ├── frontend-deployment.yaml
│   └── secrets-template.yaml
├── checklists/             # Quality validation checklists
│   └── requirements.md     # Spec validation checklist (completed)
└── tasks.md                # Phase 2 output (/sp.tasks command - NOT created by /sp.plan)
```

### Source Code (repository root)

This is an infrastructure-only feature that deploys existing application code. New files are deployment artifacts, not application source:

```text
backend/                    # Existing Phase III backend (FastAPI + SQLAlchemy)
├── app/
│   ├── main.py            # FastAPI application
│   ├── models/            # SQLAlchemy models
│   ├── routes/            # API endpoints
│   └── ...
├── .env                   # ⚠️ SECRET SOURCE OF TRUTH (not committed)
├── .env.example           # Template for required secrets
├── requirements.txt       # Python dependencies
└── Dockerfile             # NEW: Multi-stage build for containerization

frontend/                  # Existing Phase III frontend (React 18 + Vite)
├── src/
│   ├── components/        # React components
│   ├── pages/             # Page components
│   ├── lib/               # API client, utilities
│   └── ...
├── package.json           # Node dependencies
├── vite.config.ts         # Vite configuration
└── Dockerfile             # NEW: Multi-stage build for containerization

k8s/                       # NEW: Kubernetes manifests (declarative infrastructure)
├── namespace.yaml         # todo-chatbot namespace + resource quotas
├── configmap.yaml         # Non-sensitive configuration
├── backend-deployment.yaml # Backend Deployment (1 replica, resource limits)
├── backend-service.yaml   # Backend ClusterIP Service
├── frontend-deployment.yaml # Frontend Deployment (1 replica, resource limits)
├── frontend-service.yaml  # Frontend LoadBalancer Service
└── ingress.yaml           # Ingress for HTTP routing (optional)

helm/                      # NEW: Helm chart for package management
└── todo-chatbot/
    ├── Chart.yaml         # Chart metadata (name, version, description)
    ├── values.yaml        # Default values (can be overridden)
    ├── values-minikube.yaml # Minikube-specific values (low memory profile)
    ├── templates/
    │   ├── _helpers.tpl   # Template helpers (label functions, etc.)
    │   ├── namespace.yaml # Namespace template
    │   ├── configmap.yaml # ConfigMap template
    │   ├── backend-deployment.yaml # Backend Deployment template
    │   ├── backend-service.yaml    # Backend Service template
    │   ├── frontend-deployment.yaml # Frontend Deployment template
    │   ├── frontend-service.yaml    # Frontend Service template
    │   ├── ingress.yaml   # Ingress template (if enabled)
    │   └── NOTES.txt      # Post-installation instructions
    └── .helmignore        # Files to exclude from Helm package

scripts/                   # NEW: Automation scripts
├── extract-secrets.sh     # Parse backend/.env and create Kubernetes Secrets
├── build-images.sh        # Build Docker images in Minikube's Docker daemon
├── deploy.sh              # Automated deployment orchestration script
└── verify-deployment.sh   # Health checks and validation

docs/                      # NEW: Deployment documentation
├── DEPLOYMENT_SUMMARY.md  # Overview, architecture diagrams, deployment steps
├── TROUBLESHOOTING.md     # Common issues and solutions
└── AI_INTERACTIONS.md     # Log of Gordon/kubectl-ai/Kagent prompts and responses

.dockerignore              # NEW: Exclude .env, secrets from Docker builds
```

**Structure Decision**: This feature follows the "Infrastructure for Web Application" pattern. The existing `backend/` and `frontend/` directories contain the Phase III application code (not modified by this feature). New directories (`k8s/`, `helm/`, `scripts/`, `docs/`) contain the Kubernetes deployment infrastructure. Dockerfiles are placed in the application directories (`backend/Dockerfile`, `frontend/Dockerfile`) following the principle of co-locating deployment configuration with the code it deploys.

## Complexity Tracking

> **Fill ONLY if Constitution Check has violations that must be justified**

No violations. All constitution principles (XI-XVI) are satisfied by the implementation approach.

## Phase 0: Research & Technology Decisions

### Research Objectives

1. **Minikube Low-Memory Configuration**: Best practices for running Kubernetes with 2GB RAM constraint
2. **Multi-stage Docker Builds**: Optimal patterns for FastAPI and React/Vite applications
3. **Secret Extraction from .env**: Bash parsing techniques for DATABASE_URL and environment variables
4. **Helm Chart Structure**: Templates, values, helpers for microservices deployment
5. **Image Tagging Strategy**: Minikube-specific considerations (imagePullPolicy, local registry)
6. **Health Probe Patterns**: FastAPI /health endpoint and nginx status endpoint implementations
7. **Gordon AI Integration**: Command patterns for Dockerfile generation and optimization (if available)

### Key Research Questions

1. **Q1**: What is the minimum viable Minikube configuration for 2 services + ingress on 2GB RAM?
   - **Decision**: --cpus=2 --memory=2048 --driver=docker --force (allow root)
   - **Rationale**: Docker driver has lowest overhead. 2048MB supports system pods (~500MB) + app pods (backend 512MB + frontend 256MB) + buffer. --force flag handles root execution in some environments.
   - **Alternatives Considered**: --memory=1536 (too tight for ingress), --driver=none (no ingress support)

2. **Q2**: How to build images in Minikube's Docker daemon instead of local Docker?
   - **Decision**: `eval $(minikube docker-env)` before docker build commands
   - **Rationale**: Points Docker CLI to Minikube's daemon, images available immediately without push/pull. Enables imagePullPolicy=Never for faster pod starts and no registry dependency.
   - **Alternatives Considered**: Minikube image load (slower, requires tar), local registry (additional memory)

3. **Q3**: How to parse PostgreSQL DATABASE_URL format reliably?
   - **Decision**: Regex pattern `postgresql://([^:]+):([^@]+)@([^:]+):([^/]+)/(.+)`
   - **Rationale**: Standard PostgreSQL connection string format. Captures user (group 1), password (group 2), host (group 3), port (group 4), database (group 5).
   - **Alternatives Considered**: Python script (heavier dependency), manual parsing (error-prone)

4. **Q4**: Should postgres be deployed in Kubernetes or use external Neon database?
   - **Decision**: External Neon database ONLY (postgres.enabled=false in Helm)
   - **Rationale**: 2GB RAM insufficient for PostgreSQL StatefulSet + application pods. External Neon is already configured and production-ready. Simplifies deployment and reduces memory footprint.
   - **Alternatives Considered**: In-cluster PostgreSQL (requires 3GB+ RAM, adds complexity)

5. **Q5**: How to handle Gordon/kubectl-ai unavailability gracefully?
   - **Decision**: Check for Gordon with `docker info | grep "Gordon"`, fallback to standard Docker. Check for kubectl-ai with `which kubectl-ai`, fallback to kubectl.
   - **Rationale**: Enable AI-assisted workflows where available without blocking deployment if tools are missing. Document AI commands in AI_INTERACTIONS.md when used.
   - **Alternatives Considered**: Require AI tools (blocks users), ignore AI tools (misses optimization opportunities)

6. **Q6**: What image tagging strategy prevents pull errors in Minikube?
   - **Decision**: Tag as `<service>:1.0.0` (NOT `v1.0.0`), set `imagePullPolicy: Never` in all manifests
   - **Rationale**: Simple semantic versioning without `v` prefix (common Docker convention). imagePullPolicy=Never prevents Kubernetes from attempting remote pull, failing fast if image missing in Minikube.
   - **Alternatives Considered**: `latest` tag (non-reproducible), `<git-sha>` (harder to track)

7. **Q7**: How to structure Helm chart for external database vs optional in-cluster postgres?
   - **Decision**: Single chart with `postgres.enabled: false` default, conditional StatefulSet template
   - **Rationale**: Flexible for future production deployment (enable postgres). Default to external to match current constraints. Template uses `{{- if .Values.postgres.enabled }}` for conditional rendering.
   - **Alternatives Considered**: Separate charts (duplication), always external (inflexible)

### Technology Stack Finalization

**Container Runtime**:
- Docker 24+ (Docker Desktop 4.53+ for Gordon support, fallback to standard Docker)
- Multi-stage builds for both backend and frontend
- .dockerignore excluding .env, __pycache__, node_modules, .git

**Orchestration**:
- Minikube 1.32+ with Docker driver
- Kubernetes 1.28+ (Minikube bundles compatible version)
- Ingress-nginx addon for HTTP routing

**Package Management**:
- Helm 3.14+ for template-based deployment
- Helm values override pattern: values.yaml (defaults) + values-minikube.yaml (low-memory profile)

**AI DevOps Tools** (Optional, graceful degradation):
- Gordon: Dockerfile generation and optimization (if Docker Desktop extension installed)
- kubectl-ai: Intelligent Kubernetes operations (if CLI tool available)
- Kagent: Cluster health analysis and optimization (if CLI tool available)

**Secret Management**:
- Bash script (`scripts/extract-secrets.sh`) for .env parsing
- Regex-based extraction for DATABASE_URL, OPENAI_API_KEY, GEMINI_API_KEY
- Kubernetes Secrets created via `kubectl create secret generic`

**Monitoring & Health**:
- Kubernetes liveness and readiness probes
- Backend: /health (200 OK), /ready (database check)
- Frontend: nginx status endpoint, static file serving check

### Best Practices Adopted

1. **Multi-stage Docker Builds**:
   - Backend: Build stage (install deps, copy code) → Runtime stage (minimal Python, non-root user)
   - Frontend: Build stage (npm install, vite build) → Runtime stage (nginx:alpine, static files only)

2. **Image Optimization**:
   - Use .dockerignore to exclude .env, .git, __pycache__, node_modules
   - Install only production dependencies in runtime stage
   - Use specific base image tags (python:3.11-slim, node:20-alpine) for reproducibility

3. **Resource Management**:
   - Set resource requests and limits for predictable scheduling
   - Backend: requests 256Mi, limits 512Mi (FastAPI + SQLAlchemy)
   - Frontend: requests 128Mi, limits 256Mi (nginx serving static files)

4. **Secret Security**:
   - Never commit .env to Git (.gitignore)
   - Never include .env in Docker images (.dockerignore)
   - Scan built images for secret patterns before deployment
   - Mount secrets as environment variables (not files) for easier rotation

5. **Helm Chart Organization**:
   - Use _helpers.tpl for common labels and selectors (DRY principle)
   - Provide sensible defaults in values.yaml for all configurable options
   - Include NOTES.txt with post-installation commands (access URLs, verification steps)
   - Support multiple profiles (values-minikube.yaml, values-production.yaml)

6. **Deployment Automation**:
   - Single script orchestrates: secret extraction → image build → Helm install → verification
   - Idempotent operations: script can be re-run without side effects
   - Clear error messages with actionable remediation steps
   - Exit codes: 0 (success), 1 (user error), 2 (environment issue)

**Research Complete** - All technology decisions finalized and documented.

## Phase 1: Design Artifacts

### Design Overview

This phase produces three deliverables:
1. **data-model.md**: Kubernetes resource definitions and relationships
2. **contracts/**: Helm values schema and example manifests
3. **quickstart.md**: Step-by-step deployment guide

The design follows a layered approach:
- **Layer 1 (Secrets)**: postgres-secret, ai-secret, auth-secret (from backend/.env)
- **Layer 2 (Config)**: ConfigMap with API URLs, feature flags
- **Layer 3 (Deployments)**: Backend and Frontend Deployments with health probes
- **Layer 4 (Services)**: ClusterIP (backend), LoadBalancer (frontend)
- **Layer 5 (Ingress)**: Optional HTTP routing (can use minikube service instead)

### Data Model (Kubernetes Resources)

See [data-model.md](./data-model.md) for complete definitions. Summary:

**Core Resources**:
1. **Namespace** (`todo-chatbot`): Isolation boundary with resource quotas
2. **Secrets** (3 total):
   - `postgres-secret`: DB credentials (user, password, host, port, database, connection-string)
   - `ai-secret`: API key (openai-key OR gemini-key)
   - `auth-secret`: JWT secrets (better-auth-secret, jwt-secret-key)
3. **ConfigMap** (`app-config`): Non-sensitive config (API URLs, CORS origins)
4. **Deployments** (2 total):
   - `backend`: 1 replica, FastAPI container, resource limits, health probes
   - `frontend`: 1 replica, nginx container, resource limits, health probes
5. **Services** (2 total):
   - `backend-service`: ClusterIP on port 8000
   - `frontend-service`: LoadBalancer/NodePort on port 80
6. **Ingress** (optional): `todo-ingress` routing to frontend-service

**Resource Relationships**:
- Deployments reference Secrets (envFrom) and ConfigMap (envFrom)
- Services select Deployments via labels (app=todo-chatbot, component=backend/frontend)
- Ingress routes to frontend-service

### API Contracts (Helm Values & Manifests)

See [contracts/](./contracts/) directory for complete schemas. Summary:

**Helm Values Schema** (`contracts/helm-values-schema.yaml`):
```yaml
# Default values (values.yaml)
image:
  backend:
    repository: todo-backend
    tag: "1.0.0"
    pullPolicy: Never
  frontend:
    repository: todo-frontend
    tag: "1.0.0"
    pullPolicy: Never

replicas:
  backend: 1
  frontend: 1

resources:
  backend:
    requests: {memory: "256Mi", cpu: "250m"}
    limits: {memory: "512Mi", cpu: "500m"}
  frontend:
    requests: {memory: "128Mi", cpu: "100m"}
    limits: {memory: "256Mi", cpu: "250m"}

postgres:
  enabled: false  # Use external Neon DB

ingress:
  enabled: false  # Use minikube service for local access
  host: todo.local

healthProbes:
  backend:
    liveness: {path: "/health", port: 8000, initialDelaySeconds: 30, periodSeconds: 10}
    readiness: {path: "/ready", port: 8000, initialDelaySeconds: 10, periodSeconds: 5}
  frontend:
    liveness: {path: "/", port: 80, initialDelaySeconds: 30, periodSeconds: 10}
    readiness: {path: "/", port: 80, initialDelaySeconds: 10, periodSeconds: 5}
```

**Minikube-Specific Overrides** (`values-minikube.yaml`):
```yaml
replicas:
  backend: 1
  frontend: 1

resources:
  backend:
    requests: {memory: "256Mi", cpu: "250m"}
    limits: {memory: "512Mi", cpu: "500m"}
  frontend:
    requests: {memory: "128Mi", cpu: "100m"}
    limits: {memory: "256Mi", cpu: "250m"}

service:
  frontend:
    type: NodePort  # More reliable than LoadBalancer in Minikube
```

### Deployment Guide (Quickstart)

See [quickstart.md](./quickstart.md) for complete guide. Key steps:

1. **Prerequisites**: Docker, Minikube, kubectl, Helm, backend/.env file
2. **Secret Extraction**: Run `scripts/extract-secrets.sh`
3. **Start Minikube**: `minikube start --cpus=2 --memory=2048 --driver=docker --force`
4. **Build Images**: `eval $(minikube docker-env) && scripts/build-images.sh`
5. **Deploy**: `helm install todo-chatbot ./helm/todo-chatbot -f ./helm/todo-chatbot/values-minikube.yaml`
6. **Access**: `minikube service frontend-service -n todo-chatbot`
7. **Verify**: Check pod status, test CRUD operations, test chatbot

**Automated Option**: Run `scripts/deploy.sh` for single-command deployment.

### Agent Context Update

**Action**: Run `.specify/scripts/bash/update-agent-context.sh claude` to update `.claude/CONTEXT.md`.

**New Technology to Add**:
- Kubernetes via Minikube (local cluster orchestration)
- Helm 3 (package management for Kubernetes)
- Docker multi-stage builds (container optimization)
- Bash scripting (secret extraction, deployment automation)

**Manual Additions to Preserve**:
- Any custom agent instructions between `<!-- MANUAL ADDITIONS START -->` and `<!-- MANUAL ADDITIONS END -->`

---

**Planning Complete**. Next step: Run `/sp.tasks` to generate actionable tasks from this plan.
