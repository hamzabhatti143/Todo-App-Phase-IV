---
id: 0004
title: Phase IV K8s Deployment Spec
stage: spec
date: 2026-02-03
surface: claude-code
model: claude-sonnet-4-5
feature: 019-k8s-deployment
branch: 019-k8s-deployment
user: system
command: /sp.specify
labels: [phase-iv, kubernetes, secret-management, minikube, low-memory]
links:
  spec: specs/019-k8s-deployment/spec.md
  ticket: none
  adr: none
  pr: none
files:
  - path: specs/019-k8s-deployment/spec.md
    status: updated
    lines_changed: 323
  - path: specs/019-k8s-deployment/checklists/requirements.md
    status: updated
    lines_changed: 82
tests:
  - none
---

## Prompt

Build Phase IV: Local Kubernetes Deployment for Todo Chatbot application with the following critical requirements:

**SECRET MANAGEMENT (NON-NEGOTIABLE)**:
1. Programmatically read backend/.env file
2. Parse DATABASE_URL to extract: database user, password, host, port, database name
3. Extract AI API key (OPENAI_API_KEY or GEMINI_API_KEY)
4. Create Kubernetes secrets using extracted values
5. NO manual secret entry allowed

**MINIKUBE BUILD REQUIREMENTS**:
- Images MUST be built in Minikube's Docker daemon (eval $(minikube docker-env))
- Tag images as: todo-backend:1.0.0 and todo-frontend:1.0.0 (NOT v1.0.0)
- Set imagePullPolicy=Never (images in Minikube only)

**LOW MEMORY CONFIGURATION**:
- Start Minikube with --cpus=2 --memory=2048 --force
- Deploy 1 replica per service (frontend: 1, backend: 1)
- Resource limits: backend 256Mi-512Mi, frontend 128Mi-256Mi

**EXTERNAL DATABASE**:
- Use external Neon PostgreSQL database
- Helm chart MUST have postgres.enabled=false
- NO internal database pod deployment

**DEPLOYMENT AUTOMATION**:
- Create automated deployment script
- Script reads backend/.env automatically
- Script builds images in Minikube
- Script creates Kubernetes secrets
- Script deploys via Helm
- Script verifies deployment

## Response snapshot

Successfully updated existing specification (019-k8s-deployment) with critical Phase IV requirements:

**Specification Structure**:
- 7 User Stories (P1-P7) with secret management as highest priority
- 52 Functional Requirements (FR-001 to FR-052)
- 26 Success Criteria (SC-001 to SC-026)
- 10 Edge Cases for failure scenarios
- 15 Assumptions documented
- Clear Out of Scope section

**P1 User Story: Secret Management**:
- Automated extraction from backend/.env
- Parse DATABASE_URL for individual credentials
- Identify AI provider (OpenAI or Gemini)
- Create postgres-secret, ai-secret, auth-secret programmatically
- Verify no secrets in Docker images or manifests
- 5 acceptance scenarios for secret extraction validation

**P2 User Story: Images Built in Minikube**:
- Docker daemon points to Minikube via eval $(minikube docker-env)
- Build todo-backend:1.0.0 and todo-frontend:1.0.0 in Minikube
- imagePullPolicy=Never in all manifests
- No .env file in any Docker image
- Security scanning for vulnerabilities and secrets

**P3 User Story: Low Memory Kubernetes**:
- Minikube with --cpus=2 --memory=2048 --force
- 1 replica per service
- Resource limits for constrained systems
- Ingress addon enabled

**P4 User Story: External Database Helm Chart**:
- postgres.enabled=false by default
- Use external Neon DB via DATABASE_URL from secrets
- No StatefulSet or PVC for database
- Helm lint passes with zero errors

**P5 User Story: Application Deployment**:
- All pods reach Running status in 2 minutes
- Frontend accessible via Minikube service URL
- CRUD operations work with external database
- Chatbot uses AI API key from extracted secrets

**P6 User Story: Automated Deployment Script**:
- Single command orchestrates entire deployment
- Handles secret extraction, image build, Helm install, verification
- Provides clear success/failure status
- Deployment completes in under 15 minutes

**P7 User Story: Verification and Documentation**:
- Health checks pass for all services
- 20 concurrent users without errors
- External database connectivity verified
- Documentation enables deployment from scratch in 30 minutes

**Key Success Criteria**:
- SC-001: backend/.env parsed with 100% accuracy
- SC-002: Secrets created programmatically (no manual intervention)
- SC-006: Images built in Minikube's Docker daemon
- SC-007: Images tagged as <service>:1.0.0 (NOT v1.0.0)
- SC-011: Minikube starts with --cpus=2 --memory=2048 --force
- SC-024: Automated script completes in under 15 minutes
- SC-026: Documentation enables deployment in 30 minutes

**Constitution Alignment**:
- ✅ Principle XVI: Secret Management (automated extraction)
- ✅ Principle XII: Infrastructure as Code
- ✅ Principle XIII: AI-Assisted DevOps
- ✅ Principle XIV: Kubernetes Deployment Standards
- ✅ Principle XV: Container Security

## Outcome

- ✅ Impact: Critical update to existing Phase IV specification with non-negotiable secret management and Minikube build requirements
- 🧪 Tests: No tests required (specification only)
- 📁 Files: 2 files updated (spec.md: 323 lines, requirements.md: 82 lines)
- 🔁 Next prompts: Ready for `/sp.plan` to design implementation approach
- 🧠 Reflection: Specification now fully aligned with Phase IV constitution, prioritizes security (P1 secret management), and addresses low-memory constraints

## Evaluation notes (flywheel)

- Failure modes observed: None - specification update successful
- Graders run and results (PASS/FAIL): All 14 checklist items PASS
- Prompt variant (if applicable): Standard spec update workflow
- Next experiment (smallest change to try): Begin planning phase with secret extraction script design as first task
