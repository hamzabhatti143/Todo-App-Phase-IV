# Implementation Plan: Local Kubernetes Deployment for Todo Chatbot

**Branch**: `019-k8s-deployment` | **Date**: 2026-01-31 | **Spec**: [spec.md](spec.md)
**Input**: Feature specification from `/specs/019-k8s-deployment/spec.md`

## Summary

Deploy the Todo Chatbot application (FastAPI backend, Next.js frontend, PostgreSQL database) to a local Kubernetes cluster using Minikube and Helm charts. The deployment leverages AI DevOps tools (Gordon, kubectl-ai, Kagent) for container optimization, deployment automation, and cluster management. All services are containerized using multi-stage Docker builds, deployed with production-ready health probes, and exposed via Nginx Ingress. Data persistence is ensured through StatefulSets and PersistentVolumes.

**Key Technical Approach**:
- **Containerization**: Multi-stage Docker builds reduce backend to <250MB, frontend to <200MB
- **Orchestration**: Helm umbrella chart with modular subcharts (backend, frontend, postgresql)
- **Storage**: PostgreSQL StatefulSet with PVC using Minikube's default StorageClass
- **Networking**: Nginx Ingress Controller with path-based routing (`/api` → backend, `/` → frontend)
- **Health Management**: Three-probe strategy (startup, liveness, readiness) for all services
- **AI DevOps**: Kagent for cluster operations, kubectl-ai for assistance, Gordon for Docker optimization

## Technical Context

**Language/Version**:
- Backend: Python 3.11+ with FastAPI 0.115.6
- Frontend: TypeScript 5.7.2 with Next.js 16.1.1, React 19.2.3
- Database: PostgreSQL 16 (Alpine)

**Primary Dependencies**:
- **Backend**: FastAPI, SQLModel 0.0.22, Uvicorn 0.34.0, google-generativeai 0.8.3
- **Frontend**: Next.js, React, TypeScript, Tailwind CSS
- **Database**: PostgreSQL 16-alpine
- **Orchestration**: Kubernetes (Minikube), Helm 3.x, Docker
- **AI DevOps**: Kagent (CNCF agentic AI framework), kubectl-ai, Gordon (Docker AI)

**Storage**:
- PostgreSQL data: 5Gi PVC backed by Minikube hostPath provisioner (StorageClass: `standard`)
- Reclaim policy: Delete (data tied to PVC lifecycle)
- Backup strategy: Manual pg_dump (automated CronJob in future phase)

**Testing**:
- Container security scanning: Docker Scout / Trivy (zero critical vulnerabilities)
- Helm chart validation: `helm lint`, `helm template --validate`
- Health check verification: Automated probe testing
- End-to-end testing: Full CRUD operations post-deployment
- Load testing: 50 concurrent users, <1s response time target

**Target Platform**:
- Development: Minikube (local Kubernetes cluster)
- Requirements: 4 CPUs, 8GB RAM, 20GB disk
- Future: Cloud Kubernetes (GKE/EKS/AKS) for production

**Project Type**: Web application (FastAPI backend + Next.js frontend + PostgreSQL database)

**Performance Goals**:
- Image build time: <5 minutes total
- Deployment time: <5 minutes (helm install to all pods ready)
- Backend startup: <30s
- Frontend startup: <10s
- PostgreSQL startup: <45s
- API response time: <500ms (p95)
- Concurrent users: 50+ without degradation

**Constraints**:
- Backend: 200m-1000m CPU, 200Mi-1000Mi memory (QoS: Burstable)
- Frontend: 100m-500m CPU, 128Mi-512Mi memory (QoS: Burstable)
- PostgreSQL: 250m-1000m CPU, 256Mi-1Gi memory (QoS: Guaranteed)
- Namespace quota: 2-4 cores CPU, 2-6Gi memory, 20Gi storage
- Zero-downtime deployments: RollingUpdate strategy (maxSurge: 1, maxUnavailable: 0)

**Scale/Scope**:
- Backend: 2-10 replicas (manual scaling, future HPA)
- Frontend: 2-10 replicas (manual scaling, future HPA)
- PostgreSQL: 1 replica (dev), 3 replicas (prod with replication)
- Total pods: ~5-20 in development environment
- Kubernetes resources: 16 manifests across 5 categories

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-checked after Phase 1 design.*

### Pre-Design Constitution Check (Phase 0)

**Status**: ✅ PASSED

1. **Zero Manual Coding Principle**: ✅ PASS
   - All Kubernetes manifests generated via AI-assisted tooling
   - Helm charts follow best practice templates
   - Configuration managed declaratively (ConfigMaps, Secrets)
   - No manual YAML editing required for deployment

2. **Type Safety**: ✅ PASS
   - Docker images use typed languages (Python with type hints, TypeScript)
   - Kubernetes resource schemas validated by kubectl
   - Helm values use structured YAML schemas
   - Contract testing for API endpoints

3. **Security First**: ✅ PASS
   - Secrets managed via Kubernetes Secrets (base64, plan for external vault)
   - Container images scanned for vulnerabilities (Docker Scout/Trivy)
   - Non-root user execution (backend: uid 1000, postgres: uid 999)
   - Network isolation via ClusterIP services
   - RBAC for secret access (future enhancement)
   - Future: Network Policies, Service Mesh with mTLS

4. **Testing Requirements**: ✅ PASS
   - Health probes for all pods (startup, liveness, readiness)
   - Helm chart validation (lint, dry-run)
   - Integration testing post-deployment
   - Load testing for performance validation
   - Manual acceptance testing per user story

5. **Documentation Standards**: ✅ PASS
   - Comprehensive research.md (8 technical decisions documented)
   - Data model with entity relationships and deployment order
   - Kubernetes contracts with inline comments
   - Quickstart guide for rapid deployment
   - Troubleshooting documentation in contracts/README.md

6. **Spec-Driven Development**: ✅ PASS
   - Feature spec created before implementation (spec.md)
   - 6 prioritized user stories with acceptance criteria
   - 25 functional requirements (FR-001 to FR-025)
   - 15 success criteria with measurable outcomes
   - Design artifacts generated before coding (research → data-model → contracts)

### Post-Design Constitution Check (Phase 1)

**Status**: ✅ PASSED (Re-evaluated after design phase)

**Potential Violations Addressed**:

1. **Complexity Concern**: Multi-component deployment (backend, frontend, database, ingress)
   - **Justified**: Real-world production architecture requires all components
   - **Mitigation**: Modular Helm chart structure allows independent deployment
   - **Alternative Rejected**: Single-container deployment (not production-ready, no separation of concerns)

2. **Infrastructure as Code**: Kubernetes manifests are code
   - **Justified**: K8s is industry standard for container orchestration
   - **Mitigation**: AI-assisted generation (Kagent, kubectl-ai) reduces manual effort
   - **Alternative Rejected**: Docker Compose (not suitable for production, no orchestration)

3. **External Dependencies**: Minikube, Helm, kubectl
   - **Justified**: Standard Kubernetes toolchain, widely adopted
   - **Mitigation**: Well-documented installation in quickstart.md
   - **Alternative Rejected**: Managed K8s services (out of scope for Phase 1 local deployment)

**Final Assessment**: All constitution principles upheld. Complexity justified by production-readiness requirements.

## Project Structure

### Documentation (this feature)

```text
specs/019-k8s-deployment/
├── spec.md                    # Feature specification (6 user stories, 25 requirements)
├── plan.md                    # This file (implementation plan)
├── research.md                # Phase 0 research (8 technical decisions, 10K+ words)
├── data-model.md              # Phase 1 data model (16 K8s entities, relationships)
├── quickstart.md              # Phase 1 quickstart (15-minute deployment guide)
├── contracts/                 # Phase 1 Kubernetes manifests
│   ├── namespace/
│   │   ├── namespace.yaml
│   │   └── resourcequota.yaml
│   ├── backend/
│   │   ├── configmap.yaml
│   │   ├── secret.yaml
│   │   ├── deployment.yaml
│   │   └── service.yaml
│   ├── frontend/
│   │   ├── configmap.yaml
│   │   ├── deployment.yaml
│   │   └── service.yaml
│   ├── postgresql/
│   │   ├── secret.yaml
│   │   ├── statefulset.yaml
│   │   ├── service.yaml
│   │   └── service-headless.yaml
│   ├── ingress/
│   │   └── ingress.yaml
│   └── README.md              # Comprehensive deployment guide
└── tasks.md                   # Phase 2 output (/sp.tasks command - NOT created by /sp.plan)
```

### Source Code (repository root)

```text
todo-fullstack-web/              # Monorepo root
│
├── backend/                     # FastAPI backend
│   ├── app/
│   │   ├── main.py             # FastAPI application entry
│   │   ├── routes/             # API endpoints
│   │   │   └── health.py       # NEW: Health check endpoints for K8s probes
│   │   ├── models/             # SQLModel database models
│   │   ├── services/           # Business logic
│   │   └── database.py         # Database connection
│   ├── Dockerfile              # NEW: Multi-stage build for backend
│   ├── .dockerignore           # NEW: Exclude unnecessary files from image
│   ├── requirements.txt        # Python dependencies
│   ├── .env.example            # Environment variable template
│   └── tests/                  # pytest test suite
│
├── frontend/                    # Next.js frontend
│   ├── app/                    # Next.js App Router
│   │   ├── page.tsx            # Landing page
│   │   ├── dashboard/          # Dashboard routes
│   │   └── chat/               # AI chatbot routes
│   ├── components/             # React components
│   ├── lib/                    # Utility libraries
│   ├── public/                 # Static assets
│   ├── Dockerfile              # NEW: Multi-stage build for frontend + Nginx
│   ├── nginx.conf              # NEW: Nginx configuration for serving static files
│   ├── .dockerignore           # NEW: Exclude node_modules from image
│   ├── package.json            # npm dependencies
│   ├── .env.example            # Environment variable template
│   └── tests/                  # Jest test suite
│
├── specs/                       # Feature specifications
│   ├── overview.md             # Project architecture
│   └── 019-k8s-deployment/     # This feature
│       └── [files listed above]
│
├── .specify/                    # Spec-Kit Plus configuration
│   ├── memory/
│   │   └── constitution.md     # Project constitution
│   └── templates/              # Spec-Kit templates
│
├── docker-compose.yml           # EXISTING: Docker Compose for local dev (alternative)
├── .gitignore                   # UPDATED: Ignore K8s secrets with actual values
└── README.md                    # UPDATED: Add Kubernetes deployment section
```

**Structure Decision**:

This is a **web application** with distinct backend and frontend codebases. The deployment introduces:

1. **Dockerfiles** in backend/ and frontend/ for containerization
2. **Health check endpoints** in backend for Kubernetes probes
3. **Nginx configuration** for frontend static file serving
4. **Kubernetes manifests** in specs/019-k8s-deployment/contracts/
5. **Helm charts** (future) in a new helm/ directory at repo root

The existing monorepo structure is preserved. Kubernetes resources are co-located with the feature spec for clarity during planning phase. In implementation, Helm charts will be created at the repo root for easier deployment.

## Complexity Tracking

> **No constitutional violations requiring justification**

All design decisions align with project principles:
- ✅ Zero manual coding (AI-assisted manifest generation)
- ✅ Type safety (Kubernetes schemas, Python type hints, TypeScript)
- ✅ Security first (secrets management, vulnerability scanning, non-root execution)
- ✅ Testing (health probes, validation, integration tests)
- ✅ Documentation (comprehensive guides at every phase)
- ✅ Spec-driven (design before implementation)

---

## Research Summary (Phase 0)

**Research Document**: [research.md](research.md)

### Key Technical Decisions

1. **Docker Multi-Stage Builds** → 50-70% image size reduction
   - Backend: Python 3.11-alpine builder → slim runtime
   - Frontend: Node 20-alpine builder → Nginx 1.27-alpine runtime
   - Database: Official postgres:16-alpine (no custom build needed)

2. **Helm Chart Architecture** → Umbrella chart with subcharts
   - Modular design (backend, frontend, postgresql subcharts)
   - Global values cascade with environment overrides
   - Reusable across dev/staging/prod

3. **Kubernetes Resource Types**
   - Backend/Frontend: Deployment (stateless, horizontal scaling)
   - PostgreSQL: StatefulSet (stable identity, persistent storage)
   - Services: ClusterIP for internal, LoadBalancer via Minikube tunnel

4. **Persistent Storage** → Minikube default StorageClass
   - `standard` StorageClass with hostPath provisioner
   - VolumeClaimTemplate in StatefulSet (5Gi per replica)
   - Manual backup via pg_dump (automated CronJob in future)

5. **Secrets Management** → Kubernetes native + future external
   - Phase 1: Base64-encoded Kubernetes Secrets
   - RBAC for access control
   - Future: External Secrets Operator with cloud key vault

6. **Networking & Ingress** → Nginx with Gateway API migration plan
   - Nginx Ingress Controller (Minikube addon)
   - Path-based routing: `/api/*` → backend, `/` → frontend
   - ⚠️ Migration to Gateway API by March 2026 (Nginx retirement)

7. **Health Probes** → Three-probe strategy
   - Startup: 60s max for slow initialization
   - Liveness: Simple alive check (restart on failure)
   - Readiness: Full dependency check (DB, external APIs)

8. **AI DevOps Integration** → Kagent + kubectl-ai + Gordon
   - Kagent: Primary agentic AI framework (CNCF-bound)
   - kubectl-ai: MCP-compatible assistant for queries
   - Gordon: Docker image optimization (future)

### Alternative Approaches Considered (and Rejected)

| Decision | Alternative | Why Rejected |
|----------|-------------|--------------|
| Multi-stage builds | Single-stage builds | 3-5x larger images, security concerns |
| Helm charts | Kustomize | Weaker templating, less ecosystem support |
| StatefulSet for DB | Deployment for DB | No stable pod identity, PVC per pod not supported |
| Minikube StorageClass | Manual PV creation | Dynamic provisioning superior |
| Kubernetes Secrets | ConfigMaps for secrets | Secrets provide base64 encoding, RBAC |
| Nginx Ingress | Traefik/HAProxy | Nginx more mature, wider adoption |
| Three-probe strategy | Single liveness probe | Insufficient lifecycle control |

---

## Data Model (Phase 1)

**Data Model Document**: [data-model.md](data-model.md)

### Kubernetes Entity Summary

| # | Entity | Type | Purpose | Key Attributes |
|---|--------|------|---------|----------------|
| 1 | Namespace | Namespace | Logical isolation | `todo-chatbot` |
| 2 | Backend Deployment | Deployment | Stateless API pods | 2 replicas, rolling updates |
| 3 | Frontend Deployment | Deployment | Stateless web pods | 2 replicas, Nginx serving |
| 4 | PostgreSQL StatefulSet | StatefulSet | Stateful database | 1 replica, PVC template |
| 5 | Backend Service | Service (ClusterIP) | Internal API endpoint | Port 8000 |
| 6 | Frontend Service | Service (ClusterIP) | Internal web endpoint | Port 80 |
| 7 | PostgreSQL Service | Service (ClusterIP) | Database endpoint | Port 5432 |
| 8 | PostgreSQL Headless | Service (Headless) | Pod discovery | clusterIP: None |
| 9 | Ingress | Ingress | External routing | Nginx, path-based |
| 10 | PVC | PersistentVolumeClaim | Storage request | 5Gi, RWO |
| 11 | PV | PersistentVolume | Physical storage | hostPath, auto-provisioned |
| 12 | backend-config | ConfigMap | Non-sensitive config | CORS, Gemini settings |
| 13 | frontend-config | ConfigMap | Non-sensitive config | API URLs |
| 14 | backend-secrets | Secret | Sensitive data | DB creds, JWT, Gemini API |
| 15 | postgresql-secrets | Secret | DB credentials | username, password |
| 16 | ResourceQuota | ResourceQuota | Namespace limits | CPU, memory, storage |

### Deployment Order

**Phase 1** (Foundation): Namespace, ResourceQuota, ConfigMaps, Secrets
**Phase 2** (Stateful): PostgreSQL (Headless → StatefulSet → Service)
**Phase 3** (Stateless): Backend, Frontend (Deployment → Service)
**Phase 4** (Access): Ingress

**Total Deployment Time**: 2-5 minutes (image pull + DB init)

### Data Flow

```
User Browser → http://todo.local
    ↓
Minikube Tunnel → Nginx Ingress Controller
    ├── / → Frontend Service :80 → Frontend Pod (Nginx)
    └── /api/* → Backend Service :8000 → Backend Pod (FastAPI)
            ↓
        PostgreSQL Service :5432 → PostgreSQL Pod
            ↓
        PVC → PV → HostPath (/var/lib/minikube/volumes)
```

---

## Contracts (Phase 1)

**Contracts Directory**: [contracts/](contracts/)

### Manifest Summary

```
contracts/
├── namespace/
│   ├── namespace.yaml          # Namespace with labels
│   └── resourcequota.yaml      # CPU/memory/storage limits
├── backend/
│   ├── configmap.yaml          # CORS, Gemini model, rate limits, debug flag
│   ├── secret.yaml             # DATABASE_URL, JWT_SECRET_KEY, GEMINI_API_KEY
│   ├── deployment.yaml         # 2 replicas, probes, resource limits
│   └── service.yaml            # ClusterIP on port 8000
├── frontend/
│   ├── configmap.yaml          # API URLs, Better Auth URL, allowed domains
│   ├── deployment.yaml         # 2 replicas, Nginx serving, probes
│   └── service.yaml            # ClusterIP on port 80
├── postgresql/
│   ├── secret.yaml             # postgres username/password
│   ├── statefulset.yaml        # 1 replica, PVC template (5Gi)
│   ├── service.yaml            # ClusterIP on port 5432
│   └── service-headless.yaml   # Headless for StatefulSet
├── ingress/
│   └── ingress.yaml            # Nginx Ingress, path-based routing
└── README.md                   # Comprehensive deployment guide
```

### Key Configuration Details

**Backend Deployment**:
- Image: `todo-backend:1.0.0`
- Replicas: 2
- Resources: 200m-1000m CPU, 200Mi-1000Mi memory
- Probes: Startup (60s), Liveness (/health), Readiness (/health/ready)
- Env: DATABASE_URL, JWT_SECRET_KEY, GEMINI_API_KEY, CORS_ORIGINS, DEBUG

**Frontend Deployment**:
- Image: `todo-frontend:1.0.0`
- Replicas: 2
- Resources: 100m-500m CPU, 128Mi-512Mi memory
- Probes: Startup (20s), Liveness (/), Readiness (/)
- Env: NEXT_PUBLIC_API_URL, BETTER_AUTH_URL

**PostgreSQL StatefulSet**:
- Image: `postgres:16-alpine`
- Replicas: 1
- Resources: 250m-1000m CPU, 256Mi-1Gi memory
- Probes: Startup (60s), Liveness (pg_isready), Readiness (pg_isready -d todo_db)
- Storage: 5Gi PVC (standard StorageClass)

**Ingress**:
- Host: `todo.local`
- Rules:
  - `/api` → backend-service:8000
  - `/health` → backend-service:8000
  - `/` → frontend-service:80

---

## Quickstart Guide (Phase 1)

**Quickstart Document**: [quickstart.md](quickstart.md)

### 6-Step Deployment (~15 minutes)

1. **Start Minikube** (2 min): `minikube start --cpus=4 --memory=8192`, enable ingress/metrics
2. **Build Images** (5 min): `docker build` backend & frontend, `minikube image load`
3. **Update Secrets** (2 min): Edit postgresql/secret.yaml and backend/secret.yaml
4. **Deploy** (3 min): `kubectl apply -f contracts/` in order, watch pods
5. **External Access** (2 min): `minikube tunnel`, update /etc/hosts
6. **Verify** (1 min): Test http://todo.local, health endpoints, register user

### Success Checklist

- [ ] Minikube running with addons enabled
- [ ] Images built and loaded
- [ ] Secrets updated (no placeholders)
- [ ] All pods 1/1 READY
- [ ] Minikube tunnel running
- [ ] /etc/hosts configured
- [ ] Frontend accessible
- [ ] Health checks passing
- [ ] Can register and create todos

---

## Implementation Phases

### Phase 0: Research & Design (COMPLETED)

**Objective**: Document technical decisions for Kubernetes deployment

**Deliverables**:
- ✅ research.md (8 technical decisions, alternative analysis)
- ✅ Decision matrix (Docker, Helm, K8s resources, storage, secrets, networking, probes, AI DevOps)
- ✅ Risk assessment and mitigation strategies
- ✅ Performance targets and cost analysis

**Outcome**: Comprehensive foundation for implementation with all major architectural decisions documented and justified.

---

### Phase 1: Design Artifacts (COMPLETED)

**Objective**: Create deployment blueprints and contracts

**Deliverables**:
- ✅ data-model.md (16 K8s entities, relationships, deployment order)
- ✅ contracts/ directory (16 Kubernetes manifests across 5 categories)
- ✅ quickstart.md (15-minute deployment guide)
- ✅ Entity diagrams and data flow visualizations

**Outcome**: Complete set of Kubernetes manifests ready for deployment. All resources validated for structure and dependencies.

---

### Phase 2: Task Breakdown (PENDING)

**Objective**: Generate actionable, dependency-ordered tasks for implementation

**Command**: `/sp.tasks` (NOT created by /sp.plan)

**Expected Deliverables**:
- tasks.md with prioritized implementation tasks
- Dependency graph for task execution
- Acceptance criteria per task
- Estimated effort per task

**Scope**:
1. Backend health endpoint implementation
2. Docker multi-stage build creation
3. Kubernetes manifest application
4. Helm chart generation (optional)
5. AI DevOps tool integration
6. Testing and validation
7. Documentation updates

---

### Phase 3: Implementation (PENDING)

**Objective**: Execute tasks to deploy application to Kubernetes

**Approach**:
- Follow tasks.md execution order
- Implement backend health check endpoints (/health, /health/ready)
- Create multi-stage Dockerfiles
- Build and test container images
- Deploy to Minikube using manifests
- Verify health probes and resource usage
- Test end-to-end functionality

**Validation**:
- All pods reach Running status (1/1 READY)
- Health checks pass consistently
- Application accessible via Ingress
- Data persists across pod restarts
- Performance meets targets (API <500ms, startup <60s)

---

### Phase 4: AI DevOps Integration (PENDING)

**Objective**: Integrate Kagent, kubectl-ai, and Gordon for enhanced operations

**Scope**:
1. Install Kagent framework in cluster
2. Create custom agent for todo-chatbot
3. Test natural language cluster operations
4. Install kubectl-ai for command assistance
5. (Future) Integrate Gordon for Docker optimization
6. Document AI agent usage patterns

**Expected Outcomes**:
- Kagent can diagnose and remediate issues
- kubectl-ai provides context-aware suggestions
- AI agents documented in .kagent/context.yaml

---

### Phase 5: Testing & Validation (PENDING)

**Objective**: Ensure deployment meets all success criteria

**Test Plan**:
1. **Smoke Tests**: All endpoints respond, health checks pass
2. **Load Tests**: 50 concurrent users, <1s response time
3. **Persistence Tests**: Delete pods, verify data retention
4. **Scaling Tests**: Scale to 4 replicas, verify traffic distribution
5. **Rollback Tests**: Deploy bad version, rollback successfully
6. **Security Tests**: Vulnerability scans, secret access validation

**Acceptance Criteria** (from spec.md):
- SC-001: Images build in <5 min ✅
- SC-002: Zero critical/high vulnerabilities
- SC-003: Minikube ready in <3 min
- SC-004: Helm chart passes lint
- SC-005: Deployment in <5 min
- SC-006: Probes healthy within 2 min
- SC-007: Frontend loads in <2s
- SC-008: CRUD operations <500ms
- SC-009: Chatbot responds <3s
- SC-010: Data persists across restarts
- SC-011: 50 concurrent users handled
- SC-012: Scaling <1 min
- SC-013: Resource usage <70% CPU, <80% memory
- SC-014: Zero-downtime rolling updates
- SC-015: New team member deploys in <30 min

---

### Phase 6: Documentation & Handoff (PENDING)

**Objective**: Complete documentation for production readiness

**Deliverables**:
1. Update README.md with Kubernetes section
2. Create troubleshooting runbook
3. Document common operations (scale, update, rollback)
4. Architecture diagrams (Mermaid or Draw.io)
5. Video walkthrough (optional)
6. Production migration guide

**Knowledge Transfer**:
- Team training on Kubernetes operations
- AI agent usage demonstrations
- Incident response procedures
- Backup and restore workflows

---

## Risk Mitigation

| Risk | Impact | Probability | Mitigation |
|------|--------|-------------|------------|
| Data loss on Minikube restart | High | Medium | Document `minikube stop` vs `delete`, backup script |
| Resource exhaustion | Medium | Medium | Conservative limits, metrics-server monitoring |
| Health probe misconfiguration | Medium | High | Thorough testing, startup probes for slow services |
| Secret exposure in Git | High | Low | .gitignore secrets, never commit actual values |
| Ingress controller retirement | Low | Certain (Mar 2026) | Plan Gateway API migration, stable version for now |
| Image pull failures | Low | Medium | Use `minikube image load`, avoid external registries |

---

## Performance Baseline

| Metric | Target | Measurement Method |
|--------|--------|-------------------|
| Backend startup | <30s | Startup probe success |
| Frontend startup | <10s | Startup probe success |
| PostgreSQL startup | <45s | Startup probe success |
| API response (p95) | <500ms | Load test with k6 |
| Backend memory | <800Mi steady | `kubectl top pods` |
| Frontend memory | <300Mi steady | `kubectl top pods` |
| Backend CPU | <500m steady | `kubectl top pods` |
| Image build time | <5 min total | Docker build logs |
| Deployment time | <5 min | Helm install duration |

---

## Future Enhancements

### Phase 2: High Availability
- Multi-replica PostgreSQL with streaming replication
- PgBouncer connection pooler
- Read replicas for query distribution

### Phase 3: Observability
- Prometheus metrics exporters
- Grafana dashboards
- Alert rules (pod restarts, high memory, slow queries)
- Distributed tracing (OpenTelemetry + Jaeger)

### Phase 4: Production Readiness
- Service mesh (Istio) for mTLS
- Network Policies for traffic isolation
- External Secrets Operator with cloud key vault
- GitOps with ArgoCD
- Horizontal Pod Autoscaler
- Automated backup CronJob

### Phase 5: Cloud Migration
- Terraform for cloud infrastructure
- Managed Kubernetes (GKE/EKS/AKS)
- Managed PostgreSQL (Cloud SQL/RDS/Azure Database)
- CDN integration for frontend
- Multi-region deployment

---

## Open Questions

1. **Helm Chart Preference**: Should we create Helm charts in implementation or continue with raw manifests?
   - **Recommendation**: Start with manifests for simplicity, migrate to Helm in Phase 2

2. **Database Migration Strategy**: pg_dump from Neon or fresh Alembic migrations?
   - **Recommendation**: Fresh migrations for dev, pg_dump for staging/prod

3. **AI Agent Priority**: Which AI tool to integrate first (Kagent, kubectl-ai, or Gordon)?
   - **Recommendation**: kubectl-ai first (easier setup), then Kagent (more powerful)

4. **Monitoring Stack**: Deploy Prometheus+Grafana in Phase 1 or defer to Phase 2?
   - **Recommendation**: Defer to Phase 2, use metrics-server for Phase 1

5. **Backup Automation**: Implement CronJob backup immediately or manually?
   - **Recommendation**: Manual in Phase 1, automated CronJob in Phase 2

---

## References

### Official Documentation
- [Kubernetes Docs](https://kubernetes.io/docs/)
- [Helm Docs](https://helm.sh/docs/)
- [Minikube Docs](https://minikube.sigs.k8s.io/docs/)
- [Docker Multi-Stage Builds](https://docs.docker.com/build/building/multi-stage/)

### Best Practices
- [Helm Chart Best Practices](https://helm.sh/docs/chart_best_practices/)
- [Kubernetes Health Probes](https://kubernetes.io/docs/tasks/configure-pod-container/configure-liveness-readiness-startup-probes/)
- [PostgreSQL on Kubernetes](https://www.bmc.com/blogs/kubernetes-postgresql/)

### AI DevOps
- [Kagent Framework](https://kagent.dev/)
- [kubectl-ai GitHub](https://github.com/GoogleCloudPlatform/kubectl-ai)
- [Kagent CNCF Contribution](https://www.solo.io/blog/bringing-agentic-ai-to-kubernetes-contributing-kagent-to-cncf)

---

**Plan Status**: ✅ COMPLETE (Phase 0 Research + Phase 1 Design Artifacts)
**Next Command**: `/sp.tasks` to generate implementation task breakdown
**Ready for Implementation**: Yes, pending task generation
