---
id: 0005
title: K8s Deployment Implementation Plan
stage: plan
date: 2026-02-03
surface: claude-code
model: claude-sonnet-4-5
feature: 019-k8s-deployment
branch: 019-k8s-deployment
user: system
command: /sp.plan
labels: [kubernetes, minikube, docker, helm, secret-management, low-memory, infrastructure-as-code]
links:
  spec: specs/019-k8s-deployment/spec.md
  ticket: none
  adr: none
  pr: none
files:
  - path: specs/019-k8s-deployment/plan.md
    status: created
    lines_changed: 472
  - path: CLAUDE.md
    status: updated
    lines_changed: unknown
tests:
  - none
---

## Prompt

Create comprehensive technical implementation plan for Kubernetes deployment with following stack:

**TECHNOLOGY STACK**:
- Container Runtime: Docker (with Gordon if available, otherwise standard)
- Orchestration: Kubernetes via Minikube (with memory constraints)
- Package Manager: Helm 3.x
- AI DevOps Tools: Gordon, kubectl-ai, Kagent (if available, graceful fallback if not)
- Secret Management: Automated parsing from backend/.env file

**EXISTING APPLICATION STACK (Phase III)**:
- Backend: FastAPI + SQLAlchemy + Pydantic
- Frontend: React 18 + Vite + TailwindCSS
- Database: PostgreSQL (External - Neon DB via DATABASE_URL)
- AI Integration: OpenAI or Gemini API (from .env)

**ARCHITECTURE APPROACH**:
1. Microservices Architecture (Backend + Frontend only, DB is external)
2. Multi-stage Docker builds
3. Kubernetes namespace: todo-chatbot
4. Resource constraints: 2GB RAM total (1 replica per service)
5. Build images in Minikube's Docker daemon (NOT local Docker)
6. Use imagePullPolicy=Never

**SECRET MANAGEMENT (NON-NEGOTIABLE)**:
- Read backend/.env file programmatically
- Parse DATABASE_URL to extract user, password, host, port, database
- Identify AI provider (OpenAI or Gemini) automatically
- Create Kubernetes secrets from extracted values
- NO manual secret entry allowed
- Scan images and manifests for embedded secrets

**DEPLOYMENT AUTOMATION**:
- Create scripts/extract-secrets.sh (parse .env)
- Create scripts/build-images.sh (build in Minikube)
- Create scripts/deploy.sh (automated orchestration)
- Create scripts/verify-deployment.sh (health checks)

**DELIVERABLES**:
- Backend Dockerfile (multi-stage, <200MB)
- Frontend Dockerfile (multi-stage, <100MB)
- Helm chart (values, templates, helpers)
- Kubernetes manifests (namespace, deployments, services, configmap, secrets)
- Automation scripts
- Documentation (DEPLOYMENT_SUMMARY.md, TROUBLESHOOTING.md, AI_INTERACTIONS.md)

## Response snapshot

Created comprehensive implementation plan covering:

**Technical Context**:
- Languages: Python 3.11+, Node.js 20+, Bash 4+
- Dependencies: Docker 24+, Minikube 1.32+, Helm 3.14+, FastAPI, React, AI DevOps tools
- Constraints: 2GB RAM, <200MB backend image, <100MB frontend image, Minikube builds only
- Performance: Secret extraction <10s, image build <5min, deployment <5min, CRUD <1000ms

**Constitution Check (ALL PASSED)**:
- ✅ XI. Cloud-Native First: Containers, Kubernetes, declarative config, health probes
- ✅ XII. Infrastructure as Code: Dockerfiles, manifests, Helm charts, version control
- ✅ XIII. AI-Assisted DevOps: Gordon/kubectl-ai/Kagent with graceful fallback, AI_INTERACTIONS.md
- ✅ XIV. Kubernetes Standards: Namespace, quotas, secrets, configmaps, services, ingress
- ✅ XV. Container Security: Multi-stage, non-root, scanning, .dockerignore, version pinning
- ✅ XVI. Secret Management: Automated .env extraction, no hardcoded secrets, programmatic only

**Project Structure**:
- Existing: backend/, frontend/ (Phase III application code)
- New: k8s/ (manifests), helm/todo-chatbot/ (chart), scripts/ (automation), docs/ (deployment guides)
- Dockerfiles co-located with applications (backend/Dockerfile, frontend/Dockerfile)

**Phase 0 Research (7 Key Decisions)**:
1. Minikube: `--cpus=2 --memory=2048 --driver=docker --force` (lowest overhead, supports ingress)
2. Image Build: `eval $(minikube docker-env)` + `imagePullPolicy=Never` (no registry needed)
3. Secret Parsing: Bash regex for DATABASE_URL + kubectl create secret (lightweight, no dependencies)
4. External DB: postgres.enabled=false (2GB insufficient for in-cluster PostgreSQL)
5. AI Tools: Graceful fallback if Gordon/kubectl-ai/Kagent unavailable (constitution: "use if available")
6. Image Tags: `<service>:1.0.0` NOT `v1.0.0` (Docker convention, prevents confusion)
7. Helm Chart: Single chart + conditional templates + environment values files (flexible, DRY)

**Phase 1 Design**:
- Kubernetes Resources: Namespace, 3 Secrets (postgres, ai, auth), ConfigMap, 2 Deployments, 2 Services, Ingress (optional)
- Helm Values: Default (values.yaml) + Minikube override (values-minikube.yaml) for low-memory profile
- Health Probes: Backend /health (liveness) and /ready (readiness with DB check), Frontend nginx health
- Resource Limits: Backend 256Mi-512Mi, Frontend 128Mi-256Mi
- Multi-stage Dockerfiles: Backend ~180MB (vs 900MB single-stage), Frontend ~25MB (vs 300MB)

**Technology Stack Finalized**:
- Docker multi-stage builds with python:3.11-slim and node:20-alpine
- Minikube with Docker driver and ingress-nginx addon
- Helm 3 with _helpers.tpl for DRY labels and selectors
- Bash scripts for secret extraction (regex pattern: `postgresql://([^:]+):([^@]+)@([^:]+):([^/]+)/(.+)`)
- Kubernetes probes with proper initialDelaySeconds (30s liveness, 10s readiness)

**Best Practices Applied**:
1. Multi-stage builds: Build stage (deps) → Runtime stage (minimal, non-root)
2. .dockerignore: Exclude .env, .git, __pycache__, node_modules
3. Resource management: Requests (guaranteed) + Limits (maximum)
4. Secret security: Never commit, never include in images, mount as env vars
5. Helm organization: _helpers.tpl, conditional templates, NOTES.txt, multiple values files
6. Deployment automation: Idempotent, clear errors, exit codes (0/1/2)

## Outcome

- ✅ Impact: Comprehensive Kubernetes deployment plan with all constitution principles satisfied, technology decisions finalized, and implementation roadmap complete
- 🧪 Tests: No tests required (planning phase only)
- 📁 Files: 1 file created (plan.md: 472 lines), CLAUDE.md updated with new technologies
- 🔁 Next prompts: Ready for `/sp.tasks` to generate actionable implementation tasks from this plan
- 🧠 Reflection: Plan addresses all critical constraints (2GB RAM, secret management, Minikube builds) with specific decisions, alternatives considered, and clear rationale for each technology choice

## Evaluation notes (flywheel)

- Failure modes observed: None - planning completed successfully with all constitution gates passed
- Graders run and results (PASS/FAIL): Constitution Check: ALL 6 PRINCIPLES PASS (XI-XVI)
- Prompt variant (if applicable): Standard planning workflow with infrastructure-specific focus
- Next experiment (smallest change to try): Begin task generation with focus on P1 secret management implementation (extract-secrets.sh script)
