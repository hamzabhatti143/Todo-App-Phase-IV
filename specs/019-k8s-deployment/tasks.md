---

description: "Task list for Kubernetes deployment implementation"
---

# Tasks: Local Kubernetes Deployment for Todo Chatbot

**Input**: Design documents from `/specs/019-k8s-deployment/`
**Prerequisites**: plan.md (required), spec.md (required for user stories), research.md, data-model.md, contracts/

**Tests**: No tests requested in this feature specification (infrastructure deployment)

**Organization**: Tasks are grouped by user story to enable independent implementation and testing of each story.

## Format: `[ID] [P?] [Story] Description`

- **[P]**: Can run in parallel (different files, no dependencies)
- **[Story]**: Which user story this task belongs to (e.g., US1, US2, US3)
- Include exact file paths in descriptions

## Path Conventions

- **Web app**: `backend/`, `frontend/`, `k8s/`, `helm/`, `scripts/`, `docs/`
- Kubernetes manifests in `k8s/` directory
- Helm charts in `helm/todo-chatbot/` directory
- Automation scripts in `scripts/` directory

---

## Phase 1: Setup (Shared Infrastructure)

**Purpose**: Project initialization and basic structure

- [ ] T001 Create `.dockerignore` files in backend/ and frontend/ to exclude .env, secrets, and development files
- [ ] T002 [P] Create `k8s/` directory for Kubernetes manifests
- [ ] T003 [P] Create `helm/todo-chatbot/` directory structure with Chart.yaml, values.yaml, and templates/ subdirectory
- [ ] T004 [P] Create `scripts/` directory for automation scripts
- [ ] T005 [P] Create `docs/` directory for deployment documentation

---

## Phase 2: Foundational (Blocking Prerequisites)

**Purpose**: Core infrastructure that MUST be complete before ANY user story can be implemented

**⚠️ CRITICAL**: No user story work can begin until this phase is complete

- [ ] T006 Verify backend/.env file exists with all required secrets (DATABASE_URL, OPENAI_API_KEY or GEMINI_API_KEY, BETTER_AUTH_SECRET, JWT_SECRET_KEY)
- [ ] T007 [P] Install and configure Minikube with --cpus=2 --memory=2048 --driver=docker --force flags
- [ ] T008 [P] Verify Docker, kubectl, and Helm are installed and configured correctly
- [ ] T009 Enable Minikube ingress addon for HTTP routing

**Checkpoint**: Foundation ready - user story implementation can now begin in parallel

---

## Phase 3: User Story 1 - Secrets Extracted and Configured Automatically (Priority: P1) 🎯 MVP

**Goal**: Automate secret extraction from backend/.env and programmatically create Kubernetes Secrets without manual intervention

**Independent Test**: Run secret extraction script against backend/.env, verify all secrets are parsed correctly, confirm Kubernetes Secrets are created programmatically, validate no secrets appear in manifests or Docker images

### Implementation for User Story 1

- [ ] T010 [P] [US1] Create `scripts/extract-secrets.sh` Bash script to parse backend/.env file
- [ ] T011 [US1] Implement DATABASE_URL parsing logic in scripts/extract-secrets.sh using regex pattern `postgresql://([^:]+):([^@]+)@([^:]+):([^/]+)/(.+)`
- [ ] T012 [US1] Implement AI provider detection in scripts/extract-secrets.sh (identify OPENAI_API_KEY or GEMINI_API_KEY)
- [ ] T013 [US1] Add validation logic to scripts/extract-secrets.sh to ensure all required secrets are present
- [ ] T014 [US1] Implement Kubernetes Secret creation logic in scripts/extract-secrets.sh for postgres-secret (postgres-user, postgres-password, postgres-host, postgres-port, postgres-db, connection-string)
- [ ] T015 [US1] Implement Kubernetes Secret creation logic in scripts/extract-secrets.sh for ai-secret (api-key field)
- [ ] T016 [US1] Implement Kubernetes Secret creation logic in scripts/extract-secrets.sh for auth-secret (better-auth-secret, jwt-secret-key)
- [ ] T017 [US1] Add error handling to scripts/extract-secrets.sh with clear error messages for missing or malformed secrets
- [ ] T018 [US1] Test scripts/extract-secrets.sh against backend/.env and verify Kubernetes Secrets are created correctly
- [ ] T019 [US1] Create security validation script to scan Docker images and manifests for embedded secrets

**Checkpoint**: At this point, User Story 1 should be fully functional - secrets are extracted and Kubernetes Secrets created without manual intervention

---

## Phase 4: User Story 2 - Container Images Built in Minikube (Priority: P2)

**Goal**: Build all application containers directly in Minikube's Docker daemon with correct tagging and security validation

**Independent Test**: Set Minikube Docker environment, build all images with correct tags (todo-backend:1.0.0, todo-frontend:1.0.0), verify imagePullPolicy=Never in manifests, confirm images exist only in Minikube's daemon

### Implementation for User Story 2

- [ ] T020 [P] [US2] Create multi-stage Dockerfile in backend/ directory for FastAPI application (Python 3.11-alpine builder → slim runtime, non-root user)
- [ ] T021 [P] [US2] Create multi-stage Dockerfile in frontend/ directory for React application (Node 20-alpine builder → nginx:1.27-alpine runtime)
- [ ] T022 [P] [US2] Update backend/.dockerignore to exclude .env, __pycache__, .pytest_cache/, .git/, tests/, *.md
- [ ] T023 [P] [US2] Update frontend/.dockerignore to exclude node_modules/, .env.local, .git/, *.test.ts, docs/, specs/
- [ ] T024 [US2] Create `scripts/build-images.sh` to set Minikube Docker environment with `eval $(minikube docker-env)` and build images
- [ ] T025 [US2] Add backend image build command in scripts/build-images.sh with tag todo-backend:1.0.0 (NOT v1.0.0)
- [ ] T026 [US2] Add frontend image build command in scripts/build-images.sh with tag todo-frontend:1.0.0 (NOT v1.0.0)
- [ ] T027 [US2] Add security scanning integration in scripts/build-images.sh to detect vulnerabilities (Docker scan or Trivy)
- [ ] T028 [US2] Test image builds in Minikube and verify sizes (backend <200MB, frontend <100MB)
- [ ] T029 [US2] Verify imagePullPolicy=Never is set in all deployment manifests

**Checkpoint**: At this point, User Stories 1 AND 2 should both work independently - images are built in Minikube with no secrets embedded

---

## Phase 5: User Story 3 - Kubernetes Cluster Configured for Low Memory (Priority: P3)

**Goal**: Configure local Kubernetes cluster with minimal resource requirements for low-memory development machines

**Independent Test**: Start Minikube with --cpus=2 --memory=2048 --force flags, enable ingress addon, verify cluster health, confirm persistent storage is available

### Implementation for User Story 3

- [ ] T030 [US3] Create Minikube startup script that configures cluster with --cpus=2 --memory=2048 --driver=docker --force flags
- [ ] T031 [US3] Add ingress addon enablement to startup script with `minikube addons enable ingress`
- [ ] T032 [US3] Create `k8s/namespace.yaml` with todo-chatbot namespace and resource quotas (CPU: 1000m, Memory: 2Gi)
- [ ] T033 [US3] Test cluster startup and verify sufficient resources exist for 1 backend replica, 1 frontend replica, and external database connection
- [ ] T034 [US3] Document cluster configuration and resource constraints in docs/DEPLOYMENT_SUMMARY.md

**Checkpoint**: Kubernetes cluster is configured for low-memory operation and ready for application deployment

---

## Phase 6: User Story 4 - Helm Chart Generated with External Database (Priority: P4)

**Goal**: Create validated Helm chart that uses external Neon PostgreSQL database

**Independent Test**: Run `helm lint` and `helm template`, verify postgres StatefulSet is not generated when postgres.enabled=false, ensure ConfigMaps reference external database URL from secrets

### Implementation for User Story 4

- [ ] T035 [P] [US4] Create `helm/todo-chatbot/Chart.yaml` with chart metadata (name, version 1.0.0, description, appVersion)
- [ ] T036 [P] [US4] Create `helm/todo-chatbot/values.yaml` with default values (postgres.enabled=false, imagePullPolicy: Never, replicas, resources)
- [ ] T037 [P] [US4] Create `helm/todo-chatbot/values-minikube.yaml` with low-memory overrides (1 replica per service, reduced resource limits)
- [ ] T038 [P] [US4] Create `helm/todo-chatbot/templates/_helpers.tpl` with template helper functions (labels, fullname, selector labels)
- [ ] T039 [P] [US4] Create `helm/todo-chatbot/templates/namespace.yaml` template for todo-chatbot namespace with resource quotas
- [ ] T040 [P] [US4] Create `helm/todo-chatbot/templates/configmap.yaml` template for non-sensitive configuration (API URLs, CORS origins)
- [ ] T041 [US4] Create `helm/todo-chatbot/templates/backend-deployment.yaml` template with 1 replica, resource limits (256Mi-512Mi), health probes, imagePullPolicy=Never
- [ ] T042 [US4] Create `helm/todo-chatbot/templates/backend-service.yaml` template as ClusterIP service on port 8000
- [ ] T043 [US4] Create `helm/todo-chatbot/templates/frontend-deployment.yaml` template with 1 replica, resource limits (128Mi-256Mi), health probes, imagePullPolicy=Never
- [ ] T044 [US4] Create `helm/todo-chatbot/templates/frontend-service.yaml` template as NodePort service on port 80
- [ ] T045 [P] [US4] Create `helm/todo-chatbot/templates/ingress.yaml` template (optional, conditional on ingress.enabled)
- [ ] T046 [P] [US4] Create `helm/todo-chatbot/templates/NOTES.txt` with post-installation instructions (access URLs, verification steps)
- [ ] T047 [US4] Ensure backend deployment references secrets (postgres-secret, ai-secret, auth-secret) via envFrom
- [ ] T048 [US4] Configure backend liveness probe to check /health endpoint and readiness probe to check /ready endpoint
- [ ] T049 [US4] Configure frontend liveness and readiness probes to check nginx status on port 80
- [ ] T050 [US4] Run `helm lint helm/todo-chatbot` and fix any errors or warnings
- [ ] T051 [US4] Run `helm template helm/todo-chatbot` and verify no postgres StatefulSet is generated (postgres.enabled=false)

**Checkpoint**: Helm chart is validated and configured to use external database without deploying internal PostgreSQL

---

## Phase 7: User Story 5 - Application Deployed on Kubernetes (Priority: P5)

**Goal**: Deploy todo-chatbot application to Kubernetes with all components running and accessible

**Independent Test**: Install Helm chart to Minikube, verify all pods reach Running status, check service endpoints respond, confirm application is accessible with full CRUD and chatbot functionality

### Implementation for User Story 5

- [ ] T052 [US5] Create namespace in Minikube cluster using `kubectl create namespace todo-chatbot`
- [ ] T053 [US5] Apply Kubernetes Secrets created by scripts/extract-secrets.sh to todo-chatbot namespace
- [ ] T054 [US5] Install Helm chart with `helm install todo-chatbot ./helm/todo-chatbot -f ./helm/todo-chatbot/values-minikube.yaml -n todo-chatbot`
- [ ] T055 [US5] Monitor pod status with `kubectl get pods -n todo-chatbot -w` until all pods reach Running status
- [ ] T056 [US5] Verify backend pod is running with `kubectl logs -n todo-chatbot -l app=backend` and check for startup errors
- [ ] T057 [US5] Verify frontend pod is running with `kubectl logs -n todo-chatbot -l app=frontend` and check for startup errors
- [ ] T058 [US5] Test frontend accessibility with `minikube service frontend-service -n todo-chatbot` and verify login page loads
- [ ] T059 [US5] Test backend health endpoint with `kubectl exec -n todo-chatbot -it <backend-pod> -- curl http://localhost:8000/health`
- [ ] T060 [US5] Test full CRUD operations (create, read, update, delete todos) through the application UI
- [ ] T061 [US5] Test chatbot functionality and verify AI assistant responds using API key from extracted secrets
- [ ] T062 [US5] Verify database connectivity by checking backend logs for successful database connections to external Neon database
- [ ] T063 [US5] Check all liveness and readiness probes are passing with `kubectl get pods -n todo-chatbot -o wide`

**Checkpoint**: Application is fully deployed and functional on Kubernetes with external database connectivity

---

## Phase 8: User Story 6 - Automated Deployment Script Created (Priority: P6)

**Goal**: Create single automated deployment script that orchestrates the entire deployment process

**Independent Test**: Run deployment script on fresh Minikube installation and verify it completes successfully with application accessible

### Implementation for User Story 6

- [ ] T064 [US6] Create `scripts/deploy.sh` orchestration script with clear step-by-step logging
- [ ] T065 [US6] Add prerequisite checks in scripts/deploy.sh (Docker, Minikube, kubectl, Helm, backend/.env file)
- [ ] T066 [US6] Add Minikube startup logic in scripts/deploy.sh (start cluster if not running, enable ingress)
- [ ] T067 [US6] Add secret extraction step in scripts/deploy.sh (call scripts/extract-secrets.sh)
- [ ] T068 [US6] Add Docker environment setup in scripts/deploy.sh (eval $(minikube docker-env))
- [ ] T069 [US6] Add image building step in scripts/deploy.sh (call scripts/build-images.sh)
- [ ] T070 [US6] Add namespace creation step in scripts/deploy.sh (kubectl create namespace todo-chatbot)
- [ ] T071 [US6] Add secret application step in scripts/deploy.sh (apply Kubernetes Secrets to namespace)
- [ ] T072 [US6] Add Helm installation step in scripts/deploy.sh (helm install with values-minikube.yaml)
- [ ] T073 [US6] Add pod status monitoring in scripts/deploy.sh (wait for all pods to reach Running status)
- [ ] T074 [US6] Add health check verification in scripts/deploy.sh (check liveness and readiness probes)
- [ ] T075 [US6] Add access URL output in scripts/deploy.sh (provide minikube service URL)
- [ ] T076 [US6] Add error handling with actionable error messages and exit codes (0=success, 1=user error, 2=environment issue)
- [ ] T077 [US6] Make scripts/deploy.sh idempotent (can be re-run without side effects)
- [ ] T078 [US6] Test scripts/deploy.sh on fresh Minikube installation and verify complete end-to-end deployment

**Checkpoint**: Automated deployment script successfully deploys entire application with one command

---

## Phase 9: User Story 7 - Deployment Verified and Documented (Priority: P7)

**Goal**: Comprehensive verification of deployment health and complete documentation

**Independent Test**: Run health check scripts, verify resource usage stays within limits, test database connectivity to external Neon DB, validate documentation allows deployment from scratch

### Implementation for User Story 7

- [ ] T079 [P] [US7] Create `scripts/verify-deployment.sh` with comprehensive health checks for all services
- [ ] T080 [P] [US7] Create `docs/DEPLOYMENT_SUMMARY.md` with architecture diagrams, deployment steps, and secret management process
- [ ] T081 [P] [US7] Create `docs/TROUBLESHOOTING.md` with common issues and resolution steps
- [ ] T082 [P] [US7] Create `docs/AI_INTERACTIONS.md` template for logging Gordon/kubectl-ai/Kagent prompts (optional, if AI tools used)
- [ ] T083 [US7] Add end-to-end health check in scripts/verify-deployment.sh (liveness and readiness probes for all pods)
- [ ] T084 [US7] Add resource utilization monitoring in scripts/verify-deployment.sh (CPU <500m backend, <250m frontend; Memory <512Mi backend, <256Mi frontend)
- [ ] T085 [US7] Add database connectivity test in scripts/verify-deployment.sh (verify connection to external Neon PostgreSQL)
- [ ] T086 [US7] Add load testing simulation in scripts/verify-deployment.sh (20 concurrent users performing CRUD operations)
- [ ] T087 [US7] Document Minikube cluster configuration in docs/DEPLOYMENT_SUMMARY.md (--cpus=2, --memory=2048, --force)
- [ ] T088 [US7] Document secret extraction process in docs/DEPLOYMENT_SUMMARY.md (automated parsing, Kubernetes Secret creation)
- [ ] T089 [US7] Document Docker image building in docs/DEPLOYMENT_SUMMARY.md (multi-stage builds, Minikube Docker daemon)
- [ ] T090 [US7] Document Helm chart structure in docs/DEPLOYMENT_SUMMARY.md (umbrella chart, values overrides)
- [ ] T091 [US7] Add troubleshooting section for failed pods in docs/TROUBLESHOOTING.md (ImagePullBackOff, CrashLoopBackOff, OOMKilled)
- [ ] T092 [US7] Add troubleshooting section for secret extraction errors in docs/TROUBLESHOOTING.md (missing .env, malformed DATABASE_URL)
- [ ] T093 [US7] Add troubleshooting section for database connectivity in docs/TROUBLESHOOTING.md (external Neon unreachable, credential errors)
- [ ] T094 [US7] Add quickstart guide in docs/DEPLOYMENT_SUMMARY.md (prerequisites, one-command deployment, verification)
- [ ] T095 [US7] Test documentation by having another team member deploy from scratch following the guide

**Checkpoint**: All deployment verification passes and documentation enables reproducible deployment

---

## Phase 10: Polish & Cross-Cutting Concerns

**Purpose**: Improvements that affect multiple user stories

- [ ] T096 [P] Add `.helmignore` file to helm/todo-chatbot/ to exclude unnecessary files from Helm package
- [ ] T097 [P] Add README.md to helm/todo-chatbot/ with chart usage instructions
- [ ] T098 [P] Create backend/app/routes/health.py with /health and /ready endpoints for health probes
- [ ] T099 [P] Create frontend/nginx.conf with optimized nginx configuration for static file serving
- [ ] T100 Update project root README.md with Kubernetes deployment section and link to docs/DEPLOYMENT_SUMMARY.md
- [ ] T101 Review all scripts for consistent error handling and logging format
- [ ] T102 Validate all Kubernetes manifests with `kubectl apply --dry-run=client`
- [ ] T103 Security scan all Docker images for vulnerabilities and embedded secrets
- [ ] T104 Test deployment on Windows WSL2 environment for cross-platform compatibility
- [ ] T105 Run complete deployment workflow validation from scripts/deploy.sh

---

## Dependencies & Execution Order

### Phase Dependencies

- **Setup (Phase 1)**: No dependencies - can start immediately
- **Foundational (Phase 2)**: Depends on Setup completion - BLOCKS all user stories
- **User Stories (Phase 3-9)**: All depend on Foundational phase completion
  - US1 (Secrets): Can start after Foundational - No dependencies on other stories
  - US2 (Images): Can start after Foundational - No dependencies (but logically after US1 for secret scanning)
  - US3 (Cluster): Can start after Foundational - No dependencies
  - US4 (Helm Chart): Can start after Foundational - References secrets from US1
  - US5 (Deployment): Depends on US1 (secrets), US2 (images), US3 (cluster), US4 (Helm chart)
  - US6 (Automation): Depends on US1-US5 (orchestrates all previous stories)
  - US7 (Verification): Depends on US5 (deployment) and US6 (automation script)
- **Polish (Phase 10)**: Depends on all desired user stories being complete

### User Story Dependencies

- **User Story 1 (P1 - Secrets)**: Can start after Foundational (Phase 2) - No dependencies on other stories
- **User Story 2 (P2 - Images)**: Can start after Foundational (Phase 2) - Logically after US1 for secret validation
- **User Story 3 (P3 - Cluster)**: Can start after Foundational (Phase 2) - No dependencies on other stories
- **User Story 4 (P4 - Helm Chart)**: Depends on US1 (references secrets in templates)
- **User Story 5 (P5 - Deployment)**: Depends on US1, US2, US3, US4 (integrates all components)
- **User Story 6 (P6 - Automation)**: Depends on US1-US5 (orchestrates complete workflow)
- **User Story 7 (P7 - Verification)**: Depends on US5 and US6 (validates deployed system)

### Within Each User Story

**User Story 1 (Secrets)**:
- T010 → T011 → T012 → T013 → T014, T015, T016 (parallel) → T017 → T018 → T019

**User Story 2 (Images)**:
- T020, T021, T022, T023 (parallel) → T024 → T025, T026 (parallel) → T027 → T028 → T029

**User Story 3 (Cluster)**:
- T030 → T031 → T032 → T033 → T034

**User Story 4 (Helm Chart)**:
- T035, T036, T037, T038, T039, T040, T045, T046 (parallel) → T041 → T042 → T043 → T044 → T047 → T048, T049 (parallel) → T050 → T051

**User Story 5 (Deployment)**:
- T052 → T053 → T054 → T055 → T056, T057 (parallel) → T058, T059 (parallel) → T060, T061, T062 (parallel) → T063

**User Story 6 (Automation)**:
- T064 → T065, T066 (parallel) → T067, T068, T069 (parallel) → T070 → T071, T072 (parallel) → T073, T074 (parallel) → T075 → T076, T077 (parallel) → T078

**User Story 7 (Verification)**:
- T079, T080, T081, T082 (parallel) → T083, T084, T085 (parallel) → T086 → T087, T088, T089, T090 (parallel) → T091, T092, T093 (parallel) → T094 → T095

### Parallel Opportunities

- All Setup tasks marked [P] can run in parallel (T002, T003, T004, T005)
- All Foundational tasks marked [P] can run in parallel (T007, T008)
- Within US2: T020, T021, T022, T023 can run in parallel; T025, T026 can run in parallel
- Within US4: T035-T040, T045, T046 can run in parallel; T048, T049 can run in parallel
- Within US5: T056, T057 can run in parallel; T058, T059 can run in parallel; T060, T061, T062 can run in parallel
- Within US6: T065, T066 can run in parallel; T067, T068, T069 can run in parallel; T071, T072 can run in parallel; T073, T074 can run in parallel; T076, T077 can run in parallel
- Within US7: T079, T080, T081, T082 can run in parallel; T083, T084, T085 can run in parallel; T087-T090 can run in parallel; T091-T093 can run in parallel
- Polish tasks: T096, T097, T098, T099 can run in parallel

---

## Parallel Example: User Story 1 (Secrets)

```bash
# Launch all Secret creation tasks together (after parsing logic is complete):
Task: "Implement Kubernetes Secret creation logic in scripts/extract-secrets.sh for postgres-secret"
Task: "Implement Kubernetes Secret creation logic in scripts/extract-secrets.sh for ai-secret"
Task: "Implement Kubernetes Secret creation logic in scripts/extract-secrets.sh for auth-secret"
```

## Parallel Example: User Story 4 (Helm Chart)

```bash
# Launch all Helm template creation tasks together:
Task: "Create helm/todo-chatbot/Chart.yaml with chart metadata"
Task: "Create helm/todo-chatbot/values.yaml with default values"
Task: "Create helm/todo-chatbot/values-minikube.yaml with low-memory overrides"
Task: "Create helm/todo-chatbot/templates/_helpers.tpl with template helper functions"
Task: "Create helm/todo-chatbot/templates/namespace.yaml template"
Task: "Create helm/todo-chatbot/templates/configmap.yaml template"
Task: "Create helm/todo-chatbot/templates/ingress.yaml template"
Task: "Create helm/todo-chatbot/templates/NOTES.txt with post-installation instructions"
```

---

## Implementation Strategy

### MVP First (User Stories 1-5 for Basic Deployment)

1. Complete Phase 1: Setup
2. Complete Phase 2: Foundational (CRITICAL - blocks all stories)
3. Complete Phase 3: User Story 1 (Secret extraction)
4. Complete Phase 4: User Story 2 (Image building)
5. Complete Phase 5: User Story 3 (Cluster setup)
6. Complete Phase 6: User Story 4 (Helm chart)
7. Complete Phase 7: User Story 5 (Deployment)
8. **STOP and VALIDATE**: Test deployment manually with `helm install`
9. Deploy and verify complete system

### Incremental Delivery

1. Complete Setup + Foundational → Foundation ready
2. Add User Story 1 → Test secret extraction independently
3. Add User Story 2 → Test image building independently
4. Add User Story 3 → Test cluster configuration independently
5. Add User Story 4 → Test Helm chart with `helm lint` and `helm template`
6. Add User Story 5 → Deploy and test complete application (MVP!)
7. Add User Story 6 → Automate deployment workflow
8. Add User Story 7 → Verify and document deployment
9. Each story adds value without breaking previous stories

### Sequential Execution (Recommended for Solo Developer)

Due to the nature of Kubernetes deployment, most user stories have dependencies on previous stories. Recommended order:

1. Complete Setup (Phase 1) + Foundational (Phase 2)
2. Complete US1 (Secrets) - Foundation for all subsequent stories
3. Complete US2 (Images) - Required for deployment
4. Complete US3 (Cluster) - Required for deployment
5. Complete US4 (Helm Chart) - Packages all components
6. Complete US5 (Deployment) - Integration of all previous stories
7. Complete US6 (Automation) - Orchestrates complete workflow
8. Complete US7 (Verification) - Validates and documents system

---

## Notes

- [P] tasks = different files, no dependencies
- [Story] label maps task to specific user story for traceability
- Each user story builds incrementally toward complete deployment
- Most stories have sequential dependencies due to infrastructure nature
- Verify each story's independent test criteria before moving to next priority
- Commit after each task or logical group
- Stop at any checkpoint to validate story independently
- Secret management is NON-NEGOTIABLE - all secrets MUST be extracted programmatically
- Images MUST be built in Minikube's Docker daemon (NOT local Docker)
- All container images MUST use tag format `<service>:1.0.0` (NOT `v1.0.0`)
- All deployment manifests MUST set `imagePullPolicy: Never`
- PostgreSQL is external only (postgres.enabled=false in Helm chart)
